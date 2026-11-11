import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile.dart';

void main() {
  final user = UserResponse(
    id: 'user-1',
    email: 'minhanh@email.com',
    username: 'minhanh',
    status: 'active',
    emailVerified: true,
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );
  UserProfileResponse profile({
    String? firstName,
    String? lastName,
    String? displayName,
  }) => UserProfileResponse(
    userId: 'user-1',
    firstName: firstName,
    lastName: lastName,
    displayName: displayName,
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );

  group('profileNameOf', () {
    test('prefers the display name', () {
      expect(
        profileNameOf(user, profile(displayName: 'Mẹ', firstName: 'Lan')),
        'Mẹ',
      );
    });

    test('then "Họ Tên" in Vietnamese order', () {
      expect(
        profileNameOf(user, profile(firstName: 'Minh Anh', lastName: 'Nguyễn')),
        'Nguyễn Minh Anh',
      );
      expect(profileNameOf(user, profile(firstName: 'Anh')), 'Anh');
    });

    test('then the username, then the email', () {
      expect(profileNameOf(user, profile(displayName: '  ')), 'minhanh');
      expect(profileNameOf(user, null), 'minhanh');
      expect(profileNameOf(user.copyWith(username: null), null), 'minhanh');
      expect(
        profileNameOf(user.copyWith(username: null, email: 'bo@x.vn'), null),
        'bo',
      );
    });
  });

  test('initialsOf', () {
    expect(initialsOf('Minh Anh'), 'MA');
    expect(initialsOf('Nguyễn Minh Anh'), 'NA');
    expect(initialsOf('đức'), 'Đ');
    expect(initialsOf('minhanh'), 'M');
    expect(initialsOf('   '), '?');
  });

  group('date of birth', () {
    test('parses YYYY-MM-DD', () {
      expect(parseDateOfBirth('1999-06-15'), DateTime(1999, 6, 15));
      expect(
        parseDateOfBirth('1999-06-15T00:00:00.000Z'),
        DateTime(1999, 6, 15),
      );
    });

    test('rejects malformed and impossible dates', () {
      expect(parseDateOfBirth(null), isNull);
      expect(parseDateOfBirth('15/06/1999'), isNull);
      expect(parseDateOfBirth('2026-02-30'), isNull);
    });

    test('formats for the backend', () {
      expect(formatDateOfBirth(DateTime(1999, 6, 5)), '1999-06-05');
    });
  });

  test('buildProfileUpdate trims and turns blanks into null', () {
    final request = buildProfileUpdate(
      firstName: ' Minh Anh ',
      lastName: '',
      displayName: '  ',
      phone: '0901234567',
      dateOfBirth: DateTime(1999, 6, 15),
    );

    expect(
      request,
      const UpdateUserProfileRequest(
        firstName: 'Minh Anh',
        phone: '0901234567',
        dateOfBirth: '1999-06-15',
      ),
    );
    // Cleared fields are sent as null so the backend clears them.
    expect(request.toJson(), containsPair('lastName', null));
  });
}
