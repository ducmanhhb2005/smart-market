import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_api.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/network/http_client.dart';

import '../../support/fake_http.dart';

/// Contract tests: paths, methods, bodies and response shapes match the
/// NestJS controller in `api/src/modules/auth`.
void main() {
  late FakeHttpAdapter adapter;
  late HttpAuthApi api;

  setUp(() {
    adapter = FakeHttpAdapter((_) => jsonResponse({}));
    api = HttpAuthApi(HttpClient(fakeDio(adapter)));
  });

  const tokens = {
    'accessToken': 'a',
    'refreshToken': 'r',
    'tokenType': 'Bearer',
    'expiresIn': 900,
  };

  test('login posts only email and password, unauthenticated', () async {
    adapter.handler = (_) => jsonResponse(tokens);

    final response = await api.login(
      const LoginRequest(email: 'a@b.vn', password: 'password123'),
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/auth/login');
    expect(request.data, {'email': 'a@b.vn', 'password': 'password123'});
    expect(request.extra[skipAuthExtra], isTrue);
    expect(response.refreshToken, 'r');
  });

  test('register omits a missing username (forbidNonWhitelisted)', () async {
    adapter.handler = (_) => jsonResponse({
      'id': 'u1',
      'email': 'a@b.vn',
      'username': null,
      'status': 'pending',
      'emailVerified': false,
      'createdAt': '2026-11-01T02:00:00.000Z',
    }, status: 201);

    final account = await api.register(
      const RegisterRequest(email: 'a@b.vn', password: 'password123'),
    );

    expect(adapter.requests.single.data, {
      'email': 'a@b.vn',
      'password': 'password123',
    });
    expect(account.status, 'pending');
  });

  test('refresh posts the refresh token', () async {
    adapter.handler = (_) => jsonResponse(tokens);

    await api.refresh(const RefreshRequest(refreshToken: 'r0'));

    expect(adapter.requests.single.path, '/auth/refresh');
    expect(adapter.requests.single.data, {'refreshToken': 'r0'});
    expect(adapter.requests.single.extra[skipAuthExtra], isTrue);
  });
}
