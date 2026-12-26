// ignore_for_file: experimental_member_use
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TextSelectionThemeData;
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:path/path.dart' as p;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../data/local_store.dart';
import '../../models/note.dart';
import '../../models/note_attachment.dart';
import '../../state/notes_controller.dart';
import '../../state/shortcut_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/tag_parser.dart';
import '../dialogs/image_preview_dialog.dart';
import '../dialogs/link_editor_dialog.dart';
import '../editor/formatting_toolbar.dart';
import '../editor/markdown_quill_bridge.dart';
import '../editor/rich_markdown_formatting.dart';
import '../editor/tag_autocomplete_menu.dart';
import '../widgets/app_feedback.dart';

const Set<String> _supportedImageExtensions = {
  'png',
  'jpg',
  'jpeg',
  'gif',
  'webp',
  'bmp',
};

const XTypeGroup _imageTypeGroup = XTypeGroup(
  label: '图片',
  extensions: ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'],
);

class ComposerPayload {
  const ComposerPayload({
    required this.content,
    required this.retainedAttachments,
    required this.newImages,
  });

  final String content;
  final List<NoteAttachment> retainedAttachments;
  final List<ImageInput> newImages;
}

class NoteComposer extends StatefulWidget {
  const NoteComposer({
    super.key,
    required this.controller,
    required this.onSubmit,
    this.initialNote,
    this.embedded = false,
    this.autoFocus = false,
    this.submitLabel,
    this.placeholder = '记下此刻的想法，输入 # 添加标签',
  });

  final NotesController controller;
  final Future<void> Function(ComposerPayload payload) onSubmit;
  final Note? initialNote;
  final bool embedded;
  final bool autoFocus;
  final String? submitLabel;
  final String placeholder;

  @override
  State<NoteComposer> createState() => _NoteComposerState();
}

class _NoteComposerState extends State<NoteComposer> {
  late final QuillController _editorController;
  late final FocusNode _focusNode;
  final OverlayPortalController _tagOverlay = OverlayPortalController();
  final ScrollController _editorScroll = ScrollController();
  final ScrollController _tagScroll = ScrollController();
  final ScrollController _attachmentScroll = ScrollController();
  final GlobalKey _editorKey = GlobalKey();

  final List<_ComposerImage> _images = [];
  List<TagSuggestion> _suggestions = [];
  ActiveTagQuery? _activeTag;
  bool _tagMenuOpen = false;
  bool _suppressTagMenu = false;
  bool _dragActive = false;
  bool _submitting = false;
  int _selectedSuggestion = 0;
  double _editorWidth = 0;
  double _popupLeft = 0;
  double _popupTop = 0;
  ShortcutController? _shortcuts;

  bool get _isEditing => widget.initialNote != null;
  String get _plainText => _editorController.document.toPlainText();
  bool get _canSend =>
      !_submitting && (_plainText.trim().isNotEmpty || _images.isNotEmpty);

