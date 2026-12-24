import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../theme/app_theme.dart';

Future<void> showSettingsDialog(BuildContext context) async {
  final appearance = AppAppearanceScope.maybeOf(context);
  await showOverlay<void>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) =>
        AppThemeScope(child: SettingsDialog(appearance: appearance)),
  ).future;
}

enum _SettingsSection { appearance, shortcuts }

/// The settings surface: a navigation column on the left and the selected
/// section on the right.
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, this.appearance});

  final AppThemeController? appearance;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  _SettingsSection _section = _SettingsSection.appearance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(680.0, math.max(320.0, screen.width - 64));
    final dialogHeight = math.min(470.0, math.max(320.0, screen.height - 120));
    final navWidth = dialogWidth < 520 ? 128.0 : 176.0;

    return AlertDialog(
      key: const ValueKey('settings-dialog'),
      padding: EdgeInsets.zero,
      content: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(theme.radiusXxl),
          child: DefaultTextStyle.merge(
            style: theme.typography.small.copyWith(color: colors.foreground),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: navWidth,
                  child: _SettingsNav(
                    section: _section,
                    onSelected: (section) {
                      setState(() => _section = section);
                    },
                  ),
                ),
                Expanded(
                  child: ColoredBox(
                    key: const ValueKey('settings-main'),
                    color: colors.background,
                    child: _SettingsPane(
                      section: _section,
                      appearance: widget.appearance,
                      onClose: () => closeOverlay(context),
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

class _SettingsNav extends StatelessWidget {
  const _SettingsNav({required this.section, required this.onSelected});

  final _SettingsSection section;
  final ValueChanged<_SettingsSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('settings-sidebar'),
      decoration: BoxDecoration(color: context.chromeColor),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              child: Text('设置', style: context.subtitleStyle),
            ),
            _SettingsNavItem(
              key: const ValueKey('settings-nav-appearance'),
              icon: LucideIcons.palette,
              label: '外观',
              selected: section == _SettingsSection.appearance,
              onTap: () => onSelected(_SettingsSection.appearance),
            ),
            const SizedBox(height: 4),
            _SettingsNavItem(
              key: const ValueKey('settings-nav-shortcuts'),
              icon: LucideIcons.keyboard,
              label: '快捷键',
              selected: section == _SettingsSection.shortcuts,
              onTap: () => onSelected(_SettingsSection.shortcuts),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
              child: Text('meows 1.0.0', style: context.subtitleStyle),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsNavItem extends StatefulWidget {
  const _SettingsNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SettingsNavItem> createState() => _SettingsNavItemState();
}

class _SettingsNavItemState extends State<_SettingsNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = widget.selected;
    final active = selected || _hovered;
    final foreground = active ? colors.foreground : colors.mutedForeground;
    final background = selected
        ? colors.secondary
        : _hovered
        ? colors.accent
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: selected,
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
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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

class _SettingsPane extends StatelessWidget {
  const _SettingsPane({
    required this.section,
    required this.onClose,
    this.appearance,
  });

  final _SettingsSection section;
  final VoidCallback onClose;
  final AppThemeController? appearance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isAppearance = section == _SettingsSection.appearance;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 14, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isAppearance ? '外观' : '快捷键',
                  style: theme.typography.large.copyWith(
                    color: colors.foreground,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                tooltip: (context) => const TooltipContainer(child: Text('关闭')),
                child: IconButton.ghost(
                  key: const ValueKey('settings-close-button'),
                  icon: const Icon(LucideIcons.x, size: 16),
                  onPressed: onClose,
                  size: ButtonSize.small,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey(
              isAppearance
                  ? 'settings-pane-appearance'
                  : 'settings-pane-shortcuts',
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: isAppearance
                  ? _AppearancePane(appearance: appearance)
                  : const _ShortcutsPane(),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppearancePane extends StatelessWidget {
  const _AppearancePane({this.appearance});

  final AppThemeController? appearance;

  @override
  Widget build(BuildContext context) {
    final controller = appearance;
    if (controller == null) {
      return _buildContent(context, ThemeMode.light, null);
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) =>
          _buildContent(context, controller.mode, controller),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ThemeMode selectedMode,
    AppThemeController? controller,
  ) {
    final calendarMode =
        controller?.calendarMode ?? CalendarDisplayMode.calendar;
    final showDataPanel = controller?.showDataPanel ?? true;

    Widget option({
      required Key key,
      required IconData icon,
      required String label,
      required bool selected,
      required VoidCallback? onTap,
    }) {
      return _ThemePreview(
        key: key,
        icon: icon,
        label: label,
        selected: selected,
        onTap: onTap,
      );
    }

    Widget optionRow(List<Widget> options) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - 20) / 3;
          if (cardWidth < 96) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  options[i],
                ],
              ],
            );
          }
          return Row(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: options[i]),
              ],
            ],
          );
        },
      );
    }

    final themeOptions = [
      option(
        key: const ValueKey('settings-theme-light'),
        icon: LucideIcons.sun,
        label: '浅色',
        selected: selectedMode == ThemeMode.light,
        onTap: controller == null
            ? null
            : () => controller.setMode(ThemeMode.light),
      ),
      option(
        key: const ValueKey('settings-theme-dark'),
        icon: LucideIcons.moon,
        label: '深色',
        selected: selectedMode == ThemeMode.dark,
        onTap: controller == null
            ? null
            : () => controller.setMode(ThemeMode.dark),
      ),
      option(
        key: const ValueKey('settings-theme-system'),
        icon: LucideIcons.monitor,
        label: '跟随系统',
        selected: selectedMode == ThemeMode.system,
        onTap: controller == null
            ? null
            : () => controller.setMode(ThemeMode.system),
      ),
    ];

    final calendarOptions = [
      _SettingTextChoice(
        key: const ValueKey('settings-calendar-off'),
        label: '关',
        selected: calendarMode == CalendarDisplayMode.off,
        onTap: controller == null
            ? null
            : () => controller.setCalendarMode(CalendarDisplayMode.off),
      ),
      _SettingTextChoice(
        key: const ValueKey('settings-calendar-calendar'),
        label: '日历',
        selected: calendarMode == CalendarDisplayMode.calendar,
        onTap: controller == null
            ? null
            : () => controller.setCalendarMode(CalendarDisplayMode.calendar),
      ),
      _SettingTextChoice(
        key: const ValueKey('settings-calendar-heatmap'),
        label: '热力图',
        selected: calendarMode == CalendarDisplayMode.heatmap,
        onTap: controller == null
            ? null
            : () => controller.setCalendarMode(CalendarDisplayMode.heatmap),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('主题', style: context.subtitleStyle),
        const SizedBox(height: 12),
        optionRow(themeOptions),
        const SizedBox(height: 20),
        Text('日历显示', style: context.subtitleStyle),
        const SizedBox(height: 12),
        Wrap(
          spacing: 20,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: calendarOptions,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: Text('数据面板', style: context.subtitleStyle)),
            Switch(
              key: const ValueKey('settings-data-panel-switch'),
              value: showDataPanel,
              onChanged: controller == null
                  ? null
                  : (value) => controller.setShowDataPanel(value),
            ),
          ],
        ),
      ],
    );
  }
}

