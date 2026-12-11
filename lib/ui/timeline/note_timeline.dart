import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/note.dart';
import '../../models/note_tag.dart';
import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format.dart';
import 'note_item.dart';

class NoteTimeline extends StatelessWidget {
  const NoteTimeline({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.onEdit,
    required this.onDelete,
    required this.onClearFilter,
    required this.onTagNameTap,
    required this.onTagTap,
  });

  final NotesController controller;
  final ScrollController scrollController;
  final ValueChanged<Note> onEdit;
  final ValueChanged<Note> onDelete;
  final VoidCallback onClearFilter;
  final ValueChanged<String> onTagNameTap;
  final ValueChanged<String> onTagTap;

  @override
  Widget build(BuildContext context) {
    final notes = controller.visibleNotes;
    if (notes.isEmpty) {
      return _EmptyTimeline(
        selectedTag: controller.selectedTag,
        onClearFilter: onClearFilter,
      );
    }

    final entries = _buildEntries(notes);
    return Scrollbar(
      controller: scrollController,
      child: ListView.builder(
        controller: scrollController,
        primary: false,
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 40),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: entry is _DayEntry
                    ? _buildDayHeader(entry, index == 0)
                    : _buildNote(entry as _NoteEntry, index, entries),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDayHeader(_DayEntry entry, bool first) {
    return Padding(
      padding: EdgeInsets.fromLTRB(10, first ? 10 : 24, 10, 4),
      child: Row(
        children: [
          Text(
            formatDayHeading(entry.day),
            style: const TextStyle(
              fontSize: 11,
              height: 1.4,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: AppColors.inkFaint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              color: AppColors.border.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNote(_NoteEntry entry, int index, List<_TimelineEntry> entries) {
    final nextEntry = index + 1 < entries.length ? entries[index + 1] : null;
    final showDivider = nextEntry is _NoteEntry;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NoteItem(
          note: entry.note,
          controller: controller,
          onEdit: () => onEdit(entry.note),
          onDelete: () => onDelete(entry.note),
          onTagNameTap: onTagNameTap,
          onTagTap: onTagTap,
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
      ],
    );
  }

  List<_TimelineEntry> _buildEntries(List<Note> notes) {
    final entries = <_TimelineEntry>[];
    DateTime? currentDay;
    for (final note in notes) {
      final local = note.createdAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (currentDay == null || currentDay != day) {
        currentDay = day;
        entries.add(_DayEntry(day));
      }
      entries.add(_NoteEntry(note));
    }
    return entries;
  }
}

abstract class _TimelineEntry {
  const _TimelineEntry();
}

class _DayEntry extends _TimelineEntry {
  const _DayEntry(this.day);

  final DateTime day;
}

class _NoteEntry extends _TimelineEntry {
  const _NoteEntry(this.note);

  final Note note;
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline({
    required this.selectedTag,
    required this.onClearFilter,
  });

  final NoteTag? selectedTag;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 40),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                      color: AppColors.accentWash,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      selectedTag == null
                          ? Icons.edit_note_rounded
                          : Icons.tag_rounded,
                      size: 23,
                      color: AppColors.accent.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    selectedTag == null ? '还没有笔记' : '这个标签下还没有笔记',
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    selectedTag == null
                        ? '写下第一条想法，它会即时保存在本地。'
                        : '换一个标签看看，或回到全部笔记。',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: AppColors.inkFaint,
                    ),
                  ),
                  if (selectedTag != null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: onClearFilter,
                      child: const Text('查看全部笔记'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
