import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../data/local_store.dart';
import '../models/note.dart';
import '../state/notes_controller.dart';
import '../state/shortcut_controller.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../ui/composer/note_composer.dart';
import '../ui/dialogs/delete_note_dialog.dart';
import '../ui/dialogs/edit_note_dialog.dart';
import '../ui/dialogs/settings_dialog.dart';
import '../ui/sidebar.dart';
import '../ui/timeline/note_timeline.dart';
import '../ui/widgets/app_feedback.dart';
import 'widgets/chrome_icon_button.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final NotesController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const double _sidebarBreakpoint = 980;
  static const double _sidebarWidth = 244;
  static const double _contentMaxWidth = 860;
  static const double _topBarHeight = 56;

  final ScrollController _timelineScroll = ScrollController();

  bool _sidebarCollapsed = false;
  bool _mobileNavOpen = false;
  bool _warningShown = false;
  ShortcutController? _shortcuts;

  NotesController get controller => widget.controller;

  bool get _isCompact => MediaQuery.sizeOf(context).width < _sidebarBreakpoint;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleShortcutKey);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shortcuts = ShortcutScope.maybeOf(context);
    if (!_isCompact && _mobileNavOpen) {
      _mobileNavOpen = false;
    }
    if (!_warningShown) {
      _warningShown = true;
      final warning = controller.loadWarning;
      if (warning != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            showAppSnackBar(context, warning, error: true);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleShortcutKey);
    _timelineScroll.dispose();
    super.dispose();
  }

  /// Global shortcuts for the app chrome. Bindings live in [ShortcutScope] so
  /// they can be changed from the settings dialog.
  bool _handleShortcutKey(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return false;
    }
    // Leave modal surfaces (dialogs, overlays) alone.
    if (ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
    switch (_shortcuts?.actionFor(event)) {
      case ShortcutAction.toggleSidebar:
        _toggleSidebar();
        return true;
      case ShortcutAction.openSettings:
        unawaited(showSettingsDialog(context));
        return true;
      case null:
      case ShortcutAction.sendNote:
      case ShortcutAction.bold:
      case ShortcutAction.italic:
      case ShortcutAction.link:
      case ShortcutAction.inlineCode:
      case ShortcutAction.strikethrough:
        return false;
    }
  }

  void _toggleSidebar() {
    if (_isCompact) {
      setState(() => _mobileNavOpen = !_mobileNavOpen);
    } else {
      setState(() => _sidebarCollapsed = !_sidebarCollapsed);
    }
  }

  void _scrollTimelineToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _timelineScroll.hasClients) {
        _timelineScroll.jumpTo(0);
      }
    });
  }

  void _closeMobileNavigation() {
    if (_mobileNavOpen) {
      setState(() => _mobileNavOpen = false);
    }
  }

  void _selectAllNotes() {
    controller.selectAllNotes();
    _closeMobileNavigation();
    _scrollTimelineToTop();
  }

  void _selectTag(String tagId) {
    controller.selectTag(tagId);
    _closeMobileNavigation();
    _scrollTimelineToTop();
  }

  void _selectDay(DateTime day) {
    controller.toggleDay(day);
    _closeMobileNavigation();
    _scrollTimelineToTop();
  }

  void _selectTagByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final tag in controller.tags) {
      if (tag.name.toLowerCase() == normalized) {
        _selectTag(tag.id);
        return;
      }
    }
    showAppSnackBar(context, '没有找到这个标签。', error: true);
  }

  void _openNavigation() {
    if (_isCompact) {
      setState(() => _mobileNavOpen = true);
    } else if (_sidebarCollapsed) {
      setState(() => _sidebarCollapsed = false);
    }
  }

  Future<void> _createNote(ComposerPayload payload) async {
    await controller.addNote(
      content: payload.content,
      images: payload.newImages,
    );
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _timelineScroll.hasClients) {
        _timelineScroll.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _editNote(Note note) async {
    final changed = await showEditNoteDialog(
      context,
      controller: controller,
      note: note,
    );
    if (changed == true && mounted) {
      showAppSnackBar(context, '笔记已更新');
    }
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDeleteNoteDialog(context);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await controller.deleteNote(note.id);
      if (mounted) {
        showAppSnackBar(context, '笔记已删除');
      }
    } on StoreException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, error: true);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, '删除失败，请重试。', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = _isCompact;
    final showInlineSidebar = !compact && !_sidebarCollapsed;
    final selectedTag = controller.selectedTag;

    return ColoredBox(
      color: context.colors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compact)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  width: _sidebarCollapsed ? 0 : _sidebarWidth,
                  child: _sidebarCollapsed
                      ? const SizedBox.shrink()
                      : ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topLeft,
                            minWidth: _sidebarWidth,
                            maxWidth: _sidebarWidth,
                            child: SizedBox(
                              width: _sidebarWidth,
                              height: double.infinity,
                              child: Sidebar(
                                controller: controller,
                                onCollapse: () =>
                                    setState(() => _sidebarCollapsed = true),
                                onSelectAll: _selectAllNotes,
                                onSelectTag: _selectTag,
                                onSelectDay: _selectDay,
                              ),
                            ),
                          ),
                        ),
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final inset = _contentInsetForWidth(constraints.maxWidth);
                    final topBarPadding = showInlineSidebar
                        ? EdgeInsets.symmetric(horizontal: inset)
                        : EdgeInsets.only(
                            left: math.max(
                              0.0,
                              inset - ChromeIconButton.iconInset,
                            ),
                            right: inset,
                          );
                    return Scaffold(
                      headers: [
                        AppBar(
                          key: const ValueKey('main-topbar'),
                          height: _topBarHeight,
                          padding: topBarPadding,
                          useSafeArea: false,
                          alignment: Alignment.centerLeft,
                          title: Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              if (!showInlineSidebar) ...[
                                ChromeIconButton(
                                  key: const ValueKey(
                                    'appbar-navigation-toggle',
                                  ),
                                  icon: LucideIcons.panelLeftOpen,
                                  tooltip: '打开导航栏',
                                  onPressed: _openNavigation,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  _buildTitle(selectedTag?.name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ).base().semiBold(),
                              ),
                              const SizedBox(width: 8),
                              SecondaryBadge(
                                child: Text(
                                  '${controller.visibleNotes.length}',
                                ),
                              ),
                            ],
                          ),
                          trailing: [
                            if (controller.hasActiveFilter)
                              compact
                                  ? Tooltip(
                                      tooltip: (context) =>
                                          const TooltipContainer(
                                            child: Text('清除筛选'),
                                          ),
                                      child: IconButton.ghost(
                                        icon: const Icon(LucideIcons.x),
                                        onPressed: _selectAllNotes,
                                        size: ButtonSize.small,
                                      ),
                                    )
                                  : OutlineButton(
                                      size: ButtonSize.small,
                                      onPressed: _selectAllNotes,
                                      child: const Text('清除筛选'),
                                    ),
                            _SaveStatus(storageError: controller.storageError),
                          ],
                        ),
                        const Divider(height: 1),
                      ],
                      child: _buildContent(context, constraints.maxWidth),
                    );
                  },
                ),
              ),
            ],
          ),
          if (compact && _mobileNavOpen) ...[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeMobileNavigation,
                child: ColoredBox(color: context.scrimColor),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: _sidebarWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: context.drawerShadowColor,
                      blurRadius: 24,
                      offset: const Offset(4, 0),
                    ),
                  ],
                ),
                child: Sidebar(
                  controller: controller,
                  drawerMode: true,
                  onCollapse: _closeMobileNavigation,
                  onSelectAll: _selectAllNotes,
                  onSelectTag: _selectTag,
                  onSelectDay: _selectDay,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _responsivePaddingForWidth(double width) => width < 560
      ? 14.0
      : width < 900
      ? 22.0
      : 28.0;

  String _buildTitle(String? selectedTagName) {
    final day = controller.selectedDay;
    final parts = <String>[
      if (selectedTagName != null) '# $selectedTagName',
      if (day != null) formatFilterDay(day),
    ];
    return parts.isEmpty ? '全部笔记' : parts.join(' · ');
  }

  /// Horizontal inset of the content column, including the blank space added
  /// by centering content narrower than the page.
  double _contentInsetForWidth(double width) => math.max(
    _responsivePaddingForWidth(width),
    (width - _contentMaxWidth) / 2,
  );

  Widget _buildContent(BuildContext context, double paneWidth) {
    final horizontalPadding = _responsivePaddingForWidth(paneWidth);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 18, horizontalPadding, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NoteComposer(
                controller: controller,
                autoFocus: true,
                onSubmit: _createNote,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: NoteTimeline(
                  controller: controller,
                  scrollController: _timelineScroll,
                  onEdit: _editNote,
                  onDelete: _deleteNote,
                  onClearFilter: _selectAllNotes,
                  onTagNameTap: _selectTagByName,
                  onTagTap: _selectTag,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({required this.storageError});

  final String? storageError;

  @override
  Widget build(BuildContext context) {
    final failed = storageError != null;
    final badge = failed
        ? DestructiveBadge(child: const Text('保存异常'))
        : const OutlineBadge(child: Text('已保存'));
    return Tooltip(
      tooltip: (context) => TooltipContainer(
        child: Text(failed ? storageError! : '所有更改都会即时保存到这台设备'),
      ),
      child: badge,
    );
  }
}
