import 'package:dio/dio.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/http_log_interceptor.dart';

/// Creates the dio instance behind an `HttpClient`, with the base URL,
/// timeouts and (debug only) logging. Auth is added by the caller.
Dio createDio(AppConfig config) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  if (config.logHttp) dio.interceptors.add(HttpLogInterceptor());
  return dio;
}
