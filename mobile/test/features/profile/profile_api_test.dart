import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile_api.dart';

import '../../support/fake_http.dart';

/// Contract tests against `api/src/modules/user` (profile endpoints).
void main() {
  late FakeHttpAdapter adapter;
  late HttpProfileApi api;

  setUp(() {
    adapter = FakeHttpAdapter(
      (_) => jsonResponse({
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
      }),
    );
    api = HttpProfileApi(HttpClient(fakeDio(adapter)));
  });

  test('getByUserId reads the profile', () async {
    final profile = await api.getByUserId('u1');

    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/users/u1/profile');
    expect(profile.dateOfBirth, '1999-06-15');
  });

  test('update patches, sending cleared fields as null', () async {
    await api.update('u1', const UpdateUserProfileRequest(firstName: 'Anh'));

    final request = adapter.requests.single;
    expect(request.method, 'PATCH');
    expect(request.path, '/users/u1/profile');
    // Null clears the value in the backend, so it is sent.
    expect(request.data, {
      'firstName': 'Anh',
      'lastName': null,
      'displayName': null,
      'phone': null,
      'dateOfBirth': null,
      'gender': null,
    });
  });
}
