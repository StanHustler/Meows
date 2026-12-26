import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:path/path.dart' as p;
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Theme-backed tokens for the custom window chrome and the app-specific
/// surfaces the component library does not model itself.
///
/// Provided to the subtree through [ComponentTheme] by [AppThemeScope].
@immutable
class AppChromeTheme extends ComponentThemeData {
  const AppChromeTheme({
    required this.backgroundColor,
    required this.scrimColor,
    required this.drawerShadowColor,
    required this.popupShadowColor,
    required this.imageOverlayColor,
    required this.imageActionBackground,
    required this.imageActionBackgroundHover,
    required this.imageActionForeground,
    required this.heatmapColors,
  });

  /// Background of the title bar and sidebar.
  final Color backgroundColor;

  /// Dimming layer behind the compact-layout navigation drawer.
  final Color scrimColor;

  /// Shadow cast by the compact-layout navigation drawer.
  final Color drawerShadowColor;

  /// Shadow used by floating menus such as tag suggestions.
  final Color popupShadowColor;

  /// Darkening layer shown over an image while it is hovered.
  final Color imageOverlayColor;

  /// Circular action button drawn on top of an image.
  final Color imageActionBackground;

  /// Hovered state of [imageActionBackground].
  final Color imageActionBackgroundHover;

  /// Icon color drawn on top of [imageActionBackground].
  final Color imageActionForeground;

  /// Five heatmap levels for note activity, indexed by level. Index 0 is
  /// blank; levels 1–4 get progressively brighter.
  final List<Color> heatmapColors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppChromeTheme &&
          other.backgroundColor == backgroundColor &&
          other.scrimColor == scrimColor &&
          other.drawerShadowColor == drawerShadowColor &&
          other.popupShadowColor == popupShadowColor &&
          other.imageOverlayColor == imageOverlayColor &&
          other.imageActionBackground == imageActionBackground &&
          other.imageActionBackgroundHover == imageActionBackgroundHover &&
          other.imageActionForeground == imageActionForeground &&
          listEquals(other.heatmapColors, heatmapColors);

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    scrimColor,
    drawerShadowColor,
    popupShadowColor,
    imageOverlayColor,
    imageActionBackground,
    imageActionBackgroundHover,
    imageActionForeground,
    Object.hashAll(heatmapColors),
  );
}

const List<Color> _lightHeatmapColors = [
  Color(0xFFF1F5F9),
  Color(0xFFDCFCE7),
  Color(0xFF86EFAC),
  Color(0xFF4ADE80),
  Color(0xFF16A34A),
];

const List<Color> _darkHeatmapColors = [
  Color(0xFF1E293B),
  Color(0xFF0B3B2E),
  Color(0xFF047857),
  Color(0xFF10B981),
  Color(0xFF6EE7B7),
];

/// Light-mode chrome tokens.
const AppChromeTheme appChromeTheme = AppChromeTheme(
  backgroundColor: Color(0xFFF9FAFB),
  scrimColor: Color(0x66000000),
  drawerShadowColor: Color(0x24000000),
  popupShadowColor: Color(0x1A000000),
  imageOverlayColor: Color(0x2E000000),
  imageActionBackground: Color(0x73000000),
  imageActionBackgroundHover: Color(0xA8000000),
  imageActionForeground: Color(0xFFFFFFFF),
  heatmapColors: _lightHeatmapColors,
);

/// Dark-mode chrome tokens.
const AppChromeTheme appDarkChromeTheme = AppChromeTheme(
  backgroundColor: Color(0xFF080D18),
  scrimColor: Color(0x8C000000),
  drawerShadowColor: Color(0x73000000),
  popupShadowColor: Color(0x59000000),
  imageOverlayColor: Color(0x59000000),
  imageActionBackground: Color(0x8C000000),
  imageActionBackgroundHover: Color(0xBF000000),
  imageActionForeground: Color(0xFFFFFFFF),
  heatmapColors: _darkHeatmapColors,
);

