import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_attachment.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/ui/composer/note_composer.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-topbar-test-');
    final now = DateTime.now();
    DateTime dayAt(int offset, int hour) =>
        DateTime(now.year, now.month, now.day + offset, hour);
    final workTag = NoteTag(
      id: 'tag-work',
      name: '工作',
      createdAt: dayAt(-40, 8),
    );
    final lifeTag = NoteTag(
      id: 'tag-life',
      name: '生活',
      createdAt: dayAt(-40, 8),
    );
    const attachment = NoteAttachment(
      id: 'attachment-1',
      relativePath: 'images/attachment-1.png',
      fileName: 'attachment-1.png',
      sizeBytes: 1,
    );
    final snapshot = StoreSnapshot(
      notes: [
        Note(
          id: 'today-image',
          content: '今天的图片 #工作',
          tagIds: const ['tag-work'],
          attachments: const [attachment],
          createdAt: dayAt(0, 9),
          updatedAt: dayAt(0, 9),
        ),
        Note(
          id: 'today-link',
          content: '今天的链接 [文档](https://docs.flutter.dev) #工作',
          tagIds: const ['tag-work'],
          attachments: const [],
          createdAt: dayAt(0, 8),
          updatedAt: dayAt(0, 8),
        ),
        Note(
          id: 'recent-plain',
          content: '三天前的普通笔记 #生活',
          tagIds: const ['tag-life'],
          attachments: const [],
          createdAt: dayAt(-3, 10),
          updatedAt: dayAt(-3, 10),
        ),
        Note(
          id: 'older-link',
          content: '二十天前的裸链接 https://example.com #生活',
          tagIds: const ['tag-life'],
          attachments: const [],
          createdAt: dayAt(-20, 10),
          updatedAt: dayAt(-20, 10),
        ),
        Note(
          id: 'oldest-image',
          content: '四十天前的图片 #工作',
          tagIds: const ['tag-work'],
          attachments: const [attachment],
          createdAt: dayAt(-40, 10),
          updatedAt: dayAt(-40, 10),
        ),
      ],
      tags: [workTag, lifeTag],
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

  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> openFilterMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('main-filter-button')));
    await pumpTransition(tester);
  }

  testWidgets(
    'top bar drops the divider, shares the page background and embeds a borderless filter button',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      expect(find.text('已保存'), findsNothing);
      final searchField = find.byKey(const ValueKey('main-search-field'));
      final filterButton = find.byKey(const ValueKey('main-filter-button'));
      expect(searchField, findsOneWidget);
      expect(
        find.descendant(of: searchField, matching: filterButton),
        findsOneWidget,
      );
      expect(
        tester.widget<IconButton>(filterButton).variance,
        ButtonVariance.ghost,
      );

      final appBarFinder = find.byKey(const ValueKey('main-topbar'));
      final appBar = tester.widget<AppBar>(appBarFinder);
      final colors = Theme.of(tester.element(appBarFinder)).colorScheme;
      expect(appBar.backgroundColor, colors.background);
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .ancestor(
                    of: find.byType(NoteComposer),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
        colors.background,
      );

      final scaffold = tester.widget<Scaffold>(
        find.byWidgetPredicate(
          (widget) => widget is Scaffold && widget.headers.isNotEmpty,
        ),
      );
      expect(scaffold.headers, hasLength(1));
      expect(scaffold.headers.single, isA<AppBar>());
    },
  );

  testWidgets(
    'search field filters within the selected tag and can be cleared',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      controller.selectTag('tag-work');
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      final searchField = find.byKey(const ValueKey('main-search-field'));
      await tester.enterText(searchField, '链接');
      await tester.pump();

      expect(controller.searchQuery, '链接');
      expect(controller.visibleNotes.map((note) => note.id), ['today-link']);

      await tester.enterText(searchField, '不存在');
      await tester.pump();
      expect(controller.visibleNotes, isEmpty);
      expect(find.text('没有找到匹配的笔记'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlineButton, '清除搜索'));
      await pumpUi(tester);
      expect(controller.searchQuery, isEmpty);
      expect(controller.visibleNotes, hasLength(3));
      expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);

      await tester.enterText(searchField, '图片');
      await tester.pump();
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'oldest-image',
      });
      await tester.tap(
        find.descendant(of: searchField, matching: find.byIcon(LucideIcons.x)),
      );
      await tester.pump();
      expect(controller.searchQuery, isEmpty);
      expect(controller.visibleNotes, hasLength(3));
    },
  );

  testWidgets('filter popover offers time range and no tag or date list', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    await openFilterMenu(tester);

    expect(find.byKey(const ValueKey('main-filter-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('filter-section-time')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('filter-section-content')),
      findsOneWidget,
    );
    expect(find.text('时间范围'), findsOneWidget);
    expect(find.text('包含内容'), findsOneWidget);
    expect(find.text('可多选'), findsOneWidget);
    expect(find.text('按标签'), findsNothing);
    expect(find.text('按日期'), findsNothing);
    expect(find.byKey(const ValueKey('filter-tag-tag-work')), findsNothing);
    expect(find.byKey(const ValueKey('filter-option-all')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-time-today')));
    await pumpTransition(tester);
    expect(find.byKey(const ValueKey('main-filter-menu')), findsOneWidget);
    expect(controller.timeRange, NoteTimeRange.today);
    expect(controller.visibleNotes.map((note) => note.id).toSet(), {
      'today-image',
      'today-link',
    });

    await tester.tap(find.byKey(const ValueKey('filter-time-last7Days')));
    await pumpTransition(tester);
    expect(controller.visibleNotes.map((note) => note.id).toSet(), {
      'today-image',
      'today-link',
      'recent-plain',
    });

    await tester.tap(find.byKey(const ValueKey('filter-time-last30Days')));
    await pumpTransition(tester);
    expect(controller.visibleNotes.map((note) => note.id).toSet(), {
      'today-image',
      'today-link',
      'recent-plain',
      'older-link',
    });

    await tester.tap(find.byKey(const ValueKey('filter-time-all')));
    await pumpTransition(tester);
    expect(controller.timeRange, NoteTimeRange.all);
    expect(controller.visibleNotes, hasLength(5));
  });

  testWidgets(
    'content buttons are multi-select and combine with the tag scope',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      controller.selectTag('tag-work');
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await openFilterMenu(tester);

      await tester.tap(find.byKey(const ValueKey('filter-content-images')));
      await pumpTransition(tester);
      expect(controller.contentFilters, {NoteContentFilter.images});
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'oldest-image',
      });
      expect(find.byKey(const ValueKey('main-filter-menu')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter-reset')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('filter-content-links')));
      await pumpTransition(tester);
      expect(controller.contentFilters, {
        NoteContentFilter.images,
        NoteContentFilter.links,
      });
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
        'oldest-image',
      });

      await tester.tap(find.byKey(const ValueKey('filter-content-images')));
      await pumpTransition(tester);
      expect(controller.contentFilters, {NoteContentFilter.links});
      expect(controller.visibleNotes.map((note) => note.id), ['today-link']);

      final filterButton = find.byKey(const ValueKey('main-filter-button'));
      final activeIcon = tester.widget<Icon>(
        find.descendant(of: filterButton, matching: find.byType(Icon)),
      );
      expect(
        activeIcon.color,
        Theme.of(tester.element(filterButton)).colorScheme.primary,
      );

      await tester.tap(find.byKey(const ValueKey('filter-reset')));
      await pumpTransition(tester);
      expect(controller.contentFilters, isEmpty);
      expect(controller.timeRange, NoteTimeRange.all);
      expect(controller.visibleNotes, hasLength(3));
      expect(find.byKey(const ValueKey('filter-reset')), findsNothing);
    },
  );

  testWidgets('empty state offers to reset panel filters', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    controller.selectTag('tag-life');
    controller.toggleContentFilter(NoteContentFilter.images);
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    expect(controller.visibleNotes, isEmpty);
    expect(find.text('没有符合筛选条件的笔记'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlineButton, '重置筛选'));
    await pumpUi(tester);
    expect(find.text('没有符合筛选条件的笔记'), findsNothing);
    expect(controller.visibleNotes, hasLength(2));
    expect(controller.selectedTagId, 'tag-life');
  });

  testWidgets(
    'compact top bar with an active panel filter and search does not overflow',
    (tester) async {
      controller.selectTag('tag-work');
      controller.toggleContentFilter(NoteContentFilter.images);
      await tester.binding.setSurfaceSize(const Size(480, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.enterText(
        find.byKey(const ValueKey('main-search-field')),
        '图片',
      );
      await tester.pump();

      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'oldest-image',
      });
      expect(tester.takeException(), isNull);
    },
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
