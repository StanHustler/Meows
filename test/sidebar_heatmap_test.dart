import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/theme/app_theme.dart';
import 'package:meows/ui/sidebar.dart';
import 'package:meows/ui/sidebar/month_calendar.dart';
import 'package:meows/ui/sidebar/sidebar_heatmap.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  group('heatmapLevelForCount', () {
    test('uses five steps, blank at zero and capped at four', () {
      expect(heatmapLevelForCount(0), 0);
      expect(heatmapLevelForCount(1), 1);
      expect(heatmapLevelForCount(2), 2);
      expect(heatmapLevelForCount(3), 3);
      expect(heatmapLevelForCount(4), 4);
      expect(heatmapLevelForCount(12), 4);
    });
  });

  group('contribution grid', () {
    test('lays out Monday-to-Sunday week columns ending this week', () {
      final today = DateTime(2026, 12, 23);
      final weeks = heatmapWeeks(today);

      expect(weeks, hasLength(heatmapWeekCount));
      expect(weeks.every((week) => week.length == 7), isTrue);
      expect(weeks.first.first.weekday, DateTime.monday);
      expect(weeks.last.last.weekday, DateTime.sunday);
      expect(weeks.last.contains(today), isTrue);
      expect(weeks.last.last, DateTime(2026, 12, 27));
    });

    test('places month labels underneath the columns where months begin', () {
      final weeks = heatmapWeeks(DateTime(2026, 12, 23));
      final labels = heatmapMonthLabels(weeks);

      expect(labels.map((label) => label.label), ['十月', '十一月', '十二月']);
      for (final label in labels) {
        final firstDay = weeks[label.column].firstWhere((day) => day.day == 1);
        expect(firstDay.month, isNot(0));
      }
    });
  });

  group('sidebar heatmap', () {
    late Directory tempDir;
    late NotesController controller;
    late AppThemeController themeController;
    late DateTime today;

    Note note(String id, DateTime createdAt) {
      return Note(
        id: id,
        content: id,
        tagIds: const [],
        attachments: const [],
        createdAt: createdAt,
        updatedAt: createdAt,
      );
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('meows-heatmap-test-');
      final now = DateTime.now();
      today = DateTime(now.year, now.month, now.day);
      DateTime at(int daysAgo, int hour) {
        final day = DateTime(today.year, today.month, today.day - daysAgo);
        return DateTime(day.year, day.month, day.day, hour);
      }

      final snapshot = StoreSnapshot(
        notes: [
          note('today-a', at(0, 9)),
          note('today-b', at(0, 10)),
          note('today-c', at(0, 11)),
          note('today-d', at(0, 12)),
          note('yesterday', at(1, 9)),
          note('two-days-ago-a', at(2, 9)),
          note('two-days-ago-b', at(2, 10)),
          note('three-days-ago-a', at(3, 9)),
          note('three-days-ago-b', at(3, 10)),
          note('three-days-ago-c', at(3, 11)),
        ],
        tags: const [],
      );
      controller = NotesController(store: _SnapshotStore(tempDir, snapshot));
      await controller.initialize();
      themeController = AppThemeController(
        initialCalendarMode: CalendarDisplayMode.heatmap,
      );
    });

    tearDown(() async {
      themeController.dispose();
      controller.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets('is a standalone, uniform contribution grid', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MeowsApp(controller: controller, themeController: themeController),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final heatmap = find.byKey(const ValueKey('sidebar-heatmap'));
      expect(heatmap, findsOneWidget);
      expect(find.byType(SidebarHeatmap), findsOneWidget);
      expect(find.byType(SidebarMonthCalendar), findsNothing);
      expect(find.byKey(const ValueKey('sidebar-calendar')), findsNothing);

      // No legend, weekday axis, calendar header, or card decoration.
      expect(find.text('少'), findsNothing);
      expect(find.text('多'), findsNothing);
      expect(
        find.descendant(of: heatmap, matching: find.text('上个月')),
        findsNothing,
      );
      expect(
        find.descendant(of: heatmap, matching: find.text('今天')),
        findsNothing,
      );
      final weeks = heatmapWeeks(today);
      final labels = heatmapMonthLabels(weeks);
      expect(labels, isNotEmpty);
      final heatmapTexts = tester
          .widgetList<Text>(
            find.descendant(of: heatmap, matching: find.byType(Text)),
          )
          .map((text) => text.data)
          .toSet();
      expect(heatmapTexts, labels.map((label) => label.label).toSet());

      Color? fill(DateTime day) {
        final cell = _heatmapKey(day);
        expect(cell, findsOneWidget);
        final container = tester.widget<AnimatedContainer>(
          find.descendant(of: cell, matching: find.byType(AnimatedContainer)),
        );
        return (container.decoration as BoxDecoration).color;
      }

      bool isFramed(DateTime day) {
        final cell = _heatmapKey(day);
        expect(cell, findsOneWidget);
        final container = tester.widget<AnimatedContainer>(
          find.descendant(of: cell, matching: find.byType(AnimatedContainer)),
        );
        return container.foregroundDecoration != null;
      }

      DateTime at(int daysAgo) =>
          DateTime(today.year, today.month, today.day - daysAgo);

      final colors = appChromeTheme.heatmapColors;
      expect(colors, hasLength(5));
      expect(fill(at(0)), colors[4]);
      expect(fill(at(1)), colors[1]);
      expect(fill(at(2)), colors[2]);
      expect(fill(at(3)), colors[3]);
      expect(fill(at(5)), colors[0]);
      expect(isFramed(at(0)), isTrue, reason: 'today is focused by default');
      expect(isFramed(at(1)), isFalse);

      // Squares are equal-sized and every row and column has a uniform step.
      final todayRect = tester.getRect(_heatmapKey(at(0)));
      expect(todayRect.width, todayRect.height);
      final weekAgoRect = tester.getRect(_heatmapKey(at(7)));
      expect(
        todayRect.left - weekAgoRect.left,
        closeTo(todayRect.width + 3, 0.01),
      );
      final neighbour = today.weekday < 7 ? at(-1) : at(1);
      final neighbourRect = tester.getRect(_heatmapKey(neighbour));
      expect(
        (neighbourRect.top - todayRect.top).abs(),
        closeTo(todayRect.height + 3, 0.01),
      );

      // The grid keeps the same horizontal gutter as the notes content.
      final sidebarRect = tester.getRect(
        find.byKey(const ValueKey('sidebar-surface')),
      );
      final heatmapRect = tester.getRect(heatmap);
      expect(heatmapRect.left - sidebarRect.left, 10);
      expect(sidebarRect.right - heatmapRect.right, 10);

      // Month labels sit underneath the final grid row.
      final gridBottom = tester.getRect(_heatmapKey(weeks.last.last)).bottom;
      for (final label in labels) {
        final labelFinder = find.descendant(
          of: heatmap,
          matching: find.text(label.label),
        );
        expect(tester.getRect(labelFinder).top, greaterThan(gridBottom));
      }

      await tester.tap(_heatmapKey(at(0)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedDay, at(0));
      expect(controller.visibleNotes, hasLength(4));

      await tester.tap(_heatmapKey(at(1)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedDay, at(1));
      expect(controller.visibleNotes, hasLength(1));
      expect(isFramed(at(0)), isTrue, reason: 'today stays focused');
      expect(isFramed(at(1)), isTrue);

      await themeController.setMode(ThemeMode.dark);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        Theme.of(tester.element(find.byType(Sidebar))).brightness,
        Brightness.dark,
      );
      final darkColors = appDarkChromeTheme.heatmapColors;
      expect(darkColors, hasLength(5));
      expect(fill(at(0)), darkColors[4]);
      expect(fill(at(5)), darkColors[0]);
      expect(tester.takeException(), isNull);
    });
  });
}

Finder _heatmapKey(DateTime day) {
  String two(int value) => value.toString().padLeft(2, '0');
  return find.byKey(
    ValueKey('heatmap-day-${day.year}-${two(day.month)}-${two(day.day)}'),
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
