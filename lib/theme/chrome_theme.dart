import 'package:flutter/foundation.dart' show listEquals;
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
