import 'package:flutter/material.dart';

import '../data/local_store.dart';
import '../models/note.dart';
import '../models/note_tag.dart';
import '../state/notes_controller.dart';
import '../theme/app_theme.dart';
import '../ui/composer/note_composer.dart';
import '../ui/dialogs/delete_note_dialog.dart';
import '../ui/dialogs/edit_note_dialog.dart';
import '../ui/sidebar.dart';
import '../ui/timeline/note_timeline.dart';
import '../ui/widgets/app_feedback.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final NotesController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const double _sidebarBreakpoint = 980;
  static const double _sidebarWidth = 268;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _timelineScroll = ScrollController();

  bool _sidebarCollapsed = false;
  bool? _wasCompact;
  bool _warningShown = false;

  NotesController get controller => widget.controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final compact = MediaQuery.sizeOf(context).width < _sidebarBreakpoint;
    if (_wasCompact == true && !compact) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _closeDrawerIfOpen();
      });
    }
    _wasCompact = compact;

    if (!_warningShown) {
      _warningShown = true;
      final warning = controller.loadWarning;
      if (warning != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            showAppSnackBar(context, warning);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _timelineScroll.dispose();
    super.dispose();
  }

  bool get _isCompact => MediaQuery.sizeOf(context).width < _sidebarBreakpoint;

  void _closeDrawerIfOpen() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  void _selectAllNotes() {
    controller.selectAllNotes();
    _afterFilterSelection();
  }

  void _selectTag(String tagId) {
    controller.selectTag(tagId);
    _afterFilterSelection();
  }

  void _selectTagByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final tag in controller.tags) {
      if (tag.name.toLowerCase() == normalized) {
        _selectTag(tag.id);
        return;
      }
    }
    showAppSnackBar(context, '没有找到这个标签。');
  }

  void _afterFilterSelection() {
    _closeDrawerIfOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _timelineScroll.hasClients) {
        _timelineScroll.jumpTo(0);
      }
    });
  }

  void _openNavigation() {
    if (_isCompact) {
      _scaffoldKey.currentState?.openDrawer();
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
        showAppSnackBar(context, error.message);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, '删除失败，请重试。');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = _isCompact;
    final showInlineSidebar = !compact && !_sidebarCollapsed;
    final selectedTag = controller.selectedTag;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.canvas,
      drawerScrimColor: AppColors.ink.withValues(alpha: 0.22),
      drawerEnableOpenDragGesture: false,
      drawer: compact
          ? Drawer(
              width: _sidebarWidth,
              backgroundColor: AppColors.sidebar,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(18),
                ),
              ),
              child: SafeArea(
                child: Sidebar(
                  controller: controller,
                  drawerMode: true,
                  onCollapse: _closeDrawerIfOpen,
                  onSelectAll: _selectAllNotes,
                  onSelectTag: _selectTag,
                ),
              ),
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact)
            ClipRect(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: _sidebarCollapsed ? 0.0 : 1.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                builder: (context, widthFactor, child) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: widthFactor,
                    child: child,
                  );
                },
                child: SizedBox(
                  width: _sidebarWidth,
                  height: double.infinity,
                  child: Sidebar(
                    controller: controller,
                    onCollapse: () => setState(() => _sidebarCollapsed = true),
                    onSelectAll: _selectAllNotes,
                    onSelectTag: _selectTag,
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  showMenuButton: !showInlineSidebar,
                  selectedTag: selectedTag,
                  noteCount: controller.visibleNotes.length,
                  storageError: controller.storageError,
                  onMenu: _openNavigation,
                  onClearFilter: controller.selectedTagId == null
                      ? null
                      : _selectAllNotes,
                ),
                Expanded(child: _buildContent(context, compact: compact)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool compact}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 560
            ? 14.0
            : constraints.maxWidth < 900
            ? 22.0
            : 32.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            2,
            horizontalPadding,
            0,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: NoteComposer(
                      controller: controller,
                      autoFocus: true,
                      onSubmit: _createNote,
                    ),
                  ),
                  const SizedBox(height: 2),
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
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.showMenuButton,
    required this.selectedTag,
    required this.noteCount,
    required this.storageError,
    required this.onMenu,
    required this.onClearFilter,
  });

  final bool showMenuButton;
  final NoteTag? selectedTag;
  final int noteCount;
  final String? storageError;
  final VoidCallback onMenu;
  final VoidCallback? onClearFilter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  showMenuButton ? 14 : 24,
                  0,
                  20,
                  0,
                ),
                child: Row(
                  children: [
                    if (showMenuButton) ...[
                      Tooltip(
                        message: '打开导航栏',
                        child: IconButton(
                          onPressed: onMenu,
                          icon: const Icon(Icons.menu_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Semantics(
                              header: true,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (selectedTag != null) ...[
                                    const Text(
                                      '#',
                                      style: TextStyle(
                                        fontSize: 17,
                                        height: 1.2,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                  ],
                                  Flexible(
                                    child: Text(
                                      selectedTag?.name ?? '全部笔记',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        height: 1.3,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(width: 9),
                            Text(
                              '$noteCount 条',
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.3,
                                color: AppColors.inkFaint,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (onClearFilter != null)
                      compact
                          ? Tooltip(
                              message: '查看全部笔记',
                              child: IconButton(
                                onPressed: onClearFilter,
                                icon: const Icon(
                                  Icons.filter_alt_off_outlined,
                                  size: 18,
                                ),
                              ),
                            )
                          : TextButton(
                              onPressed: onClearFilter,
                              child: const Text('查看全部'),
                            ),
                    const SizedBox(width: 4),
                    _SaveBadge(
                      storageError: storageError,
                      showLabel: constraints.maxWidth >= 540,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SaveBadge extends StatelessWidget {
  const _SaveBadge({required this.storageError, required this.showLabel});

  final String? storageError;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final failed = storageError != null;
    final color = failed ? AppColors.danger : AppColors.success;
    return Tooltip(
      message: failed ? storageError! : '所有更改都会即时保存到这台设备',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: showLabel ? 9 : 8,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: failed ? AppColors.dangerSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: failed
                ? AppColors.danger.withValues(alpha: 0.18)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            if (showLabel) ...[
              const SizedBox(width: 6),
              Text(
                failed ? '保存异常' : '已保存',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: failed ? AppColors.danger : AppColors.inkFaint,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
