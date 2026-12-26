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
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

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
    _searchController.addListener(_handleSearchChanged);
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
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    _searchFocus.dispose();
    _timelineScroll.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    controller.setSearchQuery(_searchController.text);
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

  void _clearSearch() {
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
    }
    controller.clearSearch();
  }

  void _clearPanelFilters() {
    controller.clearFilterPanelFilters();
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
                    final searchFieldWidth = constraints.maxWidth < 520
                        ? 136.0
                        : constraints.maxWidth < 760
                        ? 176.0
                        : 236.0;
                    return Scaffold(
                      headers: [
                        AppBar(
                          key: const ValueKey('main-topbar'),
                          height: _topBarHeight,
                          padding: topBarPadding,
                          useSafeArea: false,
                          alignment: Alignment.centerLeft,
                          backgroundColor: context.colors.background,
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
                            if (controller.storageError != null)
                              _SaveStatus(
                                storageError: controller.storageError!,
                              ),
                            SizedBox(
                              width: searchFieldWidth,
                              child: TextField(
                                key: const ValueKey('main-search-field'),
                                controller: _searchController,
                                focusNode: _searchFocus,
                                hintText: '搜索笔记…',
                                features: [
                                  const InputLeadingFeature(
                                    Icon(LucideIcons.search, size: 15),
                                  ),
                                  const InputClearFeature(
                                    visibility:
                                        InputFeatureVisibility.textNotEmpty,
                                  ),
                                  InputTrailingFeature(
                                    Builder(
                                      builder: (anchorContext) {
                                        final active =
                                            controller.hasFilterPanelFilters;
                                        final colors = context.colors;
                                        return Tooltip(
                                          tooltip: (context) =>
                                              const TooltipContainer(
                                                child: Text('筛选'),
                                              ),
                                          child: IconButton.ghost(
                                            key: const ValueKey(
                                              'main-filter-button',
                                            ),
                                            icon: Icon(
                                              LucideIcons.listFilter,
                                              size: 15,
                                              color: active
                                                  ? colors.primary
                                                  : colors.mutedForeground,
                                            ),
                                            size: ButtonSize.small,
                                            density: ButtonDensity.iconDense,
                                            onPressed: () =>
                                                _showFilterMenu(anchorContext),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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

  void _showFilterMenu(BuildContext anchorContext) {
    showDropdown<void>(
      context: anchorContext,
      alignment: Alignment.topRight,
      anchorAlignment: Alignment.bottomRight,
      offset: const Offset(0, 6),
      widthConstraint: PopoverConstraint.anchorMinSize,
      builder: (_) => _FilterPanel(controller: controller),
    );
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
      padding: EdgeInsets.fromLTRB(horizontalPadding, 5, horizontalPadding, 0),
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
                  onClearSearch: _clearSearch,
                  onClearPanelFilters: _clearPanelFilters,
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

  final String storageError;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      tooltip: (context) => TooltipContainer(child: Text(storageError)),
      child: const DestructiveBadge(child: Text('保存异常')),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({required this.controller});

  final NotesController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MenuPopup(
          key: const ValueKey('main-filter-menu'),
          theme: const MenuPopupTheme(padding: EdgeInsets.all(14)),
          children: [
            SizedBox(
              width: 256,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _FilterSectionHeader(
                    key: ValueKey('filter-section-time'),
                    label: '时间范围',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final range in NoteTimeRange.values)
                        SelectedButton(
                          key: ValueKey('filter-time-${range.name}'),
                          value: controller.timeRange == range,
                          onChanged: (_) => controller.setTimeRange(range),
                          style: const ButtonStyle.outline(
                            size: ButtonSize.small,
                          ),
                          selectedStyle: const ButtonStyle.primary(
                            size: ButtonSize.small,
                          ),
                          child: Text(range.label),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _FilterSectionHeader(
                    key: ValueKey('filter-section-content'),
                    label: '包含内容',
                    trailing: '可多选',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in NoteContentFilter.values)
                        SelectedButton(
                          key: ValueKey('filter-content-${filter.name}'),
                          value: controller.contentFilters.contains(filter),
                          onChanged: (_) =>
                              controller.toggleContentFilter(filter),
                          style: const ButtonStyle.outline(
                            size: ButtonSize.small,
                          ),
                          selectedStyle: const ButtonStyle.primary(
                            size: ButtonSize.small,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(switch (filter) {
                                NoteContentFilter.images => LucideIcons.image,
                                NoteContentFilter.links => LucideIcons.link,
                              }, size: 14),
                              const SizedBox(width: 6),
                              Text(filter.label),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (controller.hasFilterPanelFilters) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('filter-reset'),
                        size: ButtonSize.small,
                        onPressed: controller.clearFilterPanelFilters,
                        child: const Text('重置筛选'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterSectionHeader extends StatelessWidget {
  const _FilterSectionHeader({super.key, required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Text(
          label,
          style: theme.typography.small.copyWith(
            color: colors.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Text(
            trailing!,
            style: theme.typography.xSmall.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}