  @override
  void initState() {
    super.initState();
    final initialDocument = markdownToDocument(
      widget.initialNote?.content ?? '',
    );
    final initialLength = initialDocument.toPlainText().length;
    _editorController = QuillController(
      document: initialDocument,
      selection: TextSelection.collapsed(
        offset: widget.initialNote == null ? 0 : math.max(0, initialLength - 1),
      ),
      // Pasting HTML from other apps goes through the Windows native clipboard
      // bridge and an HTML -> Delta conversion that can freeze or throw. Paste
      // plain text from the system clipboard instead; copying inside the
      // editor still keeps its formatting.
      config: const QuillControllerConfig(
        clipboardConfig: QuillClipboardConfig(enableExternalRichPaste: false),
      ),
    );
    _focusNode = FocusNode(debugLabel: 'meows-composer');
    if (widget.initialNote != null) {
      for (final attachment in widget.initialNote!.attachments) {
        _images.add(_ComposerImage.existing(attachment));
      }
    }
    _editorController.addListener(_handleEditorChanged);
    _focusNode.addListener(_handleFocusChanged);
    if (widget.autoFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shortcuts = ShortcutScope.maybeOf(context);
  }

  @override
  void dispose() {
    _editorController.removeListener(_handleEditorChanged);
    _focusNode.removeListener(_handleFocusChanged);
    _editorController.dispose();
    _focusNode.dispose();
    _editorScroll.dispose();
    _tagScroll.dispose();
    _attachmentScroll.dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (!mounted) {
      return;
    }
    if (!_focusNode.hasFocus) {
      if (_tagMenuOpen) {
        _closeTagMenu(keepFocus: false);
      }
      return;
    }
    _syncTagMenu();
  }

  void _handleEditorChanged() {
    if (!mounted) {
      return;
    }
    if (_suppressTagMenu) {
      setState(() {});
      return;
    }
    _syncTagMenu();
  }

  void _syncTagMenu() {
    final text = _plainText;
    final selection = _editorController.selection;
    ActiveTagQuery? active;
    if (_focusNode.hasFocus && selection.isValid && selection.isCollapsed) {
      active = findActiveTagQuery(text, selection.extentOffset);
    }

    final previousQuery = _activeTag?.query;
    if (active == null) {
      if (_tagMenuOpen) {
        _tagOverlay.hide();
      }
      setState(() {
        _tagMenuOpen = false;
        _activeTag = null;
        _suggestions = [];
        _selectedSuggestion = 0;
      });
      return;
    }

    final suggestions = _buildSuggestions(active.query);
    final queryChanged = active.query != previousQuery;
    setState(() {
      _activeTag = active;
      _suggestions = suggestions;
      _tagMenuOpen = true;
      _selectedSuggestion = queryChanged
          ? 0
          : _selectedSuggestion.clamp(0, math.max(0, suggestions.length - 1));
    });
    _tagOverlay.show();
    _updatePopupGeometry();
  }

  List<TagSuggestion> _buildSuggestions(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    final tags = widget.controller.tags;
    final counts = widget.controller.tagNoteCounts;
    final startsWith = <TagSuggestion>[];
    final contains = <TagSuggestion>[];
    for (final tag in tags) {
      final name = tag.name.toLowerCase();
      if (query.isEmpty) {
        startsWith.add(
          TagSuggestion(
            name: tag.name,
            tagId: tag.id,
            count: counts[tag.id] ?? 0,
          ),
        );
      } else if (name.startsWith(query)) {
        startsWith.add(
          TagSuggestion(
            name: tag.name,
            tagId: tag.id,
            count: counts[tag.id] ?? 0,
          ),
        );
      } else if (name.contains(query)) {
        contains.add(
          TagSuggestion(
            name: tag.name,
            tagId: tag.id,
            count: counts[tag.id] ?? 0,
          ),
        );
      }
    }
    final suggestions = <TagSuggestion>[...startsWith, ...contains];
    final hasExact = tags.any((tag) => tag.name.toLowerCase() == query);
    if (query.isNotEmpty && !hasExact) {
      final clean = rawQuery.trim();
      if (clean.isNotEmpty) {
        suggestions.add(TagSuggestion(name: clean));
      }
    }
    return suggestions;
  }

  void _moveSuggestion(int delta) {
    if (_suggestions.isEmpty) {
      return;
    }
    setState(() {
      _selectedSuggestion = (_selectedSuggestion + delta) % _suggestions.length;
      if (_selectedSuggestion < 0) {
        _selectedSuggestion += _suggestions.length;
      }
    });
    _scrollToSelectedSuggestion();
  }

  void _scrollToSelectedSuggestion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_tagScroll.hasClients) {
        return;
      }
      final position = _tagScroll.position;
      if (!position.hasContentDimensions) {
        return;
      }
      final itemTop = 5 + _selectedSuggestion * 41.0;
      final itemBottom = itemTop + 41;
      final currentTop = position.pixels;
      final currentBottom = currentTop + position.viewportDimension;
      if (itemTop < currentTop) {
        _tagScroll.animateTo(
          itemTop.clamp(0, position.maxScrollExtent),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
        );
      } else if (itemBottom > currentBottom) {
        _tagScroll.animateTo(
          (itemBottom - position.viewportDimension).clamp(
            0,
            position.maxScrollExtent,
          ),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _closeTagMenu({bool keepFocus = true}) {
    if (!_tagMenuOpen) {
      return;
    }
    _tagOverlay.hide();
    if (mounted) {
      setState(() {
        _tagMenuOpen = false;
        _activeTag = null;
        _suggestions = [];
        _selectedSuggestion = 0;
      });
    }
    if (keepFocus && mounted) {
      _focusNode.requestFocus();
    }
  }

  void _updatePopupGeometry() {
    if (!mounted || !_tagMenuOpen) {
      return;
    }
    final box = _editorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) {
      return;
    }
    final menuWidth = _menuWidth;
    final menuHeight = _menuHeight;
    final screen = MediaQuery.sizeOf(context);
    final targetOrigin = box.localToGlobal(Offset.zero);
    final boxSize = box.size;

    var left = targetOrigin.dx + 2;
    left = left.clamp(8.0, math.max(8.0, screen.width - menuWidth - 8.0));
    var top = targetOrigin.dy + boxSize.height + 6;
    if (top + menuHeight > screen.height - 8) {
      final above = targetOrigin.dy - menuHeight - 6;
      top = above.clamp(8.0, math.max(8.0, screen.height - menuHeight - 8.0));
    }
    _popupLeft = left;
    _popupTop = top;
  }

  double get _menuWidth {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return math.min(284.0, math.max(180.0, screenWidth - 24));
  }

  double get _menuHeight {
    final visibleRows = math.min(_suggestions.length, 6);
    final listHeight = _suggestions.isEmpty ? 0.0 : visibleRows * 41.0;
    final emptyHeight = _suggestions.isEmpty ? 54.0 : 0.0;
    return emptyHeight + listHeight + 34;
  }

  KeyEventResult? _onEditorKey(KeyEvent event, Node? node) {
    if (event is KeyUpEvent) {
      return null;
    }
    final key = event.logicalKey;
    final action = _shortcuts?.actionFor(event);
    if (event is KeyDownEvent && action != null) {
      switch (action) {
        case ShortcutAction.sendNote:
          unawaited(_submit());
          return KeyEventResult.handled;
        case ShortcutAction.bold:
          _applyFormatting(
            () => RichMarkdownFormatting.bold(_editorController),
          );
          return KeyEventResult.handled;
        case ShortcutAction.italic:
          _applyFormatting(
            () => RichMarkdownFormatting.italic(_editorController),
          );
          return KeyEventResult.handled;
        case ShortcutAction.link:
          unawaited(_editLink());
          return KeyEventResult.handled;
        case ShortcutAction.inlineCode:
          _applyFormatting(
            () => RichMarkdownFormatting.inlineCode(_editorController),
          );
          return KeyEventResult.handled;
        case ShortcutAction.strikethrough:
          _applyFormatting(
            () => RichMarkdownFormatting.strikethrough(_editorController),
          );
          return KeyEventResult.handled;
        case ShortcutAction.toggleSidebar:
        case ShortcutAction.openSettings:
          break;
      }
    }

    if (!_tagMenuOpen) {
      return null;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveSuggestion(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveSuggestion(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.tab) {
      if (_suggestions.isEmpty) {
        _closeTagMenu();
        return null;
      }
      _selectSuggestion(
        _suggestions[_selectedSuggestion.clamp(0, _suggestions.length - 1)],
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _closeTagMenu();
      return KeyEventResult.handled;
    }
    return null;
  }

  void _applyFormatting(VoidCallback action) {
    _closeTagMenu(keepFocus: false);
    action();
    _focusNode.requestFocus();
  }

  Future<void> _editLink() async {
    _closeTagMenu(keepFocus: false);
    final plainText = _plainText;
    final selection = _editorController.selection;
    if (!selection.isValid) {
      return;
    }
    final normalized = TextSelection(
      baseOffset: selection.start.clamp(0, plainText.length),
      extentOffset: selection.end.clamp(0, plainText.length),
    );
    final attributes = _editorController.getSelectionStyle().attributes;
    final existingUrl = attributes[Attribute.link.key]?.value;
    final url = await showLinkEditorDialog(
      context,
      initialUrl: existingUrl is String ? existingUrl : null,
      hasSelection: !normalized.isCollapsed,
    );
    if (!mounted) {
      return;
    }
    if (url == null) {
      _focusNode.requestFocus();
      return;
    }
    RichMarkdownFormatting.applyLink(
      _editorController,
      selection: normalized,
      url: url,
    );
    setState(() {});
    _focusNode.requestFocus();
  }

  void _selectSuggestion(TagSuggestion suggestion) {
    final active = _activeTag;
    if (active == null) {
      _closeTagMenu();
      return;
    }
    final text = _plainText;
    final before = text.substring(0, active.start);
    final after = text.substring(active.end);
    final suffix = after.isEmpty || !RegExp(r'^\s').hasMatch(after) ? ' ' : '';
    final replacement = '#${suggestion.name}$suffix';
    final caret = before.length + replacement.length;

    _suppressTagMenu = true;
    _editorController.replaceText(
      active.start,
      active.end - active.start,
      replacement,
      TextSelection.collapsed(offset: caret),
    );
    _suppressTagMenu = false;
    _closeTagMenu(keepFocus: true);
    _focusNode.requestFocus();
  }

  Future<void> _pickImages() async {
    if (_submitting) {
      return;
    }
    try {
      final files = await openFiles(
        acceptedTypeGroups: const [_imageTypeGroup],
        confirmButtonText: '添加',
      );
      if (!mounted || files.isEmpty) {
        return;
      }
      _addImagePaths(
        files.map((file) => (path: file.path, name: file.name)).toList(),
      );
    } catch (_) {
      _showMessage('无法打开图片选择器，请重试。', error: true);
    }
  }

  void _handleDrop(DropDoneDetails details) {
    setState(() => _dragActive = false);
    if (!mounted || _submitting) {
      return;
    }
    final files = <({String path, String name})>[];
    for (final file in details.files) {
      files.add((path: file.path, name: file.name));
    }
    _addImagePaths(files);
  }

  void _addImagePaths(List<({String path, String name})> candidates) {
    final accepted = <_ComposerImage>[];
    var rejected = 0;
    final knownPaths = {
      for (final image in _images)
        if (image.pending != null) image.pending!.sourcePath,
    };
    for (final candidate in candidates) {
      final extension = p.extension(candidate.name).replaceFirst('.', '');
      if (!_supportedImageExtensions.contains(extension.toLowerCase())) {
        rejected++;
        continue;
      }
      if (!knownPaths.add(candidate.path)) {
        continue;
      }
      accepted.add(
        _ComposerImage.pending(
          ImageInput(sourcePath: candidate.path, fileName: candidate.name),
        ),
      );
    }
    if (accepted.isEmpty) {
      if (rejected > 0) {
        _showMessage('只支持 PNG、JPG、GIF、WebP 和 BMP 图片。', error: true);
      }
      return;
    }
    setState(() => _images.addAll(accepted));
    if (rejected > 0) {
      _showMessage('已忽略 $rejected 个不支持的文件。');
    }
  }

  void _removeImage(_ComposerImage image) {
    setState(() => _images.remove(image));
  }

  Future<void> _submit() async {
    if (!_canSend) {
      return;
    }
    _closeTagMenu(keepFocus: false);
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final payload = ComposerPayload(
      content: documentToMarkdown(_editorController.document),
      retainedAttachments: _images
          .where((image) => image.existing != null)
          .map((image) => image.existing!)
          .toList(growable: false),
      newImages: _images
          .where((image) => image.pending != null)
          .map((image) => image.pending!)
          .toList(growable: false),
    );

    try {
      await widget.onSubmit(payload);
      if (!mounted) {
        return;
      }
      if (!_isEditing) {
        _suppressTagMenu = true;
        _editorController.document = Document();
        _suppressTagMenu = false;
        setState(() {
          _images.clear();
          _suggestions = [];
          _activeTag = null;
          _tagMenuOpen = false;
        });
        _focusNode.requestFocus();
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is StoreException ? error.message : '保存失败，请重试。',
          error: true,
        );
        _focusNode.requestFocus();
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showMessage(String message, {bool error = false}) {
    showAppSnackBar(context, message, error: error);
  }

  String _previewPath(_ComposerImage image) {
    if (image.existing != null) {
      return widget.controller.attachmentPath(image.existing!);
    }
    return image.pending!.sourcePath;
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final dropEnabled = (route?.isCurrent ?? true) && !_submitting;

    return DropTarget(
      enable: dropEnabled,
      onDragEntered: (_) {
        if (!_dragActive && dropEnabled) {
          setState(() => _dragActive = true);
        }
      },
      onDragExited: (_) {
        if (_dragActive) {
          setState(() => _dragActive = false);
        }
      },
      onDragDone: _handleDrop,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildEditor(context),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topLeft,
                child: _images.isEmpty
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _buildAttachments(context),
                      ),
              ),
              Padding(
                padding: EdgeInsets.only(top: _images.isEmpty ? 4 : 8),
                child: _buildToolbar(context),
              ),
            ],
          ),
          if (_dragActive) Positioned.fill(child: _buildDropOverlay(context)),
        ],
      ),
    );
  }

