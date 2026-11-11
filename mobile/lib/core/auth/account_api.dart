import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/core/network/json.dart';

/// Authenticated endpoints of the signed-in account: `GET /users/me` and
/// `POST /auth/logout`.
abstract interface class AccountApi {
  Future<UserResponse> getCurrentUser();

  /// Revokes the current session on the backend.
  Future<void> logout();
}

class HttpAccountApi implements AccountApi {
  HttpAccountApi(this._http);

  final HttpClient _http;

  @override
  Future<UserResponse> getCurrentUser() {
    return _http.get('/users/me', decode: jsonObject(UserResponse.fromJson));
  }

  @override
  Future<void> logout() {
    return _http.post('/auth/logout', decode: ignoreBody);
  }
}

/// In-memory [AccountApi] for `USE_FAKE_API=true` (HTTP-11). Identifies the
/// caller by the stored access token, like the real backend does.
class FakeAccountApi implements AccountApi {
  FakeAccountApi(this._backend, this._tokens);

  final FakeAuthBackend _backend;
  final TokenStorage _tokens;

  @override
  Future<UserResponse> getCurrentUser() async {
    return _backend.me(await _accessToken());
  }

  @override
  Future<void> logout() async {
    _backend.logout(await _accessToken());
  }

  Future<String> _accessToken() async {
    final tokens = await _tokens.read();
    if (tokens == null) {
      throw const UnauthorizedException(
        code: ApiErrorCodes.unauthorized,
        message: 'Authentication required',
      );
    }
    return tokens.accessToken;
  }
}
