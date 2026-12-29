import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';

const List<String> _monthWeekdayNames = [
  '星期一',
  '星期二',
  '星期三',
  '星期四',
  '星期五',
  '星期六',
  '星期日',
];

/// First day of the month that [date] belongs to.
DateTime monthStartOf(DateTime date) => DateTime(date.year, date.month);

/// The day grid shown for [month], Monday first.
///
/// The grid always contains whole weeks and covers every day of the month. It
/// has five rows for most months and six when the month needs an extra week.
List<DateTime> calendarGridDays(DateTime month) {
  final first = monthStartOf(month);
  final start = DateTime(
    first.year,
    first.month,
    first.day - (first.weekday - 1),
  );
  final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
  final cellCount = ((first.weekday - 1 + daysInMonth + 6) ~/ 7) * 7;
  return [
    for (var i = 0; i < cellCount; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

/// A compact month view for the sidebar.
///
/// Days outside the visible month are muted and inert. Days that contain notes
/// (within the active tag filter) are highlighted; the selected day is filled.
class SidebarMonthCalendar extends StatefulWidget {
  const SidebarMonthCalendar({
    super.key,
    required this.controller,
    required this.onSelectDay,
  });

  final NotesController controller;
  final ValueChanged<DateTime> onSelectDay;

  @override
  State<SidebarMonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<SidebarMonthCalendar> {
  static const List<String> _weekdayLabels = [
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];

  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final selected = widget.controller.selectedDay;
    _visibleMonth = monthStartOf(selected ?? DateTime.now());
  }

  void _moveMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _selectToday() {
    final now = DateTime.now();
    final current = monthStartOf(now);
    if (current != _visibleMonth) {
      setState(() => _visibleMonth = current);
    }
    final today = DateTime(now.year, now.month, now.day);
    if (widget.controller.selectedDay != today) {
      widget.onSelectDay(today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selectedDay = widget.controller.selectedDay;
    final counts = widget.controller.noteCountsByDay;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = calendarGridDays(_visibleMonth);

    return Column(
      key: const ValueKey('sidebar-calendar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  '${_visibleMonth.year}年${_visibleMonth.month}月',
                  style: theme.typography.small.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            _CalendarTextButton(
              key: const ValueKey('calendar-today-button'),
              label: '今天',
              onTap: _selectToday,
            ),
            _CalendarIconButton(
              key: const ValueKey('calendar-prev-month'),
              icon: LucideIcons.chevronLeft,
              tooltip: '上个月',
              onTap: () => _moveMonth(-1),
            ),
            _CalendarIconButton(
              key: const ValueKey('calendar-next-month'),
              icon: LucideIcons.chevronRight,
              tooltip: '下个月',
              onTap: () => _moveMonth(1),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < _weekdayLabels.length; i++)
              Expanded(
                child: Center(
                  child: Text(
                    _weekdayLabels[i],
                    key: ValueKey('calendar-weekday-${i + 1}'),
                    style: theme.typography.xSmall.copyWith(
                      color: colors.mutedForeground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        for (var row = 0; row < days.length; row += 7)
          Row(
            children: [
              for (var column = row; column < row + 7; column++)
                Expanded(
                  child: _CalendarDayCell(
                    key: ValueKey(_dayKey(days[column])),
                    day: days[column],
                    inMonth:
                        days[column].year == _visibleMonth.year &&
                        days[column].month == _visibleMonth.month,
                    selected: selectedDay == days[column],
                    today: today == days[column],
                    noteCount: counts[days[column]] ?? 0,
                    onTap: () => widget.onSelectDay(days[column]),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  String _dayKey(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return 'calendar-day-${day.year}-$month-$date';
  }
}

class _CalendarTextButton extends StatefulWidget {
  const _CalendarTextButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_CalendarTextButton> createState() => _CalendarTextButtonState();
}

class _CalendarTextButtonState extends State<_CalendarTextButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      label: '选择今天',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: _hovered ? colors.accent : Colors.transparent,
              borderRadius: context.radiusSm,
            ),
            child: Text(
              widget.label,
              style: theme.typography.xSmall.copyWith(
                color: _hovered ? colors.foreground : colors.mutedForeground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarIconButton extends StatefulWidget {
  const _CalendarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CalendarIconButton> createState() => _CalendarIconButtonState();
}

class _CalendarIconButtonState extends State<_CalendarIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        tooltip: (context) => TooltipContainer(child: Text(widget.tooltip)),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _hovered ? colors.accent : Colors.transparent,
                borderRadius: context.radiusSm,
              ),
              child: Icon(
                widget.icon,
                size: 15,
                color: _hovered ? colors.foreground : colors.mutedForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatefulWidget {
  const _CalendarDayCell({
    super.key,
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.today,
    required this.noteCount,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool selected;
  final bool today;
  final int noteCount;
  final VoidCallback onTap;

  @override
  State<_CalendarDayCell> createState() => _CalendarDayCellState();
}

class _CalendarDayCellState extends State<_CalendarDayCell> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final inMonth = widget.inMonth;
    final selected = inMonth && widget.selected;
    final hasNotes = inMonth && widget.noteCount > 0;

    Color? background;
    if (selected) {
      background = colors.primary;
    } else if (inMonth && _hovered) {
      background = hasNotes
          ? colors.primary.withValues(alpha: 0.16)
          : colors.accent;
    } else if (hasNotes) {
      background = colors.primary.withValues(alpha: 0.10);
    }

    final Color foreground;
    if (!inMonth) {
      foreground = colors.mutedForeground.withValues(alpha: 0.5);
    } else if (selected) {
      foreground = colors.primaryForeground;
    } else {
      foreground = colors.foreground;
    }

    final showTodayRing = inMonth && widget.today && !selected;
    final description = StringBuffer(
      '${widget.day.month}月${widget.day.day}日 '
      '${_monthWeekdayNames[widget.day.weekday - 1]}',
    );
    if (inMonth && widget.today) {
      description.write('，今天');
    }
    if (hasNotes) {
      description.write('，${widget.noteCount} 条笔记');
    }

    final cell = Semantics(
      button: inMonth,
      enabled: inMonth,
      selected: selected,
      label: description.toString(),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: inMonth ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: inMonth ? (_) => setState(() => _hovered = true) : null,
        onExit: inMonth ? (_) => setState(() => _hovered = false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: inMonth ? widget.onTap : null,
          child: SizedBox(
            height: 28,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: context.radiusSm,
                  border: showTodayRing
                      ? Border.all(
                          color: colors.primary.withValues(alpha: 0.35),
                        )
                      : null,
                ),
                child: Text(
                  '${widget.day.day}',
                  style: theme.typography.xSmall.copyWith(
                    color: foreground,
                    fontWeight: hasNotes || selected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!inMonth) {
      return cell;
    }
    return Tooltip(
      tooltip: (context) =>
          TooltipContainer(child: Text(description.toString())),
      child: cell,
    );
  }
}
