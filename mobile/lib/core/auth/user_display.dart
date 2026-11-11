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
