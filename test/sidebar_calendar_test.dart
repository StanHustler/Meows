import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/ui/sidebar.dart';
import 'package:meows/ui/sidebar/month_calendar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  group('calendarGridDays', () {
    test('starts on Monday and covers the whole month', () {
      final days = calendarGridDays(DateTime(2026, 12));
      expect(days.first, DateTime(2026, 11, 30));
      expect(days.first.weekday, DateTime.monday);
      expect(days.length, 35);
      expect(days.contains(DateTime(2026, 12, 1)), isTrue);
      expect(days.contains(DateTime(2026, 12, 31)), isTrue);
      expect(days.last, DateTime(2027, 1, 3));
    });

    test('adds a sixth row only when the month needs it', () {
      expect(calendarGridDays(DateTime(2026, 2)).length, 35);
      expect(calendarGridDays(DateTime(2026, 8)).length, 42);
      expect(calendarGridDays(DateTime(2026, 8)).first, DateTime(2026, 7, 27));
    });
  });

  group('day filter', () {
    late Directory tempDir;
    late NotesController controller;
    late DateTime now;
    late NoteTag workTag;

    Note note(String id, DateTime createdAt, {List<String> tagIds = const []}) {
      return Note(
        id: id,
        content: id,
        tagIds: tagIds,
        attachments: const [],
        createdAt: createdAt,
        updatedAt: createdAt,
      );
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('meows-calendar-test-');
      now = DateTime.now();
      workTag = NoteTag(id: 'tag-work', name: '工作', createdAt: now);
      final snapshot = StoreSnapshot(
        notes: [
          note(
            'day-5-work',
            DateTime(now.year, now.month, 5, 9),
            tagIds: [workTag.id],
          ),
          note('day-5', DateTime(now.year, now.month, 5, 15)),
          note('day-12', DateTime(now.year, now.month, 12, 10)),
          note('previous-month', DateTime(now.year, now.month, 0, 10)),
        ],
        tags: [workTag],
      );
      controller = NotesController(store: _SnapshotStore(tempDir, snapshot));
      await controller.initialize();
    });

    tearDown(() async {
      controller.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<void> pumpUi(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    test(
      'filters by day, toggles, and keeps the date only in visible scope',
      () {
        final day5 = DateTime(now.year, now.month, 5);
        expect(controller.visibleNotes, hasLength(4));

        controller.selectDay(day5);
        expect(controller.selectedDay, day5);
        expect(controller.visibleNotes.map((item) => item.id).toSet(), {
          'day-5-work',
          'day-5',
        });
        expect(controller.noteCountsByDay[day5], 2);

        controller.selectTag(workTag.id);
        expect(controller.visibleNotes.map((item) => item.id).toSet(), {
          'day-5-work',
        });
        expect(controller.noteCountsByDay[day5], 1);
        expect(
          controller.noteCountsByDay[DateTime(now.year, now.month, 12)],
          isNull,
        );
        expect(controller.noteCountsByDay.containsKey(day5), isTrue);

        controller.selectAllNotes();
        expect(controller.selectedDay, isNull);
        expect(controller.selectedTagId, isNull);
        expect(controller.hasActiveFilter, isFalse);
        expect(controller.visibleNotes, hasLength(4));
      },
    );

    test('a new note clears a day filter that would hide it', () async {
      controller.selectDay(DateTime(now.year, now.month, 1));
      await controller.addNote(content: '今天的新笔记', images: const []);
      expect(controller.selectedDay, isNull);
      expect(controller.visibleNotes, hasLength(5));
    });

    testWidgets('sidebar calendar highlights note days and filters on tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      final sidebar = find.byType(Sidebar);
      final calendar = find.byKey(const ValueKey('sidebar-calendar'));
      expect(sidebar, findsOneWidget);
      expect(calendar, findsOneWidget);
      expect(find.text('${now.year}年${now.month}月'), findsOneWidget);

      // The calendar sits above the notes section label.
      final notesSectionLabel = find
          .descendant(of: sidebar, matching: find.text('笔记'))
          .last;
      expect(
        tester.getTopLeft(calendar).dy,
        lessThan(tester.getTopLeft(notesSectionLabel).dy),
      );

      for (final label in ['一', '二', '三', '四', '五', '六', '日']) {
        expect(
          find.descendant(of: calendar, matching: find.text(label)),
          findsOneWidget,
        );
      }

      final colors = Theme.of(tester.element(sidebar)).colorScheme;
      final day5 = DateTime(now.year, now.month, 5);
      final day6 = DateTime(now.year, now.month, 6);
      final day12 = DateTime(now.year, now.month, 12);

      Color? cellColor(DateTime day) {
        final container = tester.widget<AnimatedContainer>(
          find.descendant(
            of: _dayFinder(day),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final decoration = container.decoration;
        return decoration is BoxDecoration ? decoration.color : null;
      }

      Text dayText(DateTime day) => tester.widget<Text>(
        find.descendant(of: _dayFinder(day), matching: find.byType(Text)).first,
      );

      expect(cellColor(day5), colors.primary.withValues(alpha: 0.10));
      expect(cellColor(day12), colors.primary.withValues(alpha: 0.10));
      expect(cellColor(day6), isNull);
      expect(dayText(day5).style!.color, colors.foreground);
      expect(dayText(day6).style!.color, colors.foreground);

      // Days borrowed from an adjacent month are grey, inert and never
      // highlighted, even when that date contains a note.
      final days = calendarGridDays(DateTime(now.year, now.month));
      final outside = days.where((day) => day.month != now.month).toList();
      if (outside.isNotEmpty) {
        final outsideDay = outside.first;
        expect(
          dayText(outsideDay).style!.color,
          colors.mutedForeground.withValues(alpha: 0.5),
        );
        expect(cellColor(outsideDay), isNull);
        await tester.tap(_dayFinder(outsideDay));
        await tester.pump();
        expect(controller.selectedDay, isNull);
      }

      await tester.tap(_dayFinder(day5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedDay, day5);
      expect(controller.visibleNotes, hasLength(2));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('main-topbar')),
          matching: find.text('${now.month}月5日'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('main-topbar')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      // While a day is selected the other note days stay highlighted.
      expect(cellColor(day12), colors.primary.withValues(alpha: 0.10));

      await tester.tap(_dayFinder(day5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedDay, isNull);
      expect(controller.visibleNotes, hasLength(4));
      expect(find.text('全部笔记'), findsWidgets);
    });

    testWidgets('tag filter scopes highlights and empty-filter clear resets', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.tap(
        find.descendant(of: find.byType(Sidebar), matching: find.text('工作')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedTagId, workTag.id);

      final day12 = DateTime(now.year, now.month, 12);
      await tester.tap(_dayFinder(day12));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.visibleNotes, isEmpty);
      expect(find.text('这一天没有该标签的笔记'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlineButton, '清除筛选'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.hasActiveFilter, isFalse);
      expect(controller.visibleNotes, hasLength(4));
    });

    testWidgets('calendar month navigation and today button work', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.tap(find.byKey(const ValueKey('calendar-next-month')));
      await tester.pump();
      final nextMonth = DateTime(now.year, now.month + 1);
      expect(
        find.text('${nextMonth.year}年${nextMonth.month}月'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('calendar-next-month')));
      await tester.pump();
      final secondNext = DateTime(now.year, now.month + 2);
      expect(
        find.text('${secondNext.year}年${secondNext.month}月'),
        findsOneWidget,
      );

      final today = DateTime(now.year, now.month, now.day);
      await tester.tap(find.byKey(const ValueKey('calendar-today-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('${now.year}年${now.month}月'), findsOneWidget);
      expect(controller.selectedDay, today);
      expect(find.text('这一天还没有笔记'), findsOneWidget);

      // 今天 already selected: pressing it again keeps the selection instead
      // of clearing it like a second click on a day cell would.
      await tester.tap(find.byKey(const ValueKey('calendar-today-button')));
      await tester.pump();
      expect(controller.selectedDay, today);

      // Browsing away and pressing 今天 returns to the current month with
      // today still selected.
      await tester.tap(find.byKey(const ValueKey('calendar-next-month')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('calendar-today-button')));
      await tester.pump();
      expect(find.text('${now.year}年${now.month}月'), findsOneWidget);
      expect(controller.selectedDay, today);
    });
  });
}

Finder _dayFinder(DateTime day) {
  String two(int value) => value.toString().padLeft(2, '0');
  return find.byKey(
    ValueKey('calendar-day-${day.year}-${two(day.month)}-${two(day.day)}'),
  );
}

class _SnapshotStore extends LocalStore {
  _SnapshotStore(Directory root, this.snapshot) : super(root: root);

  final StoreSnapshot snapshot;

  @override
  Future<StoreSnapshot> load() async => snapshot;

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
