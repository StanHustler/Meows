import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'app_palette.dart';
import 'app_typography.dart';
import 'chrome_theme.dart';

export 'app_palette.dart';
export 'app_typography.dart';
export 'appearance.dart';
export 'chrome_theme.dart';

/// Builds the shadcn_flutter theme for [brightness].
ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  return ThemeData(
    colorScheme: brightness == Brightness.dark
        ? appDarkColorScheme
        : appLightColorScheme,
    typography: buildAppTypography(),
  );
}

/// Small, read-only shortcuts into the active theme.
extension AppThemeContext on BuildContext {
  ThemeData get _shadTheme => Theme.of(this);

  ColorScheme get colors => _shadTheme.colorScheme;

  AppChromeTheme get _appChrome =>
      ComponentTheme.maybeOf<AppChromeTheme>(this) ??
      (_shadTheme.brightness == Brightness.dark
          ? appDarkChromeTheme
          : appChromeTheme);

  Color get chromeColor => _appChrome.backgroundColor;

  Color get scrimColor => _appChrome.scrimColor;

  Color get drawerShadowColor => _appChrome.drawerShadowColor;

  Color get popupShadowColor => _appChrome.popupShadowColor;

  Color get imageOverlayColor => _appChrome.imageOverlayColor;

  Color get imageActionBackground => _appChrome.imageActionBackground;

  Color get imageActionBackgroundHover => _appChrome.imageActionBackgroundHover;

  Color get imageActionForeground => _appChrome.imageActionForeground;

  List<Color> get heatmapColors => _appChrome.heatmapColors;

  TextStyle get subtitleStyle => _shadTheme.typography.xSmall.copyWith(
    color: colors.mutedForeground,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  BorderRadius get radiusSm => BorderRadius.circular(_shadTheme.radiusSm);

  BorderRadius get radiusMd => BorderRadius.circular(_shadTheme.radiusMd);
}
