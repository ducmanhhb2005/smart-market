import 'package:smart_market/core/auth/auth_dto.dart';

/// Whether an account with [status] may sign in. The backend refuses every
/// status but `active` (`UserStatus.ACTIVE`): a new account is `pending`
/// (or `pending verification`) until its email is verified.
bool canSignIn(String status) => status == 'active';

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