/// The light palette, matching the Slate scheme the app has always used.
const ColorScheme appLightColorScheme = ColorScheme(
  brightness: Brightness.light,
  background: Color(0xFFFFFFFF),
  foreground: Color(0xFF020817),
  card: Color(0xFFFFFFFF),
  cardForeground: Color(0xFF020817),
  popover: Color(0xFFFFFFFF),
  popoverForeground: Color(0xFF020817),
  primary: Color(0xFF0F172A),
  primaryForeground: Color(0xFFF8FAFC),
  secondary: Color(0xFFF1F5F9),
  secondaryForeground: Color(0xFF0F172A),
  muted: Color(0xFFF1F5F9),
  mutedForeground: Color(0xFF64748B),
  accent: Color(0xFFF1F5F9),
  accentForeground: Color(0xFF0F172A),
  destructive: Color(0xFFEF4444),
  destructiveForeground: Color(0xFFF8FAFC),
  border: Color(0xFFE2E8F0),
  input: Color(0xFFE2E8F0),
  ring: Color(0xFF020817),
  chart1: Color(0xFFE76E50),
  chart2: Color(0xFF2A9D90),
  chart3: Color(0xFF274754),
  chart4: Color(0xFFE8C468),
  chart5: Color(0xFFF4A462),
);

/// The dark palette, keeping the same slate character while giving cards,
/// borders and destructive actions enough contrast on dark surfaces.
const ColorScheme appDarkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  background: Color(0xFF0B1220),
  foreground: Color(0xFFE6EDF7),
  card: Color(0xFF0F172A),
  cardForeground: Color(0xFFE6EDF7),
  popover: Color(0xFF0F172A),
  popoverForeground: Color(0xFFE6EDF7),
  primary: Color(0xFFE6EDF7),
  primaryForeground: Color(0xFF0F172A),
  secondary: Color(0xFF1E293B),
  secondaryForeground: Color(0xFFE6EDF7),
  muted: Color(0xFF1E293B),
  mutedForeground: Color(0xFF94A3B8),
  accent: Color(0xFF1E293B),
  accentForeground: Color(0xFFF1F5F9),
  destructive: Color(0xFFEF4444),
  destructiveForeground: Color(0xFFF8FAFC),
  border: Color(0xFF263247),
  input: Color(0xFF263247),
  ring: Color(0xFF94A3B8),
  chart1: Color(0xFF60A5FA),
  chart2: Color(0xFF34D399),
  chart3: Color(0xFFFBBF24),
  chart4: Color(0xFFC084FC),
  chart5: Color(0xFFFB7185),
);

const String appFontFamily = 'MiSans';

const List<String> _fontFallback = [
  'Microsoft YaHei UI',
  'Microsoft YaHei',
  'PingFang SC',
  'Noto Sans CJK SC',
  'Segoe UI',
];

const TextStyle _appFontStyle = TextStyle(
  fontFamily: appFontFamily,
  fontFamilyFallback: _fontFallback,
);

