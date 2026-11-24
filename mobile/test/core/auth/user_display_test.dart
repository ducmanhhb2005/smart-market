import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/user_display.dart';

void main() {
  test('canSignIn: only active accounts, like the backend', () {
    expect(canSignIn('active'), isTrue);
    for (final status in ['pending', 'pending verification', 'suspended']) {
      expect(canSignIn(status), isFalse, reason: status);
    }
  });

  test('shortNameOf: username, else the email before @', () {
    final user = UserResponse(
      id: 'u1',
      email: 'minhanh@email.com',
      username: '  ',
      status: 'active',
      emailVerified: true,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    expect(shortNameOf(user), 'minhanh');
    expect(shortNameOf(user.copyWith(username: 'Bố')), 'Bố');
  });

  test('initialsOf', () {
    expect(initialsOf('Minh Anh'), 'MA');
    expect(initialsOf('Nguyễn Minh Anh'), 'NA');
    expect(initialsOf('đức'), 'Đ');
    expect(initialsOf('minhanh'), 'M');
    expect(initialsOf('😀 vui'), '😀V');
    expect(initialsOf('   '), '?');
    expect(initialsOf(''), '?');
  });
}
