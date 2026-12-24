import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/theme/app_theme.dart';
import 'package:meows/ui/dialogs/settings_dialog.dart';
import 'package:meows/ui/sidebar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-more-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void useDesktopView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 250));
  }

  void testDesktopWidgets(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await body(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testDesktopWidgets('sidebar bottom is a 更多 button without a top divider', (
    tester,
  ) async {
    useDesktopView(tester);
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    final sidebar = find.byType(Sidebar);
    expect(
      find.descendant(of: sidebar, matching: find.text('更多')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sidebar, matching: find.text('保存在本机')),
      findsNothing,
    );
    expect(
      find.descendant(of: sidebar, matching: find.byType(Divider)),
      findsNothing,
    );

    final more = find.byKey(const ValueKey('sidebar-more-button'));
    expect(more, findsOneWidget);
    expect(
      tester.getBottomLeft(sidebar).dy - tester.getBottomLeft(more).dy,
      lessThan(32),
    );
  });

  testDesktopWidgets('更多 opens upward to settings and about', (tester) async {
    useDesktopView(tester);
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    final more = find.byKey(const ValueKey('sidebar-more-button'));
    await tester.tap(more);
    await pumpTransition(tester);

    final menu = find.byKey(const ValueKey('sidebar-more-menu'));
    expect(menu, findsOneWidget);
    expect(
      find.descendant(of: menu, matching: find.text('设置')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menu, matching: find.text('关于')),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(menu).dy,
      lessThanOrEqualTo(tester.getTopLeft(more).dy),
    );

    await tester.tap(find.byKey(const ValueKey('more-menu-settings')));
    await pumpTransition(tester);
    expect(menu, findsNothing);
    expect(find.byType(SettingsDialog), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-close-button')));
    await pumpTransition(tester);
    expect(find.byType(SettingsDialog), findsNothing);

    await tester.tap(more);
    await pumpTransition(tester);
    await tester.tap(find.byKey(const ValueKey('more-menu-about')));
    await pumpTransition(tester);
    expect(find.text('关于 meows'), findsOneWidget);
    await tester.tap(find.widgetWithText(PrimaryButton, '好的'));
    await pumpTransition(tester);
    expect(find.text('关于 meows'), findsNothing);
  });

  testDesktopWidgets(
    'settings dialog has an appearance/shortcuts split layout',
    (tester) async {
      useDesktopView(tester);
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.tap(find.byKey(const ValueKey('sidebar-more-button')));
      await pumpTransition(tester);
      await tester.tap(find.byKey(const ValueKey('more-menu-settings')));
      await pumpTransition(tester);

      final appearanceNav = find.byKey(
        const ValueKey('settings-nav-appearance'),
      );
      final shortcutsNav = find.byKey(const ValueKey('settings-nav-shortcuts'));
      final appearancePane = find.byKey(
        const ValueKey('settings-pane-appearance'),
      );
      expect(appearanceNav, findsOneWidget);
      expect(shortcutsNav, findsOneWidget);
      expect(appearancePane, findsOneWidget);
      final sidebarDecoration =
          tester
                  .widget<DecoratedBox>(
                    find.byKey(const ValueKey('settings-sidebar')),
                  )
                  .decoration
              as BoxDecoration;
      final settingsContext = tester.element(appearanceNav);
      expect(sidebarDecoration.color, settingsContext.chromeColor);
      expect(
        tester
            .widget<ColoredBox>(find.byKey(const ValueKey('settings-main')))
            .color,
        settingsContext.colors.background,
      );
      expect(
        (tester
                    .widget<AnimatedContainer>(
                      find.descendant(
                        of: appearanceNav,
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .decoration
                as BoxDecoration)
            .color,
        settingsContext.colors.secondary,
      );
      expect(
        tester.getTopRight(appearanceNav).dx,
        lessThan(tester.getTopLeft(appearancePane).dx),
      );
      expect(
        tester.getTopLeft(shortcutsNav).dy,
        greaterThan(tester.getTopLeft(appearanceNav).dy),
      );
      expect(find.text('主题'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('主题')).style,
        settingsContext.subtitleStyle,
      );
      expect(
        tester.widget<Text>(find.text('设置')).style,
        settingsContext.subtitleStyle,
      );
      for (final description in [
        '调整界面的配色与显示方式。',
        '选择界面的明暗风格。',
        '更改会立即生效，并自动保存。',
      ]) {
        expect(find.text(description), findsNothing);
      }
      expect(
        DefaultTextStyle.of(tester.element(find.text('主题'))).style.fontFamily,
        'MiSans',
      );

      await tester.tap(shortcutsNav);
      await tester.pump();
      expect(appearancePane, findsNothing);
      expect(
        find.byKey(const ValueKey('settings-pane-shortcuts')),
        findsOneWidget,
      );
      expect(find.text('发送笔记'), findsOneWidget);
      expect(find.text('Ctrl'), findsWidgets);
      expect(
        tester.widget<Text>(find.text('界面控制')).style,
        settingsContext.subtitleStyle,
      );
      for (final description in [
        '查看输入笔记时可直接使用的键盘快捷键。',
        '快捷键设置暂时仅供查看，暂不支持自定义。',
      ]) {
        expect(find.text(description), findsNothing);
      }

      await tester.tap(appearanceNav);
      await tester.pump();
      expect(appearancePane, findsOneWidget);
      expect(find.text('主题'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