  Widget _buildEditor(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final newWidth = constraints.maxWidth;
        if ((_editorWidth - newWidth).abs() > 0.5) {
          _editorWidth = newWidth;
          if (_tagMenuOpen) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _tagMenuOpen) {
                setState(_updatePopupGeometry);
              }
            });
          }
        }
        return OverlayPortal(
          controller: _tagOverlay,
          overlayChildBuilder: (overlayContext) {
            if (!_tagMenuOpen) {
              return const SizedBox.shrink();
            }
            final screen = MediaQuery.sizeOf(overlayContext);
            return SizedBox(
              width: screen.width,
              height: screen.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: _popupLeft,
                    top: _popupTop,
                    child: TextFieldTapRegion(
                      child: TagAutocompleteMenu(
                        suggestions: _suggestions,
                        selectedIndex: _selectedSuggestion,
                        query: _activeTag?.query ?? '',
                        scrollController: _tagScroll,
                        width: _menuWidth,
                        onSelect: _selectSuggestion,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          child: SizedBox(
            key: _editorKey,
            width: double.infinity,
            child: _buildRichEditor(context),
          ),
        );
      },
    );
  }

  Widget _buildRichEditor(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scaling = theme.scaling;
    final densityGap = theme.density.baseGap * scaling;
    final contentPadding = theme.density.baseContentPadding * scaling;
    final inputPadding = EdgeInsets.symmetric(
      horizontal: contentPadding * 0.75,
      vertical: densityGap,
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.input.withValues(alpha: 0.3),
        borderRadius: context.radiusMd,
        border: Border.all(color: colors.border),
      ),
      child: QuillEditor(
        focusNode: _focusNode,
        scrollController: _editorScroll,
        controller: _editorController,
        config: QuillEditorConfig(
          placeholder: widget.placeholder,
          padding: inputPadding,
          minHeight: widget.embedded ? 176 : 116,
          maxHeight: widget.embedded ? 360 : 240,
          autoFocus: false,
          scrollable: true,
          showCursor: true,
          onKeyPressed: _onEditorKey,
          characterShortcutEvents: standardCharactersShortcutEvents,
          spaceShortcutEvents: [
            formatOrderedNumberToList,
            formatHyphenToBulletList,
          ],
          customStyles: _richTextStyles(context),
          textSelectionThemeData: TextSelectionThemeData(
            cursorColor: colors.primary,
            selectionColor: colors.primary.withValues(alpha: 0.25),
          ),
          onTapOutsideEnabled: true,
          onTapOutside: (event, focusNode) {
            _closeTagMenu(keepFocus: false);
            focusNode.unfocus();
          },
        ),
      ),
    );
  }

  DefaultStyles _richTextStyles(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final base = theme.typography.p.copyWith(
      color: colors.foreground,
      height: 1.62,
    );
    const horizontal = HorizontalSpacing(0, 0);
    const zero = VerticalSpacing.zero;
    final inlineCodeStyle = theme.typography.inlineCode.copyWith(
      color: colors.foreground,
      fontSize: (base.fontSize ?? 16) - 1,
      height: 1.45,
    );
    return DefaultStyles(
      color: colors.foreground,
      paragraph: DefaultTextBlockStyle(base, horizontal, zero, zero, null),
      bold: const TextStyle(fontWeight: FontWeight.w600),
      italic: const TextStyle(fontStyle: FontStyle.italic),
      strikeThrough: TextStyle(
        decoration: TextDecoration.lineThrough,
        decorationColor: colors.mutedForeground,
      ),
      inlineCode: InlineCodeStyle(
        style: inlineCodeStyle,
        backgroundColor: colors.muted,
        radius: const Radius.circular(3),
      ),
      link: base.copyWith(
        color: colors.foreground,
        decoration: TextDecoration.underline,
        decorationColor: colors.mutedForeground,
        decorationThickness: 1.2,
        fontWeight: FontWeight.w500,
      ),
      lists: DefaultListBlockStyle(
        base,
        horizontal,
        const VerticalSpacing(6, 0),
        const VerticalSpacing(0, 6),
        null,
        null,
      ),
      quote: DefaultTextBlockStyle(
        base.copyWith(
          color: colors.mutedForeground,
          fontStyle: FontStyle.italic,
        ),
        horizontal,
        const VerticalSpacing(6, 0),
        const VerticalSpacing(6, 2),
        BoxDecoration(
          border: Border(left: BorderSide(color: colors.border, width: 2)),
        ),
      ),
      placeHolder: DefaultTextBlockStyle(
        base.copyWith(color: colors.mutedForeground),
        horizontal,
        zero,
        zero,
        null,
      ),
    );
  }

  Widget _buildAttachments(BuildContext context) {
    return SizedBox(
      height: 84,
      child: SingleChildScrollView(
        controller: _attachmentScroll,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < _images.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              _buildThumbnail(context, _images[index]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context, _ComposerImage image) {
    final path = _previewPath(image);
    final name = image.pending?.fileName ?? image.existing?.fileName ?? '';
    return _AttachmentThumbnail(
      path: path,
      fileName: name,
      onPreview: () => showImagePreview(context, path: path, fileName: name),
      onRemove: _submitting ? null : () => _removeImage(image),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final sendLabel = widget.submitLabel ?? (_isEditing ? '保存' : '发送');
    return LayoutBuilder(
      builder: (context, constraints) {
        final showShortcutHint = constraints.maxWidth >= 560;
        return Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: MarkdownFormattingToolbar(
                  controller: _editorController,
                  enabled: !_submitting,
                  onAction: () => _focusNode.requestFocus(),
                  onLink: () => unawaited(_editLink()),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              tooltip: (context) =>
                  const TooltipContainer(child: Text('添加图片，也可直接拖入')),
              child: IconButton.ghost(
                enabled: !_submitting,
                onPressed: _submitting ? null : _pickImages,
                icon: const Icon(LucideIcons.imagePlus),
              ),
            ),
            if (showShortcutHint)
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 8),
                child: Text(_isMac ? '⌘ ↵' : 'Ctrl ↵').xSmall().muted(),
              ),
            PrimaryButton(
              size: ButtonSize.small,
              onPressed: _canSend ? _submit : null,
              trailing: _submitting
                  ? null
                  : const Icon(LucideIcons.arrowUp, size: 15),
              child: Text(_submitting ? '保存中…' : sendLabel),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDropOverlay(BuildContext context) {
    final colors = context.colors;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.06),
          borderRadius: context.radiusMd,
          border: Border.all(color: colors.primary, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.imagePlus, size: 24, color: colors.primary),
              const SizedBox(height: 8),
              const Text('松开以添加图片').small().medium(),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isMac => defaultTargetPlatform == TargetPlatform.macOS;
}

class _ComposerImage {
  const _ComposerImage._({this.existing, this.pending});

  factory _ComposerImage.existing(NoteAttachment attachment) =>
      _ComposerImage._(existing: attachment);

  factory _ComposerImage.pending(ImageInput input) =>
      _ComposerImage._(pending: input);

  final NoteAttachment? existing;
  final ImageInput? pending;
}

class _AttachmentThumbnail extends StatefulWidget {
  const _AttachmentThumbnail({
    required this.path,
    required this.fileName,
    required this.onPreview,
    required this.onRemove,
  });

  final String path;
  final String fileName;
  final VoidCallback onPreview;
  final VoidCallback? onRemove;

  @override
  State<_AttachmentThumbnail> createState() => _AttachmentThumbnailState();
}

class _AttachmentThumbnailState extends State<_AttachmentThumbnail> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      label: '预览图片 ${widget.fileName}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onPreview,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colors.muted,
              borderRadius: context.radiusSm,
              border: Border.all(
                color: _hovered ? colors.foreground : colors.border,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(
                  File(widget.path),
                  fit: BoxFit.cover,
                  cacheWidth: 180,
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Icon(
                        LucideIcons.imageOff,
                        size: 20,
                        color: colors.mutedForeground,
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Semantics(
                    button: true,
                    label: '移除图片',
                    child: GestureDetector(
                      onTap: widget.onRemove,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: _hovered
                              ? context.imageActionBackgroundHover
                              : context.imageActionBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.x,
                          size: 13,
                          color: context.imageActionForeground,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
