import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth_api.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile_api.dart';

import '../../support/fake_http.dart';

/// Contract tests: paths, methods, bodies and response shapes match the
/// NestJS controllers in `api/src/modules/{auth,user}`.
void main() {
  late FakeHttpAdapter adapter;
  late HttpClient client;

  setUp(() {
    adapter = FakeHttpAdapter((_) => jsonResponse({}));
    client = HttpClient(fakeDio(adapter));
  });

  const tokens = {
    'accessToken': 'a',
    'refreshToken': 'r',
    'tokenType': 'Bearer',
    'expiresIn': 900,
  };
  const user = {
    'id': 'u1',
    'email': 'minhanh@email.com',
    'username': null,
    'status': 'active',
    'emailVerified': false,
    'emailVerifiedAt': null,
    'lastLoginAt': '2026-11-11T02:00:00.000Z',
    'createdAt': '2026-11-01T02:00:00.000Z',
    'updatedAt': '2026-11-01T02:00:00.000Z',
  };

  test('login posts only email and password, unauthenticated', () async {
    adapter.handler = (_) => jsonResponse(tokens);

    final response = await HttpAuthApi(client)
        .login(const LoginRequest(email: 'a@b.vn', password: 'password123'));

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

    await HttpAuthApi(
      client,
    ).register(const RegisterRequest(email: 'a@b.vn', password: 'password123'));

    expect(adapter.requests.single.data, {
      'email': 'a@b.vn',
      'password': 'password123',
    });
  });

  test('refresh posts the refresh token', () async {
    adapter.handler = (_) => jsonResponse(tokens);

    await HttpAuthApi(client).refresh(const RefreshRequest(refreshToken: 'r0'));

    expect(adapter.requests.single.path, '/auth/refresh');
    expect(adapter.requests.single.data, {'refreshToken': 'r0'});
  });

  test('me decodes UserResponseDto', () async {
    adapter.handler = (_) => jsonResponse(user);

    final me = await HttpAccountApi(client).me();

    expect(adapter.requests.single.path, '/users/me');
    expect(me.id, 'u1');
    expect(me.lastLoginAt, DateTime.utc(2026, 11, 11, 2));
  });

  test('logout accepts 204 without a body', () async {
    adapter.handler = (_) => jsonResponse(null, status: 204);

    await HttpAccountApi(client).logout();

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/auth/logout');
  });

  test('profile get and patch', () async {
    adapter.handler = (_) => jsonResponse({
      'userId': 'u1',
      'firstName': 'Anh',
      'lastName': null,
      'displayName': null,
      'avatarUrl': null,
      'phone': null,
      'timezone': null,
      'locale': null,
      'dateOfBirth': '1999-06-15',
      'createdAt': '2026-11-01T02:00:00.000Z',
      'updatedAt': '2026-11-01T02:00:00.000Z',
    });
    final api = HttpProfileApi(client);

    final profile = await api.getByUserId('u1');
    await api.update('u1', const UpdateUserProfileRequest(firstName: 'Anh'));

    expect(profile.dateOfBirth, '1999-06-15');
    expect(adapter.requests.first.path, '/users/u1/profile');
    expect(adapter.requests.last.method, 'PATCH');
    // Cleared fields are sent as null so the backend clears them.
    expect(adapter.requests.last.data, {
      'firstName': 'Anh',
      'lastName': null,
      'displayName': null,
      'phone': null,
      'dateOfBirth': null,
    });
  });
}
