import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../models/note.dart';
import '../../models/note_tag.dart';
import '../../state/notes_controller.dart';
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
    required this.onClearSearch,
    required this.onClearPanelFilters,
    required this.onTagNameTap,
    required this.onTagTap,
  });

  final NotesController controller;
  final ScrollController scrollController;
  final ValueChanged<Note> onEdit;
  final ValueChanged<Note> onDelete;
  final VoidCallback onClearFilter;
  final VoidCallback onClearSearch;
  final VoidCallback onClearPanelFilters;
  final ValueChanged<String> onTagNameTap;
  final ValueChanged<String> onTagTap;

  @override
  Widget build(BuildContext context) {
    final notes = controller.visibleNotes;
    if (notes.isEmpty) {
      return _EmptyTimeline(
        selectedTag: controller.selectedTag,
        selectedDay: controller.selectedDay,
        searchQuery: controller.searchQuery,
        filteredByPanel: controller.hasFilterPanelFilters,
        onClearFilter: onClearFilter,
        onClearSearch: onClearSearch,
        onClearPanelFilters: onClearPanelFilters,
      );
    }

    final entries = _buildEntries(notes);
    return ListView.builder(
      controller: scrollController,
      primary: false,
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 36),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry is _DayEntry) {
          return _DayHeader(day: entry.day, first: index == 0);
        }
        final noteEntry = entry as _NoteEntry;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NoteItem(
            note: noteEntry.note,
            controller: controller,
            onEdit: () => onEdit(noteEntry.note),
            onDelete: () => onDelete(noteEntry.note),
            onTagNameTap: onTagNameTap,
            onTagTap: onTagTap,
          ),
        );
      },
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

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.first});

  final DateTime day;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, first ? 4 : 20, 2, 8),
      child: Row(
        children: [
          Text(formatDayHeading(day)).small().muted().medium(),
          const SizedBox(width: 12),
          const Expanded(child: Divider(height: 1)),
        ],
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline({
    required this.selectedTag,
    required this.selectedDay,
    required this.searchQuery,
    required this.filteredByPanel,
    required this.onClearFilter,
    required this.onClearSearch,
    required this.onClearPanelFilters,
  });

  final NoteTag? selectedTag;
  final DateTime? selectedDay;
  final String searchQuery;
  final bool filteredByPanel;
  final VoidCallback onClearFilter;
  final VoidCallback onClearSearch;
  final VoidCallback onClearPanelFilters;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selectedTag = this.selectedTag;
    final selectedDay = this.selectedDay;
    final searching = searchQuery.isNotEmpty;
    final String title;
    final String hint;
    if (searching) {
      title = '没有找到匹配的笔记';
      hint = '换个关键词试试，或清除搜索。';
    } else if (filteredByPanel) {
      title = '没有符合筛选条件的笔记';
      hint = '调整时间范围或包含内容后再试试。';
    } else if (selectedDay == null) {
      title = selectedTag == null ? '还没有笔记' : '这个标签下还没有笔记';
      hint = selectedTag == null ? '写下第一条想法，它会即时保存在本地。' : '换一个标签看看，或回到全部笔记。';
    } else if (selectedTag == null) {
      title = '这一天还没有笔记';
      hint = '换一天看看，或回到全部笔记。';
    } else {
      title = '这一天没有该标签的笔记';
      hint = '换一天或换一个标签看看，或回到全部笔记。';
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 48),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    searching
                        ? LucideIcons.searchX
                        : filteredByPanel
                        ? LucideIcons.listFilter
                        : selectedTag != null
                        ? LucideIcons.hash
                        : selectedDay != null
                        ? LucideIcons.calendarDays
                        : LucideIcons.notebookPen,
                    size: 28,
                    color: colors.mutedForeground,
                  ),
                  const SizedBox(height: 14),
                  Text(title).h4(),
                  const SizedBox(height: 4),
                  Text(hint, textAlign: TextAlign.center).small().muted(),
                  const SizedBox(height: 16),
                  if (searching)
                    OutlineButton(
                      onPressed: onClearSearch,
                      child: const Text('清除搜索'),
                    )
                  else if (filteredByPanel)
                    OutlineButton(
                      onPressed: onClearPanelFilters,
                      child: const Text('重置筛选'),
                    )
                  else if (selectedTag != null || selectedDay != null)
                    OutlineButton(
                      onPressed: onClearFilter,
                      child: const Text('查看全部笔记'),
                    )
                  else
                    Text('Ctrl + Enter 快速发送').xSmall().muted(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
