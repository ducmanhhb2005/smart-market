import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/auth/auth_events.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;
  late ProviderContainer container;

  setUpAll(() async => l10n = await loadL10n());

  Future<void> pumpLogin(
    WidgetTester tester, {
    AppConfig config = testConfig,
  }) async {
    usePhoneScreen(tester);
    container = createContainer(overrides: baseOverrides(config: config));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: testApp(const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('validates offline before sending anything', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text(l10n.authLogin));
    await tester.pumpAndSettle();

    expect(find.text(l10n.validationRequired(l10n.authEmail)), findsOneWidget);
    expect(
      find.text(l10n.validationRequired(l10n.authPassword)),
      findsOneWidget,
    );
  });

  testWidgets('shows the wrong password message', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(
      fieldLabelled(l10n.authEmail),
      FakeAuthBackend.demoEmail,
    );
    await tester.enterText(fieldLabelled(l10n.authPassword), 'wrong-password');
    await tester.tap(find.text(l10n.authLogin));
    await tester.pumpAndSettle();

    expect(find.text(l10n.errorInvalidCredentials), findsOneWidget);
    expect(
      container.read(sessionControllerProvider).value,
      isA<Unauthenticated>(),
    );
  });

  testWidgets('signs in with the right password', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(
      fieldLabelled(l10n.authEmail),
      FakeAuthBackend.demoEmail,
    );
    await tester.enterText(
      fieldLabelled(l10n.authPassword),
      FakeAuthBackend.demoPassword,
    );
    await tester.tap(find.text(l10n.authLogin));
    await tester.pumpAndSettle();

    expect(
      container.read(sessionControllerProvider).value,
      isA<Authenticated>(),
    );
  });

  testWidgets('with the fake API, shows the demo account to sign in with', (
    tester,
  ) async {
    await pumpLogin(tester);

    expect(
      find.text(l10n.authFakeApiHint(DemoAccount.email, DemoAccount.password)),
      findsOneWidget,
    );
  });

  testWidgets('against the real backend, no demo account hint', (tester) async {
    await pumpLogin(tester, config: testConfig.copyWith(useFakeApi: false));

    expect(
      find.text(l10n.authFakeApiHint(DemoAccount.email, DemoAccount.password)),
      findsNothing,
    );
  });

  testWidgets('after the session expired, says so', (tester) async {
    await pumpLogin(tester);
    expect(find.text(l10n.authSessionExpired), findsNothing);

    container.read(authEventsProvider).emit(AuthEvent.sessionExpired);
    await tester.pumpAndSettle();

    expect(find.text(l10n.authSessionExpired), findsOneWidget);
  });
}
