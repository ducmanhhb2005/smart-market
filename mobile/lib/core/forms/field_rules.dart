/// Field limits the backend enforces, mirrored for client-side validation
/// (DOMAIN-5). Keep in sync with the `class-validator` decorators in
/// `api/src/**/dto`.
abstract final class FieldRules {
  /// `@MaxLength(320)` on email.
  static const emailMaxLength = 320;

  /// `@MinLength(8) @MaxLength(128)` on password.
  static const passwordMinLength = 8;
  static const passwordMaxLength = 128;

  /// `@MinLength(3) @MaxLength(100) @Matches(/^[a-zA-Z0-9_.-]+$/)` on username.
  static const usernameMinLength = 3;
  static const usernameMaxLength = 100;
  static final usernamePattern = RegExp(r'^[a-zA-Z0-9_.-]+$');

  /// Practical email check; the backend's `@IsEmail()` has the final word.
  static final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
}
