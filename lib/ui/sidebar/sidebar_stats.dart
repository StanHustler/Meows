import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../state/notes_controller.dart';

/// A compact three-column overview shown above the sidebar calendar.
class SidebarStats extends StatelessWidget {
  const SidebarStats({super.key, required this.controller});

  final NotesController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sidebar-stats'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatValue(value: controller.notes.length, label: '笔记'),
          _StatValue(value: controller.tags.length, label: '标签'),
          _StatValue(value: controller.daysSinceFirstNote, label: '天数'),
        ],
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  const _StatValue({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '$value',
          style: theme.typography.large.copyWith(
            color: colors.foreground,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            height: 1.1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: theme.typography.xSmall.copyWith(
            color: colors.mutedForeground,
          ),
        ),
      ],
    );
  }
}
