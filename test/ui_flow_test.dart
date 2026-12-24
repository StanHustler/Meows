import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_attachment.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/theme/app_theme.dart';
import 'package:meows/ui/composer/note_composer.dart';
import 'package:meows/ui/sidebar.dart';
import 'package:meows/ui/sidebar/sidebar_stats.dart';
import 'package:meows/ui/widgets/app_feedback.dart';
import 'package:meows/ui/widgets/windows_title_bar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'wysiwyg_test_helpers.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-ui-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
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

  Future<void> drainToasts(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('compact layout opens navigation overlay and filters by tag', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await controller.addNote(content: '甲 #工作', images: const []);
      await controller.addNote(content: '乙 #生活', images: const []);
    });
    await tester.binding.setSurfaceSize(const Size(760, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    expect(find.byType(Sidebar), findsNothing);
    await tester.tap(find.byIcon(LucideIcons.panelLeftOpen));
    await pumpTransition(tester);
    expect(find.byType(Sidebar), findsOneWidget);

    final workButton = find.descendant(
      of: find.byType(Sidebar),
      matching: find.text('工作'),
    );
    expect(workButton, findsOneWidget);
    await tester.tap(workButton);
    await pumpTransition(tester);

    final workTag = controller.tags.firstWhere((tag) => tag.name == '工作');
    expect(controller.selectedTagId, workTag.id);
    expect(controller.visibleNotes, hasLength(1));
    expect(find.byType(Sidebar), findsNothing);
  });

  testWidgets('mobile-sized layout renders without overflowing', (
    tester,
  ) async {
    await tester.runAsync(
      () => controller.addNote(content: '一条带 #标签 的想法', images: const []),
    );
    await tester.binding.setSurfaceSize(const Size(480, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    expect(richEditorFinder(), findsOneWidget);
    expect(find.byIcon(LucideIcons.panelLeftOpen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('windows title bar hosts the about menu', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      final titleBar = find.byType(WindowsTitleBar);
      expect(titleBar, findsOneWidget);
      expect(tester.getSize(titleBar).height, kWindowsTitleBarHeight);
      expect(
        find.descendant(of: titleBar, matching: find.text('关于')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: titleBar, matching: find.text('meows')),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('关于')),
        findsNothing,
      );

      await tester.tap(find.text('关于'));
      await pumpTransition(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('关于 meows'), findsOneWidget);
      expect(find.text('版本 1.0.0'), findsOneWidget);

      await tester.tap(find.widgetWithText(PrimaryButton, '好的'));
      await pumpTransition(tester);
      expect(find.byType(AlertDialog), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('chrome surfaces share the theme color without borders', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      expect(appChromeTheme.backgroundColor, const Color(0xFFF9FAFB));
      final titleSurface = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('windows-titlebar-surface')),
      );
      await tester.tap(find.byIcon(LucideIcons.panelLeftOpen));
      await pumpTransition(tester);
      final sidebarSurface = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('sidebar-drawer-surface')),
      );
      expect(titleSurface.color, appChromeTheme.backgroundColor);
      expect(sidebarSurface.color, appChromeTheme.backgroundColor);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('main and sidebar top bars align with the content inset', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    try {
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      expect(
        MediaQuery.sizeOf(tester.element(find.byType(Scaffold))).width,
        1280,
      );
      expect(find.byType(Sidebar), findsOneWidget);
      expect(find.text('本地笔记'), findsNothing);

      final appBar = find.byKey(const ValueKey('main-topbar'));
      final sidebarHeader = find.byKey(const ValueKey('sidebar-header'));
      expect(appBar, findsOneWidget);
      expect(sidebarHeader, findsOneWidget);
      expect(tester.getTopLeft(appBar).dy, tester.getTopLeft(sidebarHeader).dy);
      expect(
        tester.getSize(appBar).height,
        tester.getSize(sidebarHeader).height,
      );
      expect(tester.getSize(appBar).height, 56);

      final title = find.descendant(of: appBar, matching: find.text('全部笔记'));
      final titleStyle = DefaultTextStyle.of(tester.element(title)).style;
      expect(titleStyle.fontSize, 16);
      expect(titleStyle.fontWeight, FontWeight.w600);
      final sidebarToggle = find.byKey(
        const ValueKey('sidebar-collapse-button'),
      );
      final sidebarIcon = find.descendant(
        of: sidebarToggle,
        matching: find.byType(Icon),
      );
      expect(tester.getSize(sidebarToggle), const Size(32, 32));
      expect(tester.getSize(sidebarIcon), const Size(16, 16));
      expect(
        tester.getCenter(sidebarIcon).dy,
        closeTo(tester.getCenter(title).dy, 0.01),
      );
      final sidebarNumbers = find.descendant(
        of: find.byType(Sidebar),
        matching: find.text('0'),
      );
      expect(sidebarNumbers, findsWidgets);
      // The stats panel also renders numbers; only the navigation counts use
      // the right-aligned count column this test is checking.
      final sidebarCountNumbers = sidebarNumbers.evaluate().where(
        (element) =>
            element.findAncestorWidgetOfExactType<SidebarStats>() == null,
      );
      expect(sidebarCountNumbers, isNotEmpty);
      for (final element in sidebarCountNumbers) {
        final number = find.byElementPredicate(
          (candidate) => identical(candidate, element),
        );
        expect(
          tester.getTopRight(number).dx,
          closeTo(tester.getTopRight(sidebarIcon).dx, 0.01),
        );
      }
      final ghostTheme = tester.widget<ComponentTheme<GhostButtonTheme>>(
        find.descendant(
          of: sidebarToggle,
          matching: find.byType(ComponentTheme<GhostButtonTheme>),
        ),
      );
      expect(
        ghostTheme.data.decoration!(tester.element(sidebarToggle), {
          WidgetState.hovered,
        }, const BoxDecoration()),
        const BoxDecoration(),
      );
      final composer = find.byType(NoteComposer);
      expect(
        tester.getTopLeft(title).dx,
        closeTo(tester.getTopLeft(composer).dx, 0.01),
      );
      final padding = tester.widget<AppBar>(appBar).padding! as EdgeInsets;
      expect(padding.left, padding.right);
      expect(
        tester.getTopLeft(appBar).dx + padding.left,
        closeTo(tester.getTopLeft(composer).dx, 0.01),
      );
      expect(
        tester.getTopRight(appBar).dx - padding.right,
        closeTo(tester.getTopRight(composer).dx, 0.01),
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('collapsed sidebar toggle aligns left with the composer', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    try {
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.tap(find.byKey(const ValueKey('sidebar-collapse-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Sidebar), findsNothing);

      final toggle = find.byKey(const ValueKey('appbar-navigation-toggle'));
      expect(toggle, findsOneWidget);
      final icon = find.descendant(of: toggle, matching: find.byType(Icon));
      expect(tester.getSize(icon), const Size(16, 16));
      expect(
        tester.getTopLeft(icon).dx,
        closeTo(tester.getTopLeft(find.byType(NoteComposer)).dx, 0.01),
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('sidebar section labels use a smaller subtitle style', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    final sidebar = find.byType(Sidebar);
    expect(sidebar, findsOneWidget);
    final navLabel = tester.widget<Text>(
      find.descendant(of: sidebar, matching: find.text('全部笔记')),
    );
    final theme = Theme.of(tester.element(sidebar));
    for (final label in ['笔记', '标签']) {
      final sectionLabel = tester.widget<Text>(
        find.byElementPredicate((element) {
          final widget = element.widget;
          if (widget is! Text || widget.data != label) {
            return false;
          }
          if (element.findAncestorWidgetOfExactType<Sidebar>() == null) {
            return false;
          }
          // The stats panel reuses the 笔记 / 标签 labels for its columns.
          return element.findAncestorWidgetOfExactType<SidebarStats>() == null;
        }),
      );
      expect(sectionLabel.style!.fontSize, theme.typography.xSmall.fontSize);
      expect(
        sectionLabel.style!.fontSize!,
        lessThan(navLabel.style!.fontSize!),
      );
      expect(sectionLabel.style!.color, theme.colorScheme.mutedForeground);
    }
  });

  testWidgets('shadcn toast is wired into the app', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    showAppSnackBar(tester.element(richEditorFinder()), '已复制正文');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('已复制正文'), findsOneWidget);
    await drainToasts(tester);
  });

  testWidgets('image preview opens and closes through a shadcn dialog', (
    tester,
  ) async {
    final imageFile = File('${tempDir.path}/pixel.png');
    await tester.runAsync(() async {
      await imageFile.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      await controller.addNote(
        content: '带图片的笔记',
        images: [ImageInput(sourcePath: imageFile.path, fileName: 'pixel.png')],
      );
    });
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    await tester.tap(find.byType(Image).first);
    await pumpTransition(tester);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('pixel.png'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlineButton, '关闭'));
    await pumpTransition(tester);
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('note menu edits and deletes through shadcn overlays', (
    tester,
  ) async {
    await tester.runAsync(
      () => controller.addNote(content: '原始内容 #工作', images: const []),
    );
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    final moreButton = find.byIcon(LucideIcons.ellipsis);
    expect(moreButton, findsOneWidget);
    await tester.tap(moreButton);
    await pumpTransition(tester);
    expect(find.text('复制正文'), findsOneWidget);

    await tester.tap(find.text('编辑'));
    await pumpTransition(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('编辑笔记'), findsOneWidget);

    await enterRichMarkdown(
      tester,
      '更新后的内容 #新标签',
      scope: find.byType(AlertDialog),
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(PrimaryButton, '保存'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await pumpTransition(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.notes.single.content, '更新后的内容 #新标签');
    expect(controller.tagNamesFor(controller.notes.single), ['新标签']);

    await tester.tap(find.byIcon(LucideIcons.ellipsis));
    await pumpTransition(tester);
    await tester.tap(find.text('删除'));
    await pumpTransition(tester);
    expect(find.text('删除这条笔记？'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(DestructiveButton, '删除'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await pumpTransition(tester);
    expect(controller.notes, isEmpty);
    await drainToasts(tester);
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
