import 'package:flutter/widgets.dart';

/// Spacing scale from the Figma file (UI-2). Screens use [page] as side padding.
abstract final class AppSpacing {
  static const xxs = 4.0;

  /// Off-scale steps used inside small components (badge and nav item
  /// padding, the gap under a field label, pill padding).
  static const xxsPlus = 6.0;
  static const xs = 8.0;
  static const xsPlus = 10.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Horizontal padding of every screen.
  static const page = 24.0;

  static const pagePadding = EdgeInsets.symmetric(horizontal: page);
}

/// Corner radii from the Figma file.
abstract final class AppRadius {
  /// Buttons, inputs, icon tiles, back button.
  static const control = 14.0;

  /// Cards and list rows.
  static const card = 16.0;

  /// Hero (summary) cards.
  static const hero = 24.0;

  /// Pills and badges.
  static const pill = 999.0;

  static const controlBorder = BorderRadius.all(Radius.circular(control));
  static const cardBorder = BorderRadius.all(Radius.circular(card));
  static const heroBorder = BorderRadius.all(Radius.circular(hero));
  static const pillBorder = BorderRadius.all(Radius.circular(pill));
}

/// Fixed component sizes.
abstract final class AppSizes {
  /// Buttons and text fields.
  static const controlHeight = 54.0;

  /// Square icon tiles in list rows.
  static const iconTile = 52.0;

  /// Minimum tap target (UI-8).
  static const minTapTarget = 48.0;

  /// Avatar in headers (the account shortcut on Home).
  static const avatarSmall = 40.0;

  /// Large icon on shortcut cards.
  static const cardIcon = 30.0;

  /// Width / height of the two-column shortcut cards on Home.
  static const shortcutCardAspectRatio = 1.35;
}
