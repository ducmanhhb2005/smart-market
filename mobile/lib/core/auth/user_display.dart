import 'package:smart_market/core/auth/auth_dto.dart';

/// Whether an account [status] waits for email verification before it can
/// sign in (`UserStatus.PENDING` in the backend).
bool isPendingVerification(String status) => status == 'pending';

/// A short name for greetings when no profile name is known: the username,
/// else the part of the email before `@`.
String shortNameOf(UserResponse user) {
  final username = user.username?.trim();
  if (username != null && username.isNotEmpty) return username;
  return user.email.split('@').first;
}

/// Up to two initials: "Minh Anh" → "MA", "minhanh" → "M", "" → "?".
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  final letters = words.length == 1 ? [words.first] : [words.first, words.last];
  // First code point, so a precomposed "Đ" or an emoji stays whole.
  return letters
      .map((word) => String.fromCharCode(word.runes.first))
      .join()
      .toUpperCase();
}
