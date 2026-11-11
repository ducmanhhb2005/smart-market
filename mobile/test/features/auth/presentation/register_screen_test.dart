import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/features/auth/presentation/register_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

class _MockAccountApi extends Mock implements AccountApi {}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  Future<void> fillForm(
    WidgetTester tester, {
    String email = 'new@family.vn',
    String password = 'password123',
    String? confirm,
  }) async {
    await tester.enterText(fieldLabelled(l10n.authEmail), email);
    await tester.enterText(fieldLabelled(l10n.authPassword), password);
    await tester.enterText(
      fieldLabelled(l10n.authConfirmPassword),
      confirm ?? password,
    );
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, l10n.authRegister);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('a pending account is told to verify, then sent to login', (
    tester,
  ) async {
    await pumpApp(
      tester,
      authBackend: FakeAuthBackend(
        latency: Duration.zero,
        registerAsPending: true,
      ),
      location: AppRoutes.register,
    );

    await fillForm(tester);
    await submit(tester);

    expect(find.text(l10n.authRegisteredPending), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('created, but signing in failed (offline): sent to login to '
      'sign in, not told to register again', (tester) async {
    final account = _MockAccountApi();
    when(account.getCurrentUser)
        .thenAnswer((_) async => throw const NetworkException());
    await pumpApp(
      tester,
      overrides: [accountApiProvider.overrideWithValue(account)],
      location: AppRoutes.register,
    );

    await fillForm(tester);
    await submit(tester);

    expect(find.text(l10n.authRegisteredSignIn), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('mismatched passwords are caught before sending', (tester) async {
    await pumpApp(tester, location: AppRoutes.register);

    await fillForm(tester, confirm: 'password124');
    await submit(tester);

    expect(find.text(l10n.validationPasswordMismatch), findsOneWidget);
    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  // The backend answers CONFLICT for both, so the message covers both.
  testWidgets('a taken email or username shows the same message', (
    tester,
  ) async {
    await pumpApp(tester, location: AppRoutes.register);

    await fillForm(tester, email: FakeAuthBackend.demoEmail);
    await submit(tester);
    expect(find.text(l10n.errorAccountTaken), findsOneWidget);

    await tester.enterText(fieldLabelled(l10n.authUsername), 'minhanh');
    await fillForm(tester);
    await submit(tester);
    expect(find.text(l10n.errorAccountTaken), findsOneWidget);
    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}
