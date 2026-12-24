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
import 'package:meows/ui/home_shell.dart';
import 'package:meows/ui/sidebar/month_calendar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;
  late AppThemeController themeController;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-appearance-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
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

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('sidebar-more-button')));
    await pumpTransition(tester);
    await tester.tap(find.byKey(const ValueKey('more-menu-settings')));
    await pumpTransition(tester);
  }

  Future<void> pumpThemeChange(WidgetTester tester) async {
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

  testDesktopWidgets('appearance setting switches the app to dark and back', (
    tester,
  ) async {
    useDesktopView(tester);
    await tester.pumpWidget(
      MeowsApp(controller: controller, themeController: themeController),
    );
    await pumpUi(tester);

    final home = find.byType(HomeShell);
    expect(Theme.of(tester.element(home)).brightness, Brightness.light);

    await openSettings(tester);
    expect(find.byType(SettingsDialog), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-theme-dark')));
    await pumpThemeChange(tester);

    expect(themeController.mode, ThemeMode.dark);
    expect(
      find.byType(SettingsDialog),
      findsOneWidget,
      reason: 'the settings dialog should stay open after a theme change',
    );
    expect(
      Theme.of(tester.element(find.byType(SettingsDialog))).brightness,
      Brightness.dark,
    );
    expect(
      Theme.of(tester.element(home)).colorScheme.background,
      appDarkColorScheme.background,
    );
    final sidebarSurface = tester.widget<ColoredBox>(
      find.byKey(const ValueKey('sidebar-surface')),
    );
    expect(sidebarSurface.color, appDarkChromeTheme.backgroundColor);
    expect(tester.element(home).scrimColor, appDarkChromeTheme.scrimColor);
    expect(
      (tester
                  .widget<DecoratedBox>(
                    find.byKey(const ValueKey('settings-sidebar')),
                  )
                  .decoration
              as BoxDecoration)
          .color,
      appDarkChromeTheme.backgroundColor,
    );
    expect(
      tester
          .widget<ColoredBox>(find.byKey(const ValueKey('settings-main')))
          .color,
      appDarkColorScheme.background,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('settings-theme-light')));
    await pumpThemeChange(tester);

    expect(themeController.mode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.byType(SettingsDialog))).brightness,
      Brightness.light,
    );
    expect(
      tester
          .widget<ColoredBox>(find.byKey(const ValueKey('sidebar-surface')))
          .color,
      appChromeTheme.backgroundColor,
    );
  });

  testDesktopWidgets('跟随系统 follows the platform brightness', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    useDesktopView(tester);
    await tester.pumpWidget(
      MeowsApp(controller: controller, themeController: themeController),
    );
    await pumpUi(tester);
    await openSettings(tester);

    await tester.tap(find.byKey(const ValueKey('settings-theme-system')));
    await pumpThemeChange(tester);
    expect(themeController.mode, ThemeMode.system);

    final home = find.byType(HomeShell);
    expect(Theme.of(tester.element(home)).brightness, Brightness.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await pumpThemeChange(tester);
    expect(Theme.of(tester.element(home)).brightness, Brightness.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await pumpThemeChange(tester);
    expect(Theme.of(tester.element(home)).brightness, Brightness.light);
    expect(tester.takeException(), isNull);
  });

  testDesktopWidgets(
    'calendar display setting switches calendar, heatmap, off',
    (tester) async {
      useDesktopView(tester);
      await tester.pumpWidget(
        MeowsApp(controller: controller, themeController: themeController),
      );
      await pumpUi(tester);

      expect(find.byType(SidebarMonthCalendar), findsOneWidget);
      expect(find.byKey(const ValueKey('sidebar-calendar')), findsOneWidget);
      expect(find.byKey(const ValueKey('sidebar-heatmap')), findsNothing);

      await openSettings(tester);
      expect(find.text('日历显示'), findsOneWidget);
      expect(find.text('关'), findsOneWidget);
      expect(find.text('日历'), findsOneWidget);
      expect(find.text('热力图'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('settings-calendar-off')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('settings-calendar-calendar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('settings-calendar-heatmap')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('settings-calendar-heatmap')),
          matching: find.byType(Icon),
        ),
        findsNothing,
        reason: 'calendar modes are plain text options, not cards',
      );

      await tester.tap(find.byKey(const ValueKey('settings-calendar-heatmap')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(themeController.calendarMode, CalendarDisplayMode.heatmap);
      expect(find.byType(SettingsDialog), findsOneWidget);
      expect(
        find.byKey(const ValueKey('settings-pane-appearance')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('settings-close-button')));
      await pumpTransition(tester);
      expect(find.byType(SettingsDialog), findsNothing);
      expect(find.byType(SidebarMonthCalendar), findsNothing);
      expect(find.byKey(const ValueKey('sidebar-heatmap')), findsOneWidget);

      await openSettings(tester);
      await tester.tap(find.byKey(const ValueKey('settings-calendar-off')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('settings-close-button')));
      await pumpTransition(tester);
      expect(themeController.calendarMode, CalendarDisplayMode.off);
      expect(find.byType(SidebarMonthCalendar), findsNothing);
      expect(find.byKey(const ValueKey('sidebar-calendar')), findsNothing);
      expect(find.byKey(const ValueKey('sidebar-heatmap')), findsNothing);
      expect(find.byKey(const ValueKey('sidebar-more-button')), findsOneWidget);

      await openSettings(tester);
      await tester.tap(
        find.byKey(const ValueKey('settings-calendar-calendar')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('settings-close-button')));
      await pumpTransition(tester);
      expect(themeController.calendarMode, CalendarDisplayMode.calendar);
      expect(find.byType(SidebarMonthCalendar), findsOneWidget);
      expect(find.byKey(const ValueKey('sidebar-heatmap')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testDesktopWidgets('data panel switch toggles the sidebar statistics', (
    tester,
  ) async {
    useDesktopView(tester);
    await tester.pumpWidget(
      MeowsApp(controller: controller, themeController: themeController),
    );
    await pumpUi(tester);

    expect(find.byKey(const ValueKey('sidebar-stats')), findsOneWidget);
    await openSettings(tester);
    expect(find.text('数据面板'), findsOneWidget);
    final switchFinder = find.byKey(
      const ValueKey('settings-data-panel-switch'),
    );
    expect(switchFinder, findsOneWidget);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);

    await tester.tap(switchFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(themeController.showDataPanel, isFalse);
    expect(find.byType(SettingsDialog), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-close-button')));
    await pumpTransition(tester);
    expect(find.byKey(const ValueKey('sidebar-stats')), findsNothing);
    expect(find.byKey(const ValueKey('sidebar-calendar')), findsOneWidget);

    await openSettings(tester);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    await tester.tap(switchFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(themeController.showDataPanel, isTrue);
    await tester.tap(find.byKey(const ValueKey('settings-close-button')));
    await pumpTransition(tester);
    expect(find.byKey(const ValueKey('sidebar-stats')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
