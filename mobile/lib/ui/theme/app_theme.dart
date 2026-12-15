import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// The app's [ThemeData], built from [AppColors] and the Figma type scale.
abstract final class AppTheme {
  static const fontFamily = 'Inter';

  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors colors, Brightness brightness) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          secondary: colors.primaryStrong,
          surface: colors.surface,
          onSurface: colors.textPrimary,
          onSurfaceVariant: colors.textSecondary,
          error: colors.danger,
          outline: colors.border,
          outlineVariant: colors.border,
        );
    final textTheme = _textTheme(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: colors.background,
      extensions: [colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md + 1,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide(color: colors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide(color: colors.danger, width: 1.5),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: colors.dangerStrong),
        suffixIconColor: colors.textSecondary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primaryStrong,
        linearTrackColor: colors.border,
        linearMinHeight: 5,
        borderRadius: AppRadius.pillBorder,
      ),
      dividerTheme: DividerThemeData(color: colors.border, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.background,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlBorder,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardBorder),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primaryStrong,
          textStyle: textTheme.labelMedium,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surface,
        headerBackgroundColor: colors.primary,
        headerForegroundColor: colors.onPrimary,
      ),
    );
  }

  static TextTheme _textTheme(AppColors colors) {
    TextStyle style(
      double size,
      FontWeight weight,
      Color color, {
      double? height,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    final primary = colors.textPrimary;
    final secondary = colors.textSecondary;
    return TextTheme(
      // "Xin chào, Minh Anh"
      displaySmall: style(28, FontWeight.w700, primary, height: 1.25),
      // Screen titles: "Tủ lạnh của tôi"
      headlineSmall: style(24, FontWeight.w700, primary, height: 1.3),
      // Section titles: "Tính năng chính"
      titleLarge: style(20, FontWeight.w700, primary, height: 1.3),
      // Card titles: "Rau cải"
      titleMedium: style(16, FontWeight.w700, primary, height: 1.35),
      titleSmall: style(15, FontWeight.w600, primary, height: 1.35),
      bodyLarge: style(16, FontWeight.w400, primary, height: 1.45),
      bodyMedium: style(15, FontWeight.w400, primary, height: 1.45),
      // Meta lines: "1 kg · Minh Anh"
      bodySmall: style(13, FontWeight.w400, secondary, height: 1.4),
      // Buttons
      labelLarge: style(16, FontWeight.w700, primary),
      // Field labels, pills
      labelMedium: style(14, FontWeight.w600, primary),
      // Tab labels, badges
      labelSmall: style(12, FontWeight.w600, secondary),
    );
  }
}