/// Builds the shared typography. Every text style carries the bundled MiSans
/// face so that widgets which build their own [TextSpan]s instead of inheriting
/// the ambient [DefaultTextStyle] (such as the rich-text editor styles) still
/// render with the same typeface as the rest of the app.
Typography buildAppTypography() {
  const baseTypography = Typography.geist();
  TextStyle withAppFont(TextStyle style) => style.copyWith(
    fontFamily: appFontFamily,
    fontFamilyFallback: _fontFallback,
  );

  return Typography(
    sans: _appFontStyle,
    mono: _appFontStyle,
    xSmall: withAppFont(baseTypography.xSmall),
    small: withAppFont(baseTypography.small),
    base: withAppFont(baseTypography.base),
    large: withAppFont(baseTypography.large),
    xLarge: withAppFont(baseTypography.xLarge),
    x2Large: withAppFont(baseTypography.x2Large),
    x3Large: withAppFont(baseTypography.x3Large),
    x4Large: withAppFont(baseTypography.x4Large),
    x5Large: withAppFont(baseTypography.x5Large),
    x6Large: withAppFont(baseTypography.x6Large),
    x7Large: withAppFont(baseTypography.x7Large),
    x8Large: withAppFont(baseTypography.x8Large),
    x9Large: withAppFont(baseTypography.x9Large),
    thin: withAppFont(baseTypography.thin),
    light: withAppFont(baseTypography.light),
    extraLight: withAppFont(baseTypography.extraLight),
    normal: withAppFont(baseTypography.normal),
    medium: withAppFont(baseTypography.medium),
    semiBold: withAppFont(baseTypography.semiBold),
    bold: withAppFont(baseTypography.bold),
    extraBold: withAppFont(baseTypography.extraBold),
    black: withAppFont(baseTypography.black),
    italic: withAppFont(baseTypography.italic),
    h1: withAppFont(baseTypography.h1),
    h2: withAppFont(baseTypography.h2),
    h3: withAppFont(baseTypography.h3),
    h4: withAppFont(baseTypography.h4),
    p: withAppFont(baseTypography.p),
    blockQuote: withAppFont(baseTypography.blockQuote),
    inlineCode: withAppFont(baseTypography.inlineCode),
    lead: withAppFont(baseTypography.lead),
    textLarge: withAppFont(baseTypography.textLarge),
    textSmall: withAppFont(baseTypography.textSmall),
    textMuted: withAppFont(baseTypography.textMuted),
  );
}

/// Builds the shadcn_flutter theme for [brightness].
ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  return ThemeData(
    colorScheme: brightness == Brightness.dark
        ? appDarkColorScheme
        : appLightColorScheme,
    typography: buildAppTypography(),
  );
}

/// Installs the app's chrome tokens for the active brightness.
class AppThemeScope extends StatelessWidget {
  const AppThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ComponentTheme<AppChromeTheme>(
      data: dark ? appDarkChromeTheme : appChromeTheme,
      child: child,
    );
  }
}

/// How the sidebar activity widget is shown.
enum CalendarDisplayMode {
  /// Hide the sidebar calendar widget.
  off,

  /// Show the month calendar.
  calendar,

  /// Show the monthly note-activity heatmap.
  heatmap,
}

/// The persisted appearance preferences.
@immutable
class AppearancePreferences {
  const AppearancePreferences({
    this.themeMode = ThemeMode.light,
    this.calendarMode = CalendarDisplayMode.calendar,
    this.showDataPanel = true,
  });

  final ThemeMode themeMode;
  final CalendarDisplayMode calendarMode;
  final bool showDataPanel;

