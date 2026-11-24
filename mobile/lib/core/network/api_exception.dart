/// Every error `HttpClient` throws (HTTP-5).
///
/// Handle a case with a pattern (`on NotFoundException`, `case ConflictException()`)
/// or by [code]; never by comparing raw status numbers. [message] comes from
/// the backend and isn't localized: show `errorMessageOf(...)` to users instead.
sealed class ApiException implements Exception {
  const ApiException({this.statusCode, this.code, this.message});

  /// HTTP status, when a response was received.
  final int? statusCode;

  /// Machine-readable code from the backend body, see [ApiErrorCodes].
  final String? code;

  /// Message from the backend body, or a technical description.
  final String? message;

  /// Whether retrying the same request may succeed (network, timeout, 5xx).
  bool get isRetryable => false;

  @override
  String toString() =>
      '$runtimeType(statusCode: $statusCode, code: $code, message: $message)';
}

/// 400 or 422: the request was rejected as invalid.
final class BadRequestException extends ApiException {
  const BadRequestException({
    super.statusCode = 400,
    super.code,
    super.message,
  });
}

/// 401: missing, expired or revoked credentials.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException({
    super.statusCode = 401,
    super.code,
    super.message,
  });
}

/// 403: authenticated, but not allowed.
final class ForbiddenException extends ApiException {
  const ForbiddenException({super.statusCode = 403, super.code, super.message});
}

/// 404: the resource doesn't exist (or isn't visible to this user).
final class NotFoundException extends ApiException {
  const NotFoundException({super.statusCode = 404, super.code, super.message});
}

/// 409: the request conflicts with the current state (duplicate email, ...).
final class ConflictException extends ApiException {
  const ConflictException({super.statusCode = 409, super.code, super.message});
}

/// 5xx: the server failed.
final class ServerException extends ApiException {
  const ServerException({super.statusCode = 500, super.code, super.message});

  @override
  bool get isRetryable => true;
}

/// Any other non-2xx status (429, 418, ...).
final class UnexpectedStatusException extends ApiException {
  const UnexpectedStatusException({
    required int super.statusCode,
    super.code,
    super.message,
  });
}

/// No response: offline, DNS failure, connection refused.
final class NetworkException extends ApiException {
  const NetworkException({super.message});

  @override
  bool get isRetryable => true;
}

/// The connection or the response took too long.
final class RequestTimeoutException extends ApiException {
  const RequestTimeoutException({super.message});

  @override
  bool get isRetryable => true;
}

/// The request was cancelled (screen left, provider disposed).
final class CancelledException extends ApiException {
  const CancelledException();
}

/// A 2xx response whose body doesn't match the expected DTO.
final class InvalidResponseException extends ApiException {
  const InvalidResponseException({super.statusCode, super.message});
}

/// Error codes the backend puts in `code` (see `api/src/**/errors`).
abstract final class ApiErrorCodes {
  static const unauthorized = 'UNAUTHORIZED';
  static const invalidCredentials = 'INVALID_CREDENTIALS';
  static const invalidAccessToken = 'INVALID_ACCESS_TOKEN';
  static const invalidRefreshToken = 'INVALID_REFRESH_TOKEN';
  static const tokenReuseDetected = 'TOKEN_REUSE_DETECTED';
  static const conflict = 'CONFLICT';
  static const forbidden = 'FORBIDDEN';
  static const userNotFound = 'USER_NOT_FOUND';
  static const userProfileNotFound = 'USER_PROFILE_NOT_FOUND';
  static const internalServerError = 'INTERNAL_SERVER_ERROR';
}
