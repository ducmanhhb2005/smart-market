import 'package:dio/dio.dart';
import 'package:smart_market/core/auth/token_refresher.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/http_client.dart';

const _retriedExtra = 'smart_market.auth_retried';
const _bearerPrefix = 'Bearer ';

/// Adds the access token to requests and, on a 401, refreshes the tokens once
/// and replays the request (SEC-3). The only code that touches the
/// `Authorization` header.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._storage,
    required this._refresher,
    required this._dio,
  });

  final TokenStorage _storage;
  final TokenRefresher _refresher;

  /// The dio this interceptor belongs to, used to replay requests.
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_skipsAuth(options)) return handler.next(options);

    final tokens = await _storage.read();
    if (tokens != null) {
      options.headers['Authorization'] = '$_bearerPrefix${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final sentToken = _sentAccessToken(options);
    final shouldRefresh =
        err.response?.statusCode == 401 &&
        !_skipsAuth(options) &&
        options.extra[_retriedExtra] != true &&
        sentToken != null;
    if (!shouldRefresh) return handler.next(err);

    try {
      final tokens = await _refresher.refresh(staleAccessToken: sentToken);
      // The request's session is over (expired, or replaced by another
      // sign-in): let the 401 through instead of replaying it.
      if (tokens == null) return handler.next(err);

      final data = options.data;
      final replay = options.copyWith(
        data: data is FormData ? data.clone() : data,
        headers: {
          ...options.headers,
          'Authorization': '$_bearerPrefix${tokens.accessToken}',
        },
        extra: {...options.extra, _retriedExtra: true},
      );
      handler.resolve(await _dio.fetch<dynamic>(replay));
    } on DioException catch (replayError) {
      handler.next(replayError);
    } on ApiException catch (refreshError) {
      handler.next(
        DioException(
          requestOptions: options,
          error: refreshError,
          type: DioExceptionType.unknown,
        ),
      );
    } on Object {
      // Anything else (e.g. the keystore refusing the rotated tokens) must
      // not escape the interceptor: fail the request with its original 401.
      handler.next(err);
    }
  }

  bool _skipsAuth(RequestOptions options) =>
      options.extra[skipAuthExtra] == true;

  String? _sentAccessToken(RequestOptions options) {
    final header = options.headers['Authorization'];
    if (header is String && header.startsWith(_bearerPrefix)) {
      return header.substring(_bearerPrefix.length);
    }
    return null;
  }
}
