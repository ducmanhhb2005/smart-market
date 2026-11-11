import 'package:dio/dio.dart';
import 'package:smart_market/core/logging/app_logger.dart';

const _startedAtExtra = 'smart_market.started_at';

/// Logs one line per request: method, path, status and duration.
///
/// Headers, query values and bodies are never logged, so tokens, passwords
/// and OTP codes can't leak (SEC-2). Only added when `AppConfig.logHttp`.
class HttpLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startedAtExtra] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(response.requestOptions, '${response.statusCode}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(
      err.requestOptions,
      '${err.response?.statusCode ?? err.type.name} (error)',
    );
    handler.next(err);
  }

  void _log(RequestOptions options, String outcome) {
    final startedAt = options.extra[_startedAtExtra];
    final elapsed = startedAt is DateTime
        ? '${DateTime.now().difference(startedAt).inMilliseconds}ms'
        : '?';
    AppLogger.debug(
      '${options.method} ${options.uri.path} → $outcome in $elapsed',
      name: 'http',
    );
  }
}
