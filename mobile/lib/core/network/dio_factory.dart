import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/http_log_interceptor.dart';

/// Wiring for core/auth and tests, kept out of the network barrel so
/// features can't build a dio of their own (HTTP-1).
///
/// The transport under every dio instance. Null (the default) uses dio's
/// own; tests override it with a fake adapter, so the real HTTP stack
/// (interceptors, refresh, API classes) runs without a network (TEST-7).
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

/// Creates the dio instance behind an `HttpClient`, with the base URL,
/// timeouts and (debug only) logging. Auth is added by the caller.
Dio createDio(AppConfig config, {HttpClientAdapter? adapter}) {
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
  if (adapter != null) dio.httpClientAdapter = adapter;
  if (config.logHttp) dio.interceptors.add(HttpLogInterceptor());
  return dio;
}
