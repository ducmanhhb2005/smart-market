import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/user_display.dart';
import 'package:smart_market/features/profile/dto.dart';

// Profile display rules (DOMAIN-1). Pure functions over the DTOs.

/// Backend profile field limits (`@MaxLength` in update-user-profile.dto.ts).
abstract final class ProfileRules {
  static const nameMaxLength = 100;
  static const phoneMaxLength = 30;
}

/// The name to show for a user: the display name, else "Họ Tên"
/// (Vietnamese order: last name first), else the username or email.
String profileNameOf(UserResponse user, UserProfileResponse? profile) {
  final displayName = _clean(profile?.displayName);
  if (displayName != null) return displayName;

  final fullName = [
    _clean(profile?.lastName),
    _clean(profile?.firstName),
  ].nonNulls.join(' ');
  if (fullName.isNotEmpty) return fullName;

  return shortNameOf(user);
}

/// Up to two initials: "Minh Anh" → "MA", "minhanh" → "M".
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  final letters = words.length == 1 ? [words.first] : [words.first, words.last];
  // First code point, so a precomposed "Đ" stays whole.
  return letters
      .map((word) => String.fromCharCode(word.runes.first))
      .join()
      .toUpperCase();
}

/// Parses the backend's `YYYY-MM-DD`, or null when absent or malformed.
DateTime? parseDateOfBirth(String? value) {
  if (value == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value);
  if (match == null) return null;
  final [year, month, day] = [
    for (var group = 1; group <= 3; group++) int.parse(match.group(group)!),
  ];
  final date = DateTime(year, month, day);
  // Reject overflowed dates such as 2026-02-30.
  return (date.year == year && date.month == month && date.day == day)
      ? date
      : null;
}

/// Formats [date] as the backend's `YYYY-MM-DD`.
String formatDateOfBirth(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-${two(date.day)}';
}

/// The request for the edit form's values: blank fields become null, so the
/// backend clears them.
UpdateUserProfileRequest buildProfileUpdate({
  required String firstName,
  required String lastName,
  required String displayName,
  required String phone,
  required DateTime? dateOfBirth,
}) {
  return UpdateUserProfileRequest(
    firstName: _clean(firstName),
    lastName: _clean(lastName),
    displayName: _clean(displayName),
    phone: _clean(phone),
    dateOfBirth: dateOfBirth == null ? null : formatDateOfBirth(dateOfBirth),
  );
}

String? _clean(String? value) {
  final trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