class _ThemePreview extends StatefulWidget {
  const _ThemePreview({
    super.key,
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_ThemePreview> createState() => _ThemePreviewState();
}

class _ThemePreviewState extends State<_ThemePreview> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = widget.selected;
    final enabled = widget.onTap != null;

    return Semantics(
      button: enabled,
      selected: selected,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? colors.secondary
                  : _hovered && enabled
                  ? colors.accent
                  : colors.card,
              borderRadius: context.radiusMd,
              border: Border.all(
                color: selected
                    ? colors.primary.withValues(alpha: 0.36)
                    : _hovered && enabled
                    ? colors.mutedForeground.withValues(alpha: 0.5)
                    : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  widget.icon,
                  size: 18,
                  color: selected ? colors.foreground : colors.mutedForeground,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.label,
                        style: theme.typography.xSmall.copyWith(
                          color: selected
                              ? colors.foreground
                              : colors.mutedForeground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.check,
                        size: 13,
                        color: colors.foreground,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain text option for compact appearance choices such as the calendar
/// display mode. It has no card or background; selection is shown by weight
/// and a small underline.
class _SettingTextChoice extends StatefulWidget {
  const _SettingTextChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_SettingTextChoice> createState() => _SettingTextChoiceState();
}

class _SettingTextChoiceState extends State<_SettingTextChoice> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = widget.selected;
    final enabled = widget.onTap != null;
    final highlighted = selected || (_hovered && enabled);

    return Semantics(
      button: enabled,
      selected: selected,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              padding: const EdgeInsets.only(bottom: 3),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? colors.foreground : Colors.transparent,
                    width: 1.5,
                  ),
                ),
              ),
              child: Text(
                widget.label,
                style: theme.typography.small.copyWith(
                  color: highlighted
                      ? colors.foreground
                      : colors.mutedForeground,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutsPane extends StatelessWidget {
  const _ShortcutsPane();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ShortcutGroup(
          title: '界面控制',
          rows: [
            _ShortcutRow(label: '切换侧边栏', keys: ['Alt', 'E']),
            _ShortcutRow(label: '打开设置', keys: ['Alt', ',']),
          ],
        ),
        const SizedBox(height: 20),
        const _ShortcutGroup(
          title: '笔记输入',
          rows: [
            _ShortcutRow(label: '发送笔记', keys: ['Ctrl', 'Enter']),
            _ShortcutRow(label: '加粗', keys: ['Ctrl', 'B']),
            _ShortcutRow(label: '斜体', keys: ['Ctrl', 'I']),
            _ShortcutRow(label: '链接', keys: ['Ctrl', 'K']),
            _ShortcutRow(label: '行内代码', keys: ['Ctrl', '`']),
            _ShortcutRow(label: '删除线', keys: ['Ctrl', 'Shift', 'X']),
          ],
        ),
        const SizedBox(height: 20),
        const _ShortcutGroup(
          title: '标签补全',
          rows: [
            _ShortcutRow(label: '选择标签建议', keys: ['↑', '↓']),
            _ShortcutRow(label: '确认标签建议', keys: ['Enter', 'Tab']),
            _ShortcutRow(label: '关闭标签建议', keys: ['Esc']),
          ],
        ),
      ],
    );
  }
}

class _ShortcutGroup extends StatelessWidget {
  const _ShortcutGroup({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: context.subtitleStyle),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: context.radiusMd,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, color: colors.border),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.label, required this.keys});

  final String label;
  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.typography.small.copyWith(color: colors.foreground),
            ),
          ),
          const SizedBox(width: 12),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < keys.length; i++) ...[
                if (i > 0)
                  Text(
                    '+',
                    style: theme.typography.xSmall.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                _Keycap(label: keys[i]),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Keycap extends StatelessWidget {
  const _Keycap({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: context.radiusSm,
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: theme.typography.xSmall.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.w500,
          height: 1.25,
        ),
      ),
    );
  }
}
