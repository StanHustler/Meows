import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';

/// Number of week columns in the contribution graph.
const int heatmapWeekCount = 16;

const List<String> _monthNames = [
  '一月',
  '二月',
  '三月',
  '四月',
  '五月',
  '六月',
  '七月',
  '八月',
  '九月',
  '十月',
  '十一月',
  '十二月',
];

DateTime _dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

/// Five-step heat scale used by the activity heatmap.
///
/// 0 means no notes, 1–3 mean that many notes, and 4 means four or more notes.
int heatmapLevelForCount(int count) {
  if (count <= 0) {
    return 0;
  }
  return count >= 4 ? 4 : count;
}

/// The Monday that starts the first week of the contribution graph.
DateTime heatmapRangeStart(DateTime today, {int weeks = heatmapWeekCount}) {
  final day = _dayOf(today);
  final monday = DateTime(day.year, day.month, day.day - (day.weekday - 1));
  return DateTime(monday.year, monday.month, monday.day - (weeks - 1) * 7);
}

/// Week columns (Monday to Sunday) ending with the week that contains [today].
List<List<DateTime>> heatmapWeeks(
  DateTime today, {
  int weeks = heatmapWeekCount,
}) {
  final start = heatmapRangeStart(today, weeks: weeks);
  return [
    for (var week = 0; week < weeks; week++)
      [
        for (var weekday = 0; weekday < 7; weekday++)
          DateTime(start.year, start.month, start.day + week * 7 + weekday),
      ],
  ];
}

/// A month label anchored to the week column where that month starts.
@immutable
class HeatmapMonthLabel {
  const HeatmapMonthLabel({required this.column, required this.label});

  final int column;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is HeatmapMonthLabel &&
      other.column == column &&
      other.label == label;

  @override
  int get hashCode => Object.hash(column, label);
}

/// Month labels for [weeks], one at the column containing the first day of
/// each month that starts inside the graph.
List<HeatmapMonthLabel> heatmapMonthLabels(List<List<DateTime>> weeks) {
  final labels = <HeatmapMonthLabel>[];
  for (var column = 0; column < weeks.length; column++) {
    for (final day in weeks[column]) {
      if (day.day == 1) {
        labels.add(
          HeatmapMonthLabel(column: column, label: _monthNames[day.month - 1]),
        );
        break;
      }
    }
  }
  return labels;
}

/// A GitHub-contribution-style activity graph for the notes sidebar.
///
/// It is a standalone seven-row grid of evenly spaced squares laid out by
/// week, with month names aligned underneath the columns. Empty days use the
/// blank level of the theme's heat palette.
class SidebarHeatmap extends StatelessWidget {
  const SidebarHeatmap({
    super.key,
    required this.controller,
    required this.onSelectDay,
  });

  final NotesController controller;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final today = _dayOf(DateTime.now());
    final weeks = heatmapWeeks(today);
    final labels = heatmapMonthLabels(weeks);
    final counts = controller.noteCountsByDay;
    final selectedDay = controller.selectedDay;

    return Semantics(
      container: true,
      label: '最近 $heatmapWeekCount 周的笔记热力图',
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 3.0;
          final available = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : heatmapWeekCount * 14.0 - gap;
          final square = math.max(
            1.0,
            (available - gap * (weeks.length - 1)) / weeks.length,
          );
          final step = square + gap;
          final gridWidth = weeks.length * step - gap;

          return SizedBox(
            width: gridWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var weekday = 0; weekday < 7; weekday++) ...[
                      if (weekday > 0) const SizedBox(height: gap),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            var column = 0;
                            column < weeks.length;
                            column++
                          ) ...[
                            if (column > 0) const SizedBox(width: gap),
                            _HeatmapSquare(
                              key: ValueKey(_dayKey(weeks[column][weekday])),
                              day: weeks[column][weekday],
                              size: square,
                              noteCount: counts[weeks[column][weekday]] ?? 0,
                              selected: selectedDay == weeks[column][weekday],
                              future: weeks[column][weekday].isAfter(today),
                              today: weeks[column][weekday] == today,
                              onTap: () => onSelectDay(weeks[column][weekday]),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                _HeatmapMonthLabels(
                  labels: labels,
                  gridWidth: gridWidth,
                  step: step,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _dayKey(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return 'heatmap-day-${day.year}-$month-$date';
  }
}

class _HeatmapSquare extends StatefulWidget {
  const _HeatmapSquare({
    super.key,
    required this.day,
    required this.size,
    required this.noteCount,
    required this.selected,
    required this.future,
    required this.today,
    required this.onTap,
  });

  final DateTime day;
  final double size;
  final int noteCount;
  final bool selected;
  final bool future;
  final bool today;
  final VoidCallback onTap;

  @override
  State<_HeatmapSquare> createState() => _HeatmapSquareState();
}

class _HeatmapSquareState extends State<_HeatmapSquare> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final level = heatmapLevelForCount(widget.noteCount);
    final fill = context.heatmapColors[level];
    final radius = BorderRadius.circular(2);

    final description = StringBuffer('${widget.day.month}月${widget.day.day}日');
    if (widget.today) {
      description.write('，今天');
    }
    if (widget.noteCount > 0) {
      description.write('，${widget.noteCount} 条笔记');
    }

    final showHover = _hovered && !widget.future;
    final focused = widget.selected || widget.today;
    final foregroundDecoration = focused
        ? BoxDecoration(
            border: Border.all(color: colors.foreground, width: 1.5),
            borderRadius: radius,
          )
        : showHover
        ? BoxDecoration(
            border: Border.all(color: colors.primary.withValues(alpha: 0.55)),
            borderRadius: radius,
          )
        : null;

    return Tooltip(
      tooltip: (context) =>
          TooltipContainer(child: Text(description.toString())),
      child: Semantics(
        button: !widget.future,
        enabled: !widget.future,
        selected: widget.selected,
        label: description.toString(),
        excludeSemantics: true,
        child: MouseRegion(
          cursor: widget.future
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          onEnter: widget.future
              ? null
              : (_) => setState(() => _hovered = true),
          onExit: widget.future
              ? null
              : (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.future ? null : widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: fill, borderRadius: radius),
              foregroundDecoration: foregroundDecoration,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeatmapMonthLabels extends StatelessWidget {
  const _HeatmapMonthLabels({
    required this.labels,
    required this.gridWidth,
    required this.step,
  });

  final List<HeatmapMonthLabel> labels;
  final double gridWidth;
  final double step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.typography.xSmall.copyWith(
      color: theme.colorScheme.mutedForeground,
      height: 1.2,
    );
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    final children = <Widget>[];
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label.label, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      final left = math.min(
        label.column * step,
        math.max(0.0, gridWidth - painter.width),
      );
      children.add(
        Positioned(
          left: left,
          top: 0,
          child: Text(label.label, maxLines: 1, softWrap: false, style: style),
        ),
      );
    }

    return SizedBox(
      width: gridWidth,
      height: 16,
      child: Stack(clipBehavior: Clip.hardEdge, children: children),
    );
  }
}
