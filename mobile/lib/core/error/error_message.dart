import 'package:flutter_riverpod/misc.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/state/active_group.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

/// The user-facing message for an error from a provider or a mutation
/// (STATE-8). Never show `error.toString()` to users.
///
/// [byCode] overrides the message for specific backend codes, for screens that
/// know better (`{ApiErrorCodes.conflict: l10n.errorAccountTaken}` on sign-up).
String errorMessageOf(
  Object error,
  AppLocalizations l10n, {
  Map<String, String> byCode = const {},
}) {
  final cause = rootCause(error);

  if (cause case ApiException(:final code?)) {
    if (byCode[code] case final message?) return message;
  }

  return switch (cause) {
    NetworkException() => l10n.errorNetwork,
    RequestTimeoutException() => l10n.errorTimeout,
    UnauthorizedException(code: ApiErrorCodes.invalidCredentials) =>
      l10n.errorInvalidCredentials,
    UnauthorizedException() => l10n.errorSessionExpired,
    ForbiddenException() => l10n.errorForbidden,
    NotFoundException() => l10n.errorNotFound,
    ConflictException() => l10n.errorConflict,
    BadRequestException() => l10n.errorBadRequest,
    ServerException() || UnexpectedStatusException() => l10n.errorServer,
    InvalidResponseException() => l10n.errorInvalidResponse,
    CancelledException() => l10n.errorCancelled,
    NoActiveGroupException() => l10n.errorNoActiveGroup,
    _ => l10n.errorUnknown,
  };
}

/// Unwraps the `ProviderException` Riverpod adds when a provider fails
/// because a provider it depends on failed.
Object rootCause(Object error) {
  var cause = error;
  while (cause is ProviderException) {
    cause = cause.exception;
  }
  return cause;
}