  AppearancePreferences copyWith({
    ThemeMode? themeMode,
    CalendarDisplayMode? calendarMode,
    bool? showDataPanel,
  }) {
    return AppearancePreferences(
      themeMode: themeMode ?? this.themeMode,
      calendarMode: calendarMode ?? this.calendarMode,
      showDataPanel: showDataPanel ?? this.showDataPanel,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppearancePreferences &&
          other.themeMode == themeMode &&
          other.calendarMode == calendarMode &&
          other.showDataPanel == showDataPanel;

  @override
  int get hashCode => Object.hash(themeMode, calendarMode, showDataPanel);
}

/// The user's appearance preference.
///
/// The selected [ThemeMode] drives both the light/dark [ThemeData] and the
/// platform-brightness branch of [ThemeMode.system]. [calendarMode] selects
/// what the sidebar shows above the notes list.
class AppThemeController extends ChangeNotifier {
  AppThemeController({
    ThemeMode initialMode = ThemeMode.light,
    CalendarDisplayMode initialCalendarMode = CalendarDisplayMode.calendar,
    bool initialShowDataPanel = true,
    this.store,
  }) : _mode = initialMode,
       _calendarMode = initialCalendarMode,
       _showDataPanel = initialShowDataPanel;

  final AppThemeStore? store;
  ThemeMode _mode;
  CalendarDisplayMode _calendarMode;
  bool _showDataPanel;

  ThemeMode get mode => _mode;

  CalendarDisplayMode get calendarMode => _calendarMode;

  bool get showDataPanel => _showDataPanel;

  /// Restores the stored preferences, if any exist.
  Future<void> load() async {
    final stored = await store?.load();
    if (stored == null) {
      return;
    }
    var changed = false;
    if (stored.themeMode != _mode) {
      _mode = stored.themeMode;
      changed = true;
    }
    if (stored.calendarMode != _calendarMode) {
      _calendarMode = stored.calendarMode;
      changed = true;
    }
    if (stored.showDataPanel != _showDataPanel) {
      _showDataPanel = stored.showDataPanel;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) {
      return;
    }
    _mode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setCalendarMode(CalendarDisplayMode mode) async {
    if (mode == _calendarMode) {
      return;
    }
    _calendarMode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setShowDataPanel(bool value) async {
    if (value == _showDataPanel) {
      return;
    }
    _showDataPanel = value;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    await store?.save(
      AppearancePreferences(
        themeMode: _mode,
        calendarMode: _calendarMode,
        showDataPanel: _showDataPanel,
      ),
    );
  }
}

/// Persists the appearance preference in a small file beside the notes store.
///
/// It is intentionally separate from the notes data so changing the theme or
/// calendar display can never touch the user's library.
class AppThemeStore {
  AppThemeStore(this.root);

  final Directory root;

  File get file => File(p.join(root.path, 'appearance.json'));

  Future<AppearancePreferences> load() async {
    var preferences = const AppearancePreferences();
    try {
      if (!await file.exists()) {
        return preferences;
      }
      final raw = jsonDecode(await file.readAsString());
      if (raw is Map) {
        for (final mode in ThemeMode.values) {
          if (mode.name == raw['themeMode']) {
            preferences = preferences.copyWith(themeMode: mode);
          }
        }
        for (final mode in CalendarDisplayMode.values) {
          if (mode.name == raw['calendarMode']) {
            preferences = preferences.copyWith(calendarMode: mode);
          }
        }
        if (raw['showDataPanel'] is bool) {
          preferences = preferences.copyWith(
            showDataPanel: raw['showDataPanel'] as bool,
          );
        }
      }
    } catch (_) {
      // A malformed or unreadable preference must never block startup.
    }
    return preferences;
  }

  Future<void> save(AppearancePreferences preferences) async {
    try {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        jsonEncode({
          'themeMode': preferences.themeMode.name,
          'calendarMode': preferences.calendarMode.name,
          'showDataPanel': preferences.showDataPanel,
        }),
      );
    } catch (_) {
      // Failing to remember the preference is harmless for this session.
    }
  }
}

/// Makes the [AppThemeController] available to the home subtree.
class AppAppearanceScope extends InheritedNotifier<AppThemeController> {
  const AppAppearanceScope({
    super.key,
    required AppThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppThemeController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppAppearanceScope>()
      ?.notifier;
}

/// Small, read-only shortcuts into the active theme.
extension AppThemeContext on BuildContext {
  ThemeData get shadTheme => Theme.of(this);

  ColorScheme get colors => shadTheme.colorScheme;

  AppChromeTheme get appChrome =>
      ComponentTheme.maybeOf<AppChromeTheme>(this) ??
      (shadTheme.brightness == Brightness.dark
          ? appDarkChromeTheme
          : appChromeTheme);

  Color get chromeColor => appChrome.backgroundColor;

  Color get scrimColor => appChrome.scrimColor;

  Color get drawerShadowColor => appChrome.drawerShadowColor;

  Color get popupShadowColor => appChrome.popupShadowColor;

  Color get imageOverlayColor => appChrome.imageOverlayColor;

  Color get imageActionBackground => appChrome.imageActionBackground;

  Color get imageActionBackgroundHover => appChrome.imageActionBackgroundHover;

  Color get imageActionForeground => appChrome.imageActionForeground;

  List<Color> get heatmapColors => appChrome.heatmapColors;

  TextStyle get subtitleStyle => shadTheme.typography.xSmall.copyWith(
    color: colors.mutedForeground,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  BorderRadius get radiusSm => BorderRadius.circular(shadTheme.radiusSm);

  BorderRadius get radiusMd => BorderRadius.circular(shadTheme.radiusMd);
}
