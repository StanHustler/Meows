import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../data/local_store.dart';
import '../../models/note.dart';
import '../../models/note_attachment.dart';
import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/tag_parser.dart';
import '../dialogs/image_preview_dialog.dart';
import '../editor/formatting_toolbar.dart';
import '../editor/markdown_editing_controller.dart';
import '../editor/markdown_formatting.dart';
import '../editor/tag_autocomplete_menu.dart';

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
  late final MarkdownEditingController _textController;
  late final FocusNode _focusNode;
  final OverlayPortalController _tagOverlay = OverlayPortalController();
  final ScrollController _editorScroll = ScrollController();
  final ScrollController _tagScroll = ScrollController();
  final ScrollController _attachmentScroll = ScrollController();
  final GlobalKey _editorKey = GlobalKey();
  final Object _editorTapGroup = Object();

  final List<_ComposerImage> _images = [];
  List<TagSuggestion> _suggestions = [];
  ActiveTagQuery? _activeTag;
  bool _tagMenuOpen = false;
  bool _suppressTagMenu = false;
  bool _dragActive = false;
  bool _submitting = false;
  bool _focused = false;
  late String _lastText;
  int _selectedSuggestion = 0;
  double _editorWidth = 0;
  double _popupLeft = 0;
  double _popupTop = 0;

  bool get _isEditing => widget.initialNote != null;
  bool get _canSend =>
      !_submitting &&
      (_textController.text.trim().isNotEmpty || _images.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _textController = MarkdownEditingController(
      text: widget.initialNote?.content ?? '',
    );
    _lastText = _textController.text;
    _focusNode = FocusNode(
      debugLabel: 'meows-composer',
      onKeyEvent: _onEditorKey,
    );
    if (widget.initialNote != null) {
      for (final attachment in widget.initialNote!.attachments) {
        _images.add(_ComposerImage.existing(attachment));
      }
    }
    _textController.addListener(_handleEditorChanged);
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
  void dispose() {
    _textController.removeListener(_handleEditorChanged);
    _focusNode.removeListener(_handleFocusChanged);
    _textController.dispose();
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
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
    if (!_focusNode.hasFocus && _tagMenuOpen) {
      _closeTagMenu(keepFocus: false);
    }
  }

  void _handleEditorChanged() {
    if (!mounted) {
      return;
    }
    final currentText = _textController.text;
    final textChanged = currentText != _lastText;
    _lastText = currentText;
    if (_suppressTagMenu) {
      setState(() {});
      return;
    }
    if (!textChanged) {
      // Merely moving the caret (including autofocus) should not pop open the
      // tag menu. If it was already open, dismiss it so it cannot go stale.
      if (_tagMenuOpen) {
        _closeTagMenu();
      }
      return;
    }

    final value = _textController.value;
    final selection = value.selection;
    ActiveTagQuery? active;
    if (selection.isValid && selection.isCollapsed) {
      active = findActiveTagQuery(value.text, selection.extentOffset);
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
    if (!mounted || !_tagMenuOpen || _editorWidth <= 0) {
      return;
    }
    final box = _editorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) {
      return;
    }
    final painter = TextPainter(
      text: _textController.buildTextSpan(
        context: context,
        withComposing: false,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    painter.layout(maxWidth: _editorWidth);
    final selection = _textController.selection;
    final caretOffset = selection.isValid
        ? selection.extentOffset
        : _textController.text.length;
    final caret = painter.getOffsetForCaret(
      TextPosition(offset: caretOffset),
      Rect.zero,
    );
    final lineHeight = painter.preferredLineHeight;
    painter.dispose();

    final menuWidth = _menuWidth;
    final menuHeight = _menuHeight;
    final screen = MediaQuery.sizeOf(context);
    final targetOrigin = box.localToGlobal(Offset.zero);
    final scrollOffset = _editorScroll.hasClients ? _editorScroll.offset : 0.0;

    var left = targetOrigin.dx + caret.dx;
    left = left.clamp(8.0, math.max(8.0, screen.width - menuWidth - 8.0));
    var top = targetOrigin.dy + caret.dy - scrollOffset + lineHeight + 7;
    if (top + menuHeight > screen.height - 8) {
      final above = targetOrigin.dy + caret.dy - scrollOffset - menuHeight - 7;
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

  KeyEventResult _onEditorKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final primary = keyboard.isControlPressed || keyboard.isMetaPressed;
    final key = event.logicalKey;

    if (event is KeyDownEvent && primary) {
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        unawaited(_submit());
        return KeyEventResult.handled;
      }
      if (keyboard.isShiftPressed && key == LogicalKeyboardKey.keyX) {
        _applyFormatting(
          () => MarkdownFormatting.strikethrough(_textController),
        );
        return KeyEventResult.handled;
      }
      if (!keyboard.isShiftPressed) {
        if (key == LogicalKeyboardKey.keyB) {
          _applyFormatting(() => MarkdownFormatting.bold(_textController));
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyI) {
          _applyFormatting(() => MarkdownFormatting.italic(_textController));
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyK) {
          _applyFormatting(() => MarkdownFormatting.link(_textController));
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.backquote) {
          _applyFormatting(
            () => MarkdownFormatting.inlineCode(_textController),
          );
          return KeyEventResult.handled;
        }
      }
    }

    if (!_tagMenuOpen) {
      return KeyEventResult.ignored;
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
        return KeyEventResult.ignored;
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
    return KeyEventResult.ignored;
  }

  void _applyFormatting(VoidCallback action) {
    _closeTagMenu(keepFocus: false);
    action();
    _focusNode.requestFocus();
  }

  void _selectSuggestion(TagSuggestion suggestion) {
    final active = _activeTag;
    if (active == null) {
      _closeTagMenu();
      return;
    }
    final text = _textController.text;
    final before = text.substring(0, active.start);
    final after = text.substring(active.end);
    final suffix = after.isEmpty || !RegExp(r'^\s').hasMatch(after) ? ' ' : '';
    final replacement = '#${suggestion.name}$suffix';
    final newText = before + replacement + after;
    final caret = before.length + replacement.length;

    _suppressTagMenu = true;
    _textController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: caret),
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
      _showMessage('无法打开图片选择器，请重试。');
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
        _showMessage('只支持 PNG、JPG、GIF、WebP 和 BMP 图片。');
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
      content: _textController.text,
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
        _textController.clear();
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
        _showMessage(error is StoreException ? error.message : '保存失败，请重试。');
        _focusNode.requestFocus();
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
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
    final card = _buildCard(context);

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
          card,
          if (_dragActive)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      widget.embedded ? 12 : 17,
                    ),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: AppColors.accent,
                        size: 26,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '松开以添加图片',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final horizontal = widget.embedded ? 0.0 : 18.0;
    final vertical = widget.embedded ? 0.0 : 15.0;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(horizontal, vertical, horizontal, 0),
          child: _buildEditor(context),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: _images.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    widget.embedded ? 12 : 10,
                    horizontal,
                    0,
                  ),
                  child: _buildAttachments(),
                ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontal,
            _images.isEmpty ? 7 : 9,
            horizontal,
            widget.embedded ? 0 : 10,
          ),
          child: _buildToolbar(),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _focused
              ? AppColors.accent.withValues(alpha: 0.34)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: _focused ? 0.05 : 0.032),
            blurRadius: _focused ? 22 : 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: content,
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
                    child: TapRegion(
                      groupId: _editorTapGroup,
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
          child: TextField(
            key: _editorKey,
            controller: _textController,
            focusNode: _focusNode,
            scrollController: _editorScroll,
            groupId: _editorTapGroup,
            onTapOutside: (_) {
              _closeTagMenu(keepFocus: false);
              _focusNode.unfocus();
            },
            minLines: widget.embedded ? 5 : 4,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textAlignVertical: TextAlignVertical.top,
            cursorWidth: 1.6,
            cursorRadius: const Radius.circular(2),
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
              fontSize: 15.5,
              height: 1.62,
              color: AppColors.ink,
              letterSpacing: 0.05,
            ),
            scrollPadding: const EdgeInsets.all(24),
            decoration: InputDecoration.collapsed(
              hintText: widget.placeholder,
              hintStyle: const TextStyle(
                fontSize: 15.5,
                height: 1.62,
                color: AppColors.inkFaint,
                letterSpacing: 0.05,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachments() {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      child: SizedBox(
        height: 88,
        child: Scrollbar(
          controller: _attachmentScroll,
          scrollbarOrientation: ScrollbarOrientation.bottom,
          child: ListView.separated(
            controller: _attachmentScroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 4),
            itemCount: _images.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final image = _images[index];
              final path = _previewPath(image);
              final name =
                  image.pending?.fileName ?? image.existing?.fileName ?? '';
              return _AttachmentThumbnail(
                path: path,
                fileName: name,
                onPreview: () =>
                    showImagePreview(context, path: path, fileName: name),
                onRemove: _submitting ? null : () => _removeImage(image),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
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
                  controller: _textController,
                  enabled: !_submitting,
                  onAction: () => _focusNode.requestFocus(),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              message: '添加图片，也可直接拖入',
              child: IconButton(
                onPressed: _submitting ? null : _pickImages,
                icon: Icon(
                  Icons.add_photo_alternate_outlined,
                  color: _images.isEmpty ? AppColors.inkSoft : AppColors.accent,
                ),
              ),
            ),
            const SizedBox(width: 4),
            if (showShortcutHint)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  _isMac ? '⌘ ↵' : 'Ctrl ↵',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            FilledButton(
              onPressed: _canSend ? _submit : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 37),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(sendLabel),
                        const SizedBox(width: 5),
                        const Icon(Icons.arrow_upward_rounded, size: 15),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  bool get _isMac => Theme.of(context).platform == TargetPlatform.macOS;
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
            duration: const Duration(milliseconds: 130),
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _hovered ? AppColors.borderStrong : AppColors.border,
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
                    return const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 20,
                        color: AppColors.inkFaint,
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Tooltip(
                    message: '移除图片',
                    child: GestureDetector(
                      onTap: widget.onRemove,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: 21,
                        height: 21,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(
                            alpha: _hovered ? 0.62 : 0.38,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: Colors.white,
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
