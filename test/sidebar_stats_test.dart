import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/theme/app_theme.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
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
    tempDir = await Directory.systemTemp.createTemp('meows-stats-test-');
    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    DateTime daysAgo(int days, int hour) {
      final day = DateTime(today.year, today.month, today.day - days);
      return DateTime(day.year, day.month, day.day, hour);
    }

    final oldest = daysAgo(9, 8);
    final snapshot = StoreSnapshot(
      notes: [
        note('oldest', oldest),
        note('recent-1', daysAgo(1, 9)),
        note('recent-2', daysAgo(1, 10)),
      ],
      tags: [
        NoteTag(id: 'tag-work', name: '工作', createdAt: oldest),
        NoteTag(id: 'tag-life', name: '生活', createdAt: oldest),
      ],
    );
    controller = NotesController(store: _SnapshotStore(tempDir, snapshot));
    await controller.initialize();
    themeController = AppThemeController();
  });

  tearDown(() async {
    themeController.dispose();
    controller.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('the day counter is inclusive and blank without notes', () async {
    expect(controller.daysSinceFirstNote, 10);

    final empty = NotesController(
      store: _SnapshotStore(tempDir, const StoreSnapshot(notes: [], tags: [])),
    );
    addTearDown(empty.dispose);
    await empty.initialize();
    expect(empty.daysSinceFirstNote, 0);
  });

  testWidgets('shows three stat columns above the calendar', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MeowsApp(controller: controller, themeController: themeController),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final stats = find.byKey(const ValueKey('sidebar-stats'));
    expect(stats, findsOneWidget);
    final sidebarRect = tester.getRect(
      find.byKey(const ValueKey('sidebar-surface')),
    );
    final statsRect = tester.getRect(stats);
    expect(statsRect.left - sidebarRect.left, 20);
    expect(sidebarRect.right - statsRect.right, 20);
    expect(
      find.descendant(of: stats, matching: find.byType(DecoratedBox)),
      findsNothing,
    );
    Finder inStats(String text) =>
        find.descendant(of: stats, matching: find.text(text));

    expect(inStats('笔记'), findsOneWidget);
    expect(inStats('标签'), findsOneWidget);
    expect(inStats('天数'), findsOneWidget);
    expect(inStats('3'), findsOneWidget);
    expect(inStats('2'), findsOneWidget);
    expect(inStats('10'), findsOneWidget);

    // Three columns ordered left to right. Each label is centered underneath
    // its number, while the first and last columns stay flush with the
    // content edges.
    final noteLabel = tester.getTopLeft(inStats('笔记'));
    final tagLabel = tester.getTopLeft(inStats('标签'));
    final dayLabel = tester.getTopLeft(inStats('天数'));
    expect(noteLabel.dx, lessThan(tagLabel.dx));
    expect(tagLabel.dx, lessThan(dayLabel.dx));
    expect(noteLabel.dy, closeTo(tagLabel.dy, 0.01));
    expect(tagLabel.dy, closeTo(dayLabel.dy, 0.01));
    expect(noteLabel.dx, statsRect.left);
    expect(tester.getTopRight(inStats('10')).dx, statsRect.right);
    expect(
      tester.getCenter(inStats('3')).dx,
      closeTo(tester.getCenter(inStats('笔记')).dx, 0.01),
    );
    expect(
      tester.getCenter(inStats('2')).dx,
      closeTo(tester.getCenter(inStats('标签')).dx, 0.01),
    );
    expect(
      tester.getCenter(inStats('10')).dx,
      closeTo(tester.getCenter(inStats('天数')).dx, 0.01),
    );
    expect(
      tester.getBottomLeft(inStats('3')).dy,
      lessThanOrEqualTo(noteLabel.dy),
    );
    expect(
      tester.getBottomLeft(inStats('2')).dy,
      lessThanOrEqualTo(tagLabel.dy),
    );
    expect(
      tester.getBottomLeft(inStats('10')).dy,
      lessThanOrEqualTo(dayLabel.dy),
    );

    final calendar = find.byKey(const ValueKey('sidebar-calendar'));
    expect(calendar, findsOneWidget);
    expect(tester.widget(calendar), isA<Column>());
    final calendarRect = tester.getRect(calendar);
    expect(calendarRect.left, sidebarRect.left + 10);
    expect(calendarRect.right, sidebarRect.right - 10);
    expect(
      tester.getBottomLeft(stats).dy,
      lessThan(tester.getTopLeft(calendar).dy),
    );

    await themeController.setShowDataPanel(false);
    await tester.pump();
    expect(find.byKey(const ValueKey('sidebar-stats')), findsNothing);
    expect(calendar, findsOneWidget);

    await themeController.setShowDataPanel(true);
    await tester.pump();
    expect(find.byKey(const ValueKey('sidebar-stats')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _SnapshotStore extends LocalStore {
  _SnapshotStore(Directory root, this.snapshot) : super(root: root);

  final StoreSnapshot snapshot;

  @override
  Future<StoreSnapshot> load() async => snapshot;

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
