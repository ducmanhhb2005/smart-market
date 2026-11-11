import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth_interceptor.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/dio_factory.dart';
import 'package:smart_market/core/network/http_client.dart';

/// The authenticated [HttpClient] every API class receives (HTTP-2).
final httpClientProvider = Provider<HttpClient>((ref) {
  final dio = createDio(
    ref.watch(appConfigProvider),
    adapter: ref.watch(httpAdapterProvider),
  );
  // First, so the logger and other interceptors see the final headers.
  dio.interceptors.insert(
    0,
    AuthInterceptor(
      storage: ref.watch(tokenStorageProvider),
      refresher: ref.watch(tokenRefresherProvider),
      dio: dio,
    ),
  );
  ref.onDispose(dio.close);
  return HttpClient(dio);
});
