import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/network/network.dart';

class AccountSecurityApi {
  const AccountSecurityApi(this._http);

  final HttpClient _http;

  Future<void> send(String email, {required bool reset}) => _http.post(
    '/auth/code',
    body: {'email': email, 'purpose': reset ? 'reset' : 'verify'},
    authenticated: false,
    decode: ignoreBody,
  );

  Future<void> confirm(String email, String code, {String? password}) =>
      _http.post(
        password == null ? '/auth/verify-email' : '/auth/reset-password',
        body: {'email': email, 'code': code, 'password': ?password},
        authenticated: false,
        decode: ignoreBody,
      );

  Future<void> change(String current, String password) => _http.post(
    '/auth/change-password',
    body: {'currentPassword': current, 'password': password},
    decode: ignoreBody,
  );
}

final accountSecurityApiProvider = Provider<AccountSecurityApi>(
  (ref) => AccountSecurityApi(ref.watch(httpClientProvider)),
);
