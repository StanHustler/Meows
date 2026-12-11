import 'package:flutter/material.dart';

abstract final class AppColors {
  static const canvas = Color(0xFFF6F3EE);
  static const sidebar = Color(0xFFEFEAE3);
  static const surface = Color(0xFFFFFDFA);
  static const surfaceMuted = Color(0xFFF3EEE7);
  static const ink = Color(0xFF27221E);
  static const inkSoft = Color(0xFF6E655C);
  static const inkFaint = Color(0xFF9C9186);
  static const border = Color(0xFFE5DDD3);
  static const borderStrong = Color(0xFFD8CEC2);
  static const accent = Color(0xFFC26643);
  static const accentStrong = Color(0xFFA95030);
  static const accentSoft = Color(0xFFF6E7DF);
  static const accentWash = Color(0xFFFBF2EC);
  static const success = Color(0xFF5F7A62);
  static const successSoft = Color(0xFFE9F0E7);
  static const danger = Color(0xFFB64B42);
  static const dangerSoft = Color(0xFFF9E9E7);
  static const codeBackground = Color(0xFFF1EAE2);
}

abstract final class AppRadii {
  static const small = BorderRadius.all(Radius.circular(8));
  static const medium = BorderRadius.all(Radius.circular(12));
  static const large = BorderRadius.all(Radius.circular(18));
  static const dialog = BorderRadius.all(Radius.circular(20));
}

const List<String> _fontFallback = [
  'Segoe UI',
  'Microsoft YaHei UI',
  'PingFang SC',
  'Noto Sans CJK SC',
  'Noto Sans SC',
];

ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    primaryContainer: AppColors.accentSoft,
    onPrimaryContainer: AppColors.accentStrong,
    secondary: AppColors.success,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.successSoft,
    onSecondaryContainer: AppColors.success,
    error: AppColors.danger,
    onError: Colors.white,
    errorContainer: AppColors.dangerSoft,
    onErrorContainer: AppColors.danger,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surfaceMuted,
    surfaceContainerHigh: AppColors.sidebar,
    surfaceContainerHighest: AppColors.border,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
    shadow: Color(0x1A2A211A),
    scrim: Color(0x66281F18),
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.surface,
    inversePrimary: AppColors.accentSoft,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    fontFamilyFallback: _fontFallback,
    visualDensity: VisualDensity.standard,
    splashFactory: InkRipple.splashFactory,
  );

  final textTheme = base.textTheme
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
      .copyWith(
        displaySmall: const TextStyle(
          fontSize: 32,
          height: 1.2,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.8,
        ),
        headlineMedium: const TextStyle(
          fontSize: 24,
          height: 1.28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
        ),
        headlineSmall: const TextStyle(
          fontSize: 20,
          height: 1.35,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleLarge: const TextStyle(
          fontSize: 17,
          height: 1.4,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        titleMedium: const TextStyle(
          fontSize: 15,
          height: 1.45,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: const TextStyle(
          fontSize: 13,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: const TextStyle(
          fontSize: 15,
          height: 1.62,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.05,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          height: 1.55,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: const TextStyle(
          fontSize: 12.5,
          height: 1.45,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: const TextStyle(
          fontSize: 13,
          height: 1.3,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: const TextStyle(
          fontSize: 12,
          height: 1.3,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: const TextStyle(
          fontSize: 11,
          height: 1.35,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.25,
        ),
      );

  return base.copyWith(
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    iconTheme: const IconThemeData(color: AppColors.inkSoft, size: 20),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.accent,
      selectionColor: AppColors.accent.withValues(alpha: 0.18),
      selectionHandleColor: AppColors.accent,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(7),
      ),
      textStyle: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 38)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.borderStrong.withValues(alpha: 0.45);
          }
          if (states.contains(WidgetState.hovered)) {
            return AppColors.accentStrong;
          }
          return AppColors.accent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.inkFaint;
          }
          return Colors.white;
        }),
        overlayColor: const WidgetStatePropertyAll(Color(0x12FFFFFF)),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadii.small),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 38)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        ),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        side: const WidgetStatePropertyAll(
          BorderSide(color: AppColors.borderStrong),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadii.small),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        ),
        foregroundColor: const WidgetStatePropertyAll(AppColors.inkSoft),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadii.small),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(34, 34)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const WidgetStatePropertyAll(EdgeInsets.all(7)),
        iconSize: const WidgetStatePropertyAll(19),
        foregroundColor: const WidgetStatePropertyAll(AppColors.inkSoft),
        overlayColor: WidgetStatePropertyAll(
          AppColors.ink.withValues(alpha: 0.055),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadii.small),
        ),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surface,
      elevation: 8,
      shadowColor: Color(0x262A211A),
      surfaceTintColor: Colors.transparent,
      menuPadding: EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.medium,
        side: BorderSide(color: AppColors.border),
      ),
      textStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 20,
      shadowColor: const Color(0x332A211A),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.dialog),
      insetPadding: const EdgeInsets.all(28),
      titleTextStyle: textTheme.headlineSmall,
      contentTextStyle: textTheme.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        height: 1.4,
      ),
      actionTextColor: AppColors.accentSoft,
      elevation: 4,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.small),
      insetPadding: const EdgeInsets.all(20),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(8),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.dragged) ||
            states.contains(WidgetState.hovered)) {
          return AppColors.inkFaint.withValues(alpha: 0.7);
        }
        return AppColors.inkFaint.withValues(alpha: 0.42);
      }),
      trackColor: const WidgetStatePropertyAll(Colors.transparent),
      crossAxisMargin: 3,
      mainAxisMargin: 4,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.border,
    ),
  );
}
