import 'package:dio/dio.dart';
import 'package:smart_market/core/network/api_exception.dart';

/// Turns a dio error into the matching [ApiException]. Only `core/network`
/// and `core/auth` call this (HTTP-5).
ApiException apiExceptionFromDio(DioException error) {
  if (error.error case final ApiException apiException) return apiException;

  return switch (error.type) {
    DioExceptionType.cancel => const CancelledException(),
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => RequestTimeoutException(
      message: error.message,
    ),
    DioExceptionType.badResponse => apiExceptionFromResponse(
      error.response?.statusCode ?? 0,
      error.response?.data,
    ),
    DioExceptionType.connectionError ||
    DioExceptionType.badCertificate ||
    DioExceptionType.unknown => NetworkException(message: error.message),
  };
}

/// Builds the [ApiException] for a non-2xx [statusCode] from the backend
/// error body `{statusCode, code, message, timestamp}`.
ApiException apiExceptionFromResponse(int statusCode, Object? body) {
  final (code, message) = _parseErrorBody(body);

  return switch (statusCode) {
    400 || 422 => BadRequestException(
      statusCode: statusCode,
      code: code,
      message: message,
    ),
    401 => UnauthorizedException(code: code, message: message),
    403 => ForbiddenException(code: code, message: message),
    404 => NotFoundException(code: code, message: message),
    409 => ConflictException(code: code, message: message),
    >= 500 && < 600 => ServerException(
      statusCode: statusCode,
      code: code,
      message: message,
    ),
    _ => UnexpectedStatusException(
      statusCode: statusCode,
      code: code,
      message: message,
    ),
  };
}

(String?, String?) _parseErrorBody(Object? body) {
  if (body is! Map<String, dynamic>) return (null, null);

  final code = body['code'];
  final message = switch (body['message']) {
    final String text => text,
    // NestJS validation errors send a list of messages.
    final List<Object?> lines => lines.whereType<String>().join('\n'),
    _ => null,
  };
  return (code is String ? code : null, message);
}
