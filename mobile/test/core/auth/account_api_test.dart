import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/network/http_client.dart';

import '../../support/fake_http.dart';

/// Contract tests against `api/src/modules/{auth,user}` controllers.
void main() {
  late FakeHttpAdapter adapter;
  late HttpAccountApi api;

  setUp(() {
    adapter = FakeHttpAdapter((_) => jsonResponse({}));
    api = HttpAccountApi(HttpClient(fakeDio(adapter)));
  });

  test('me decodes UserResponseDto', () async {
    adapter.handler = (_) => jsonResponse({
      'id': 'u1',
      'email': 'minhanh@email.com',
      'username': null,
      'status': 'active',
      'emailVerified': false,
      'emailVerifiedAt': null,
      'lastLoginAt': '2026-11-11T02:00:00.000Z',
      'createdAt': '2026-11-01T02:00:00.000Z',
      'updatedAt': '2026-11-01T02:00:00.000Z',
    });

    final me = await api.getCurrentUser();

    expect(adapter.requests.single.path, '/users/me');
    expect(me.id, 'u1');
    expect(me.lastLoginAt, DateTime.utc(2026, 11, 11, 2));
  });

  test('logout accepts 204 without a body', () async {
    adapter.handler = (_) => jsonResponse(null, status: 204);

    await api.logout();

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/auth/logout');
  });
}
