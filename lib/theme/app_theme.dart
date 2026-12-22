import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Theme-backed color tokens for the custom window chrome (title bar and
/// sidebar). Provided to the subtree through [ComponentTheme].
@immutable
class AppChromeTheme extends ComponentThemeData {
  const AppChromeTheme({required this.backgroundColor});

  final Color backgroundColor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppChromeTheme && other.backgroundColor == backgroundColor;

  @override
  int get hashCode => backgroundColor.hashCode;
}

const AppChromeTheme appChromeTheme = AppChromeTheme(
  backgroundColor: Color(0xFFF9FAFB),
);

const String appFontFamily = 'MiSans';

const List<String> _fontFallback = [
  'Microsoft YaHei UI',
  'Microsoft YaHei',
  'PingFang SC',
  'Noto Sans CJK SC',
  'Segoe UI',
];

/// Builds the shadcn_flutter theme with the bundled MiSans default font.
ThemeData buildAppTheme() {
  const baseTypography = Typography.geist();
  return ThemeData(
    typography: baseTypography.copyWith(
      sans: () => const TextStyle(
        fontFamily: appFontFamily,
        fontFamilyFallback: _fontFallback,
      ),
    ),
  );
}

/// Installs the application's component theme tokens.
class AppThemeScope extends StatelessWidget {
  const AppThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ComponentTheme<AppChromeTheme>(data: appChromeTheme, child: child);
  }
}

/// Small, read-only shortcuts into the active shadcn_flutter theme.
extension AppThemeContext on BuildContext {
  ThemeData get shadTheme => Theme.of(this);

  ColorScheme get colors => shadTheme.colorScheme;

  Color get chromeColor =>
      (ComponentTheme.maybeOf<AppChromeTheme>(this) ?? appChromeTheme)
          .backgroundColor;

  TextStyle get subtitleStyle => shadTheme.typography.xSmall.copyWith(
    color: colors.mutedForeground,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  BorderRadius get radiusSm => BorderRadius.circular(shadTheme.radiusSm);

  BorderRadius get radiusMd => BorderRadius.circular(shadTheme.radiusMd);
}
