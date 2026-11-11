import 'package:dio/dio.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/api_exception_mapper.dart';
import 'package:smart_market/core/network/json.dart';

/// `RequestOptions.extra` key: `true` for requests that must not carry the
/// access token nor trigger a token refresh (login, register, refresh).
const skipAuthExtra = 'smart_market.skip_auth';

/// The only HTTP client API classes use (HTTP-1).
///
/// Every method throws an [ApiException] on failure, and decodes the body with
/// `decode` (`jsonObject(Dto.fromJson)`, `Paginated.decoder(...)`,
/// `ignoreBody`). A decoder that throws becomes [InvalidResponseException].
class HttpClient {
  HttpClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
    bool authenticated = true,
  }) {
    return _send(
      'GET',
      path,
      decode: decode,
      params: params,
      cancelToken: cancelToken,
      authenticated: authenticated,
    );
  }

  Future<T> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    bool authenticated = true,
  }) {
    return _send(
      'POST',
      path,
      decode: decode,
      body: body,
      params: params,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      authenticated: authenticated,
    );
  }

  Future<T> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
  }) {
    return _send(
      'PUT',
      path,
      decode: decode,
      body: body,
      params: params,
      cancelToken: cancelToken,
    );
  }

  Future<T> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
  }) {
    return _send(
      'PATCH',
      path,
      decode: decode,
      body: body,
      params: params,
      cancelToken: cancelToken,
    );
  }

  Future<T> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
  }) {
    return _send(
      'DELETE',
      path,
      decode: decode,
      body: body,
      params: params,
      cancelToken: cancelToken,
    );
  }

  Future<T> _send<T>(
    String method,
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? params,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    bool authenticated = true,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: encodeQueryParams(params),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          method: method,
          extra: {skipAuthExtra: !authenticated},
        ),
      );
    } on DioException catch (error) {
      throw apiExceptionFromDio(error);
    }

    try {
      return decode(response.data);
    } on ApiException {
      rethrow;
    } on Object catch (error) {
      // Any decoder failure (FormatException, TypeError, CheckedFromJsonException)
      // is a contract mismatch, not a crash (NFR Reliability).
      throw InvalidResponseException(
        statusCode: response.statusCode,
        message: '$method $path: $error',
      );
    }
  }
}

/// Drops null values and encodes [DateTime]s as ISO 8601, so params can be a
/// `freezed` params class's `toJson()` (HTTP-4).
Map<String, Object?>? encodeQueryParams(Map<String, Object?>? params) {
  if (params == null) return null;
  return {
    for (final MapEntry(:key, :value) in params.entries)
      if (value != null)
        key: value is DateTime ? value.toUtc().toIso8601String() : value,
  };
}
