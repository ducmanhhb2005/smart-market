import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/demo_account.dart';
import 'package:smart_market/core/network/api_exception.dart';

/// In-memory stand-in for the backend auth module, shared by [FakeAuthApi]
/// and [FakeAccountApi]. Mirrors the real contract, including refresh token
/// rotation and reuse detection, so session handling can be exercised offline.
class FakeAuthBackend {
  FakeAuthBackend({
    this._latency = const Duration(milliseconds: 300),
    this.registerAsPending = false,
  });

  /// Create new accounts as `pending`, like the real backend until email
  /// verification exists: they can't sign in. Off by default so the fake
  /// sign-up flow can be clicked through.
  final bool registerAsPending;

  /// A backend with one account: `demo@smartmarket.vn` / `password123`.
  factory FakeAuthBackend.seeded({
    Duration latency = const Duration(milliseconds: 300),
  }) {
    return FakeAuthBackend(latency: latency)
      .._addUser(demoEmail, demoPassword, 'minhanh');
  }

  static const demoEmail = DemoAccount.email;
  static const demoPassword = DemoAccount.password;

  final Duration _latency;
  final Map<String, ({String password, UserResponse user})> _accounts = {};
  final Map<String, String> _accessTokens = {};
  final Map<String, String> _refreshTokens = {};
  final Set<String> _usedRefreshTokens = {};
  int _sequence = 0;

  Future<AuthTokenResponse> login(String email, String password) async {
    await _delay();
    final account = _accounts[email.toLowerCase()];
    if (account == null ||
        account.password != password ||
        account.user.status != 'active') {
      throw const UnauthorizedException(
        code: ApiErrorCodes.invalidCredentials,
        message: 'Invalid email or password',
      );
    }
    return _issueTokens(account.user.id);
  }

  Future<RegisterResponse> register(
    String email,
    String password,
    String? username,
  ) async {
    await _delay();
    // Same checks, order and code as RegisterUserUseCase: both conflicts are
    // `CONFLICT`, so the app can't tell which one it was.
    if (_accounts.containsKey(email.toLowerCase())) {
      throw const ConflictException(
        code: ApiErrorCodes.conflict,
        message: 'Email is already registered',
      );
    }
    final name = username?.trim();
    if (name != null &&
        name.isNotEmpty &&
        _accounts.values.any((account) => account.user.username == name)) {
      throw const ConflictException(
        code: ApiErrorCodes.conflict,
        message: 'Username is already taken',
      );
    }
    final user = _addUser(
      email,
      password,
      username,
      status: registerAsPending ? 'pending' : 'active',
    );
    return RegisterResponse(
      id: user.id,
      email: user.email,
      username: user.username,
      status: user.status,
      emailVerified: user.emailVerified,
      createdAt: user.createdAt,
    );
  }

  Future<AuthTokenResponse> refresh(String refreshToken) async {
    await _delay();
    if (_usedRefreshTokens.contains(refreshToken)) {
      // Reuse of a rotated token revokes the whole session, like the backend.
      _refreshTokens.clear();
      _accessTokens.clear();
      throw const UnauthorizedException(
        code: ApiErrorCodes.tokenReuseDetected,
        message: 'Session is no longer valid',
      );
    }
    final userId = _refreshTokens.remove(refreshToken);
    if (userId == null) {
      throw const UnauthorizedException(
        code: ApiErrorCodes.invalidRefreshToken,
        message: 'Invalid refresh token',
      );
    }
    _usedRefreshTokens.add(refreshToken);
    return _issueTokens(userId);
  }

  Future<UserResponse> me(String accessToken) async {
    await _delay();
    final userId = _accessTokens[accessToken];
    final account = _accounts.values
        .where((account) => account.user.id == userId)
        .firstOrNull;
    if (account == null) {
      throw const UnauthorizedException(
        code: ApiErrorCodes.unauthorized,
        message: 'Invalid access token',
      );
    }
    return account.user;
  }

  void logout(String accessToken) {
    final userId = _accessTokens.remove(accessToken);
    _refreshTokens.removeWhere((_, owner) => owner == userId);
  }

  /// Makes every access token invalid, as if they all expired.
  void expireAccessTokens() => _accessTokens.clear();

  AuthTokenResponse _issueTokens(String userId) {
    final n = ++_sequence;
    final accessToken = 'fake-access-$n';
    final refreshToken = 'fake-refresh-$n';
    _accessTokens[accessToken] = userId;
    _refreshTokens[refreshToken] = userId;
    return AuthTokenResponse(
      accessToken: accessToken,
      refreshToken: refreshToken,
      tokenType: 'Bearer',
      expiresIn: 900,
    );
  }

  UserResponse _addUser(
    String email,
    String password,
    String? username, {
    String status = 'active',
  }) {
    final now = DateTime.now().toUtc();
    final user = UserResponse(
      id: 'user-${_accounts.length + 1}',
      email: email.toLowerCase(),
      username: username,
      status: status,
      emailVerified: status == 'active',
      createdAt: now,
      updatedAt: now,
    );
    _accounts[user.email] = (password: password, user: user);
    return user;
  }

  Future<void> _delay() => Future<void>.delayed(_latency);
}
