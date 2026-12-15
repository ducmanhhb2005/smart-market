import 'package:flutter/material.dart';

/// Color tokens for the mobile shopping and cooking interface.
///
/// Read them with `context.colors`. Feature code never uses `Color(0x...)` or
/// `Colors.*`. A new token is added to both [light] and [dark].
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.action,
    required this.onAction,
    required this.warning,
    required this.warningStrong,
    required this.warningSoft,
    required this.danger,
    required this.dangerStrong,
    required this.dangerSoft,
    required this.neutralSoft,
  });

  /// Page background.
  final Color background;

  /// Cards, inputs, sheets.
  final Color surface;

  /// Hairlines and dividers.
  final Color border;

  /// Titles and body text (#18352B).
  final Color textPrimary;

  /// Subtitles and meta lines (#718278).
  final Color textSecondary;

  /// Placeholders and disabled text.
  final Color textMuted;

  /// Brand green for summary cards and selected controls.
  final Color primary;
  final Color onPrimary;

  /// Green text on [primarySoft]: active tab, links (#0B805C).
  final Color primaryStrong;

  /// Selected pills, active tab, icon tiles (#E5F6EF).
  final Color primarySoft;

  /// The main action on a screen.
  final Color action;
  final Color onAction;

  /// "Expiring soon" (#F4A441).
  final Color warning;
  final Color warningStrong;
  final Color warningSoft;

  /// "Expired", destructive actions.
  final Color danger;
  final Color dangerStrong;
  final Color dangerSoft;

  /// Neutral badge background.
  final Color neutralSoft;

  static const light = AppColors(
    background: Color(0xFFF8F7F1),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE7EAE2),
    textPrimary: Color(0xFF15362B),
    textSecondary: Color(0xFF56685D),
    textMuted: Color(0xFF64766A),
    primary: Color(0xFF176447),
    onPrimary: Color(0xFFFFFFFF),
    primaryStrong: Color(0xFF175D43),
    primarySoft: Color(0xFFE5F2E8),
    action: Color(0xFFFF823D),
    onAction: Color(0xFF321607),
    warning: Color(0xFFF4A441),
    warningStrong: Color(0xFF894609),
    warningSoft: Color(0xFFFDF0E1),
    danger: Color(0xFFD64545),
    dangerStrong: Color(0xFFB42318),
    dangerSoft: Color(0xFFFDECEC),
    neutralSoft: Color(0xFFEEF2EF),
  );

  // Derived from the light palette.
  static const dark = AppColors(
    background: Color(0xFF101714),
    surface: Color(0xFF18221D),
    border: Color(0xFF26332D),
    textPrimary: Color(0xFFE6EFEA),
    textSecondary: Color(0xFF9AABA2),
    textMuted: Color(0xFF75847C),
    primary: Color(0xFF216648),
    onPrimary: Color(0xFFFFFFFF),
    primaryStrong: Color(0xFF5FD6AA),
    primarySoft: Color(0xFF173A2D),
    action: Color(0xFFFF9B5F),
    onAction: Color(0xFF321607),
    warning: Color(0xFFF4A441),
    warningStrong: Color(0xFFF4B868),
    warningSoft: Color(0xFF3A2A12),
    danger: Color(0xFFE5675F),
    dangerStrong: Color(0xFFF28B82),
    dangerSoft: Color(0xFF3A1A1A),
    neutralSoft: Color(0xFF222D28),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primary,
    Color? onPrimary,
    Color? primaryStrong,
    Color? primarySoft,
    Color? action,
    Color? onAction,
    Color? warning,
    Color? warningStrong,
    Color? warningSoft,
    Color? danger,
    Color? dangerStrong,
    Color? dangerSoft,
    Color? neutralSoft,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryStrong: primaryStrong ?? this.primaryStrong,
      primarySoft: primarySoft ?? this.primarySoft,
      action: action ?? this.action,
      onAction: onAction ?? this.onAction,
      warning: warning ?? this.warning,
      warningStrong: warningStrong ?? this.warningStrong,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerStrong: dangerStrong ?? this.dangerStrong,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      neutralSoft: neutralSoft ?? this.neutralSoft,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryStrong: mix(primaryStrong, other.primaryStrong),
      primarySoft: mix(primarySoft, other.primarySoft),
      action: mix(action, other.action),
      onAction: mix(onAction, other.onAction),
      warning: mix(warning, other.warning),
      warningStrong: mix(warningStrong, other.warningStrong),
      warningSoft: mix(warningSoft, other.warningSoft),
      danger: mix(danger, other.danger),
      dangerStrong: mix(dangerStrong, other.dangerStrong),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      neutralSoft: mix(neutralSoft, other.neutralSoft),
    );
  }
}

extension AppColorsContext on BuildContext {
  /// The app color tokens of the current theme.
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
