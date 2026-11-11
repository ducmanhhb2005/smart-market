import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/session.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;
  late ProviderContainer container;

  setUpAll(() async => l10n = await loadL10n());

  Future<void> pumpLogin(WidgetTester tester) async {
    usePhoneScreen(tester);
    container = createContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: testApp(const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextFormField),
  );

  testWidgets('validates offline before sending anything', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text(l10n.authLogin));
    await tester.pumpAndSettle();

    expect(
      find.text(l10n.validationRequired(l10n.authEmail.toLowerCase())),
      findsOneWidget,
    );
    expect(
      find.text(l10n.validationRequired(l10n.authPassword.toLowerCase())),
      findsOneWidget,
    );
  });

  testWidgets('shows the wrong password message', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(field(l10n.authEmail), FakeAuthBackend.demoEmail);
    await tester.enterText(field(l10n.authPassword), 'wrong-password');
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

    await tester.enterText(field(l10n.authEmail), FakeAuthBackend.demoEmail);
    await tester.enterText(
      field(l10n.authPassword),
      FakeAuthBackend.demoPassword,
    );
    await tester.tap(find.text(l10n.authLogin));
    await tester.pumpAndSettle();

    expect(
      container.read(sessionControllerProvider).value,
      isA<Authenticated>(),
    );
  });
}
