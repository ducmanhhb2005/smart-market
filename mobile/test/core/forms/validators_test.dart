import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/forms/validators.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;
  late Validators v;

  setUpAll(() async {
    l10n = await loadL10n();
    v = Validators(l10n);
  });

  test('required rejects blank values', () {
    final validator = v.required('Email');

    expect(validator(null), l10n.validationRequired('Email'));
    expect(validator('   '), isNotNull);
    expect(validator('a'), isNull);
  });

  test('email', () {
    final validator = v.email();

    expect(validator(''), isNull, reason: 'empty is left to required()');
    expect(validator('minhanh@email.com'), isNull);
    expect(validator(' minhanh@email.com '), isNull);
    expect(validator('minhanh@'), l10n.validationEmail);
    expect(validator('minh anh@email.com'), l10n.validationEmail);
    expect(validator('${'a' * 315}@x.com'), l10n.validationEmail);
  });

  test('password length matches the backend (8–128)', () {
    final validator = v.password();

    expect(validator('1234567'), isNotNull);
    expect(validator('12345678'), isNull);
    expect(validator('a' * 128), isNull);
    expect(validator('a' * 129), isNotNull);
  });

  test('username matches the backend pattern and length', () {
    final validator = v.username();

    expect(validator(''), isNull);
    expect(validator('minh.anh_99-x'), isNull);
    expect(validator('ma'), isNotNull);
    expect(validator('minh anh'), isNotNull);
    expect(validator('minhánh'), isNotNull);
    expect(validator('a' * 101), isNotNull);
  });

  test('matches compares with the other field at validation time', () {
    var password = 'secret-1';
    final validator = v.matches(() => password);

    expect(validator('secret-1'), isNull);
    password = 'secret-2';
    expect(validator('secret-1'), l10n.validationPasswordMismatch);
  });

  test('positiveNumber accepts both decimal separators', () {
    final validator = v.positiveNumber('Số lượng');

    expect(validator('2'), isNull);
    expect(validator('0,5'), isNull);
    expect(validator('1.25'), isNull);
    expect(validator('0'), isNotNull);
    expect(validator('-1'), isNotNull);
    expect(validator('abc'), isNotNull);
    expect(validator('Infinity'), isNotNull);
  });

  test('all returns the first error', () {
    final validator = v.all([v.required('Email'), v.email()]);

    expect(validator(''), l10n.validationRequired('Email'));
    expect(validator('x'), l10n.validationEmail);
  });

  test('maxLength', () {
    expect(v.maxLength('Tên', 3)('abcd'), l10n.validationTooLong('Tên', 3));
    expect(v.maxLength('Tên', 3)('abc'), isNull);
  });
}
