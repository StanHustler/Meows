import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../state/notes_controller.dart';
import '../theme/app_theme.dart';
import 'widgets/chrome_icon_button.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.controller,
    required this.onCollapse,
    required this.onSelectAll,
    required this.onSelectTag,
    this.drawerMode = false,
  });

  final NotesController controller;
  final VoidCallback onCollapse;
  final VoidCallback onSelectAll;
  final ValueChanged<String> onSelectTag;
  final bool drawerMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final counts = controller.tagNoteCounts;

    return ColoredBox(
      key: ValueKey(drawerMode ? 'sidebar-drawer-surface' : 'sidebar-surface'),
      color: context.chromeColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            key: ValueKey(
              drawerMode ? 'sidebar-drawer-header' : 'sidebar-header',
            ),
            // The icon's right edge lines up with the count column below:
            // list inset 10 + item inset 10 - icon inset 8.
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: context.radiusSm,
                  ),
                  child: Icon(
                    LucideIcons.pawPrint,
                    size: 15,
                    color: colors.primaryForeground,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: const Text('meows').large().semiBold()),
                ChromeIconButton(
                  key: const ValueKey('sidebar-collapse-button'),
                  icon: drawerMode ? LucideIcons.x : LucideIcons.panelLeftClose,
                  tooltip: drawerMode ? '关闭导航栏' : '收起侧边栏',
                  onPressed: onCollapse,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
              children: [
                const _SectionLabel(label: '笔记'),
                const SizedBox(height: 4),
                _NavItem(
                  label: '全部笔记',
                  count: controller.notes.length,
                  icon: LucideIcons.notebookText,
                  selected: controller.selectedTagId == null,
                  onTap: onSelectAll,
                ),
                const SizedBox(height: 20),
                _SectionLabel(label: '标签', count: controller.tags.length),
                const SizedBox(height: 4),
                if (controller.tags.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                    child: Text('输入 # 可创建标签').small().muted(),
                  )
                else
                  ...controller.tags.map(
                    (tag) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _NavItem(
                        label: tag.name,
                        count: counts[tag.id] ?? 0,
                        icon: LucideIcons.hash,
                        selected: controller.selectedTagId == tag.id,
                        onTap: () => onSelectTag(tag.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Icon(
                  controller.storageError == null
                      ? LucideIcons.hardDrive
                      : LucideIcons.circleAlert,
                  size: 14,
                  color: controller.storageError == null
                      ? colors.mutedForeground
                      : colors.destructive,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    controller.storageError == null ? '保存在本机' : '保存异常',
                  ).small().muted(),
                ),
                Text('${controller.notes.length} 条').xSmall().muted(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.count});

  final String label;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      child: Row(
        children: [
          Text(label, style: context.subtitleStyle),
          const Spacer(),
          if (count != null) Text('$count').xSmall().muted(),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = widget.selected || _hovered;
    final foreground = active ? colors.foreground : colors.mutedForeground;
    final background = widget.selected
        ? colors.secondary
        : _hovered
        ? colors.accent
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: background,
              borderRadius: context.radiusSm,
            ),
            child: Row(
              children: [
                Icon(widget.icon, size: 16, color: foreground),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.small.copyWith(
                      color: foreground,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (widget.count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${widget.count}',
                    style: theme.typography.xSmall.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
