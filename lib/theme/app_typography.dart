import 'package:shadcn_flutter/shadcn_flutter.dart';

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
