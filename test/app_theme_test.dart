import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/theme/app_theme.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ThemeMode;

void main() {
  test('app theme uses MiSans for every text style family', () {
    final theme = buildAppTheme();

    expect(theme.typography.sans.fontFamily, 'MiSans');
    expect(
      theme.typography.sans.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
    expect(theme.typography.mono.fontFamily, 'MiSans');
    expect(theme.typography.inlineCode.fontFamily, 'MiSans');
    expect(theme.typography.inlineCode.fontWeight, FontWeight.w600);
    expect(theme.typography.inlineCode.fontSize, 14);
  });

  test('every typography style carries the MiSans family', () {
    final typography = buildAppTypography();
    final styles = <TextStyle>[
      typography.sans,
      typography.mono,
      typography.xSmall,
      typography.small,
      typography.base,
      typography.large,
      typography.xLarge,
      typography.x2Large,
      typography.x3Large,
      typography.x4Large,
      typography.x5Large,
      typography.x6Large,
      typography.x7Large,
      typography.x8Large,
      typography.x9Large,
      typography.h1,
      typography.h2,
      typography.h3,
      typography.h4,
      typography.p,
      typography.blockQuote,
      typography.inlineCode,
      typography.lead,
      typography.textLarge,
      typography.textSmall,
      typography.textMuted,
    ];
    for (final style in styles) {
      expect(style.fontFamily, 'MiSans');
      expect(style.fontFamilyFallback, contains('Microsoft YaHei UI'));
    }
    expect(typography.p.fontSize, 16);
    expect(typography.p.fontWeight, FontWeight.w400);
  });

  test('light and dark themes use distinct palettes', () {
    final light = buildAppTheme();
    final dark = buildAppTheme(brightness: Brightness.dark);

    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.colorScheme.background, appLightColorScheme.background);
    expect(dark.colorScheme.background, appDarkColorScheme.background);
    expect(dark.colorScheme.background, isNot(light.colorScheme.background));
    expect(dark.colorScheme.foreground, appDarkColorScheme.foreground);
    expect(dark.colorScheme.card, appDarkColorScheme.card);
    expect(dark.typography.sans.fontFamily, 'MiSans');
    expect(dark.typography.inlineCode.fontFamily, 'MiSans');
    expect(
      appDarkChromeTheme.backgroundColor,
      isNot(appChromeTheme.backgroundColor),
    );
    expect(appChromeTheme.heatmapColors, hasLength(5));
    expect(appDarkChromeTheme.heatmapColors, hasLength(5));
    expect(appChromeTheme.heatmapColors.first, appLightColorScheme.muted);
    expect(appDarkChromeTheme.heatmapColors.first, appDarkColorScheme.muted);
    expect(
      appChromeTheme.heatmapColors.toSet(),
      hasLength(appChromeTheme.heatmapColors.length),
    );
    expect(
      appDarkChromeTheme.heatmapColors.toSet(),
      hasLength(appDarkChromeTheme.heatmapColors.length),
    );
  });

  test('appearance preference is persisted beside the notes store', () async {
    final directory = await Directory.systemTemp.createTemp(
      'meows-theme-test-',
    );
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });

    final store = AppThemeStore(directory);
    expect(
      await store.load(),
      const AppearancePreferences(
        themeMode: ThemeMode.light,
        calendarMode: CalendarDisplayMode.calendar,
        showDataPanel: true,
      ),
    );

    const saved = AppearancePreferences(
      themeMode: ThemeMode.dark,
      calendarMode: CalendarDisplayMode.heatmap,
      showDataPanel: false,
    );
    await store.save(saved);
    expect(await store.load(), saved);
    expect(store.file.existsSync(), isTrue);

    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.mode, ThemeMode.dark);
    expect(controller.calendarMode, CalendarDisplayMode.heatmap);
    expect(controller.showDataPanel, isFalse);

    await controller.setMode(ThemeMode.system);
    expect(controller.mode, ThemeMode.system);
    var loaded = await store.load();
    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.calendarMode, CalendarDisplayMode.heatmap);

    await controller.setCalendarMode(CalendarDisplayMode.off);
    expect(controller.calendarMode, CalendarDisplayMode.off);
    loaded = await store.load();
    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.calendarMode, CalendarDisplayMode.off);
    expect(loaded.showDataPanel, isFalse);

    await controller.setShowDataPanel(true);
    expect(controller.showDataPanel, isTrue);
    loaded = await store.load();
    expect(loaded.showDataPanel, isTrue);
    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.calendarMode, CalendarDisplayMode.off);
  });

  test('a malformed appearance file falls back to light', () async {
    final directory = await Directory.systemTemp.createTemp(
      'meows-theme-bad-test-',
    );
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });

    final store = AppThemeStore(directory);
    await store.file.writeAsString('not json');
    final loaded = await store.load();
    expect(loaded.themeMode, ThemeMode.light);
    expect(loaded.calendarMode, CalendarDisplayMode.calendar);
    expect(loaded.showDataPanel, isTrue);
  });
}
