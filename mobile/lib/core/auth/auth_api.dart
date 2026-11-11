import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/core/network/json.dart';

/// Unauthenticated auth endpoints: `/auth/login`, `/auth/register`,
/// `/auth/refresh`. They go through a client without the auth interceptor.
abstract interface class AuthApi {
  Future<AuthTokenResponse> login(LoginRequest dto);

  Future<RegisterResponse> register(RegisterRequest dto);

  /// Rotates the refresh token: the response's `refreshToken` replaces the old one.
  Future<AuthTokenResponse> refresh(RefreshRequest dto);
}

class HttpAuthApi implements AuthApi {
  HttpAuthApi(this._http);

  final HttpClient _http;

  @override
  Future<AuthTokenResponse> login(LoginRequest dto) {
    return _http.post(
      '/auth/login',
      body: dto.toJson(),
      decode: jsonObject(AuthTokenResponse.fromJson),
      authenticated: false,
    );
  }

  @override
  Future<RegisterResponse> register(RegisterRequest dto) {
    return _http.post(
      '/auth/register',
      body: dto.toJson(),
      decode: jsonObject(RegisterResponse.fromJson),
      authenticated: false,
    );
  }

  @override
  Future<AuthTokenResponse> refresh(RefreshRequest dto) {
    return _http.post(
      '/auth/refresh',
      body: dto.toJson(),
      decode: jsonObject(AuthTokenResponse.fromJson),
      authenticated: false,
    );
  }
}

/// In-memory [AuthApi] for `USE_FAKE_API=true` (HTTP-11).
class FakeAuthApi implements AuthApi {
  FakeAuthApi(this._backend);

  final FakeAuthBackend _backend;

  @override
  Future<AuthTokenResponse> login(LoginRequest dto) =>
      _backend.login(dto.email, dto.password);

  @override
  Future<RegisterResponse> register(RegisterRequest dto) =>
      _backend.register(dto.email, dto.password, dto.username);

  @override
  Future<AuthTokenResponse> refresh(RefreshRequest dto) =>
      _backend.refresh(dto.refreshToken);
}
