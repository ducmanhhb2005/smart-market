import 'package:smart_market/core/auth/auth_dto.dart';

/// A short name for greetings when no profile name is known: the username,
/// else the part of the email before `@`.
String shortNameOf(UserResponse user) {
  final username = user.username?.trim();
  if (username != null && username.isNotEmpty) return username;
  return user.email.split('@').first;
}
