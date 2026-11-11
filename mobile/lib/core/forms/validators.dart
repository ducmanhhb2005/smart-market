import 'package:smart_market/core/forms/field_rules.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

/// A form field validator: an error message, or null when valid. Same shape
/// as Flutter's `FormFieldValidator<String>`.
typedef Validator = String? Function(String? value);

/// Client-side validators with localized messages (DOMAIN-5). They run
/// offline, before any request, and are for UX only (SEC-5).
///
/// ```dart
/// final v = Validators(AppLocalizations.of(context));
/// AppTextField(validator: v.all([v.required(l10n.authEmail), v.email()]));
/// ```
class Validators {
  const Validators(this._l10n);

  final AppLocalizations _l10n;

  /// Runs [validators] in order and returns the first error.
  Validator all(List<Validator> validators) {
    return (value) {
      for (final validator in validators) {
        final error = validator(value);
        if (error != null) return error;
      }
      return null;
    };
  }

  /// Non-blank. [field] is the field's label, used in the message.
  Validator required(String field) {
    return (value) => (value == null || value.trim().isEmpty)
        ? _l10n.validationRequired(field.toLowerCase())
        : null;
  }

  Validator maxLength(String field, int max) {
    return (value) => (value != null && value.length > max)
        ? _l10n.validationTooLong(field, max)
        : null;
  }

  /// Valid email when not empty (combine with [required]).
  Validator email() {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return null;
      if (text.length > FieldRules.emailMaxLength ||
          !FieldRules.emailPattern.hasMatch(text)) {
        return _l10n.validationEmail;
      }
      return null;
    };
  }

  /// Password length the backend accepts, when not empty.
  Validator password() {
    return (value) {
      final length = value?.length ?? 0;
      if (length == 0) return null;
      if (length < FieldRules.passwordMinLength ||
          length > FieldRules.passwordMaxLength) {
        return _l10n.validationPasswordLength(
          FieldRules.passwordMinLength,
          FieldRules.passwordMaxLength,
        );
      }
      return null;
    };
  }

  /// Same value as the password field, read when validating.
  Validator matches(String Function() other) {
    return (value) =>
        (value ?? '') == other() ? null : _l10n.validationPasswordMismatch;
  }

  /// Username format the backend accepts, when not empty.
  Validator username() {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return null;
      final valid =
          text.length >= FieldRules.usernameMinLength &&
          text.length <= FieldRules.usernameMaxLength &&
          FieldRules.usernamePattern.hasMatch(text);
      return valid
          ? null
          : _l10n.validationUsername(
              FieldRules.usernameMinLength,
              FieldRules.usernameMaxLength,
            );
    };
  }

  /// A number greater than 0 (quantities), when not empty. Accepts `,` as
  /// the decimal separator.
  Validator positiveNumber(String field) {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return null;
      final number = parseDecimal(text);
      return (number == null || number <= 0)
          ? _l10n.validationPositiveNumber(field)
          : null;
    };
  }
}

/// Parses `1.5` or `1,5`. Returns null when [text] isn't a finite number.
double? parseDecimal(String text) {
  final number = double.tryParse(text.trim().replaceAll(',', '.'));
  return (number == null || !number.isFinite) ? null : number;
}
