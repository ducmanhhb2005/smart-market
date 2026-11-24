import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/app.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';

import '../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  testWidgets('signed out: opens on the login screen, then signs in to home', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(),
        retry: noRetry,
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.authLogin), findsWidgets);

    await tester.enterText(
      fieldLabelled(l10n.authEmail),
      FakeAuthBackend.demoEmail,
    );
    await tester.enterText(
      fieldLabelled(l10n.authPassword),
      FakeAuthBackend.demoPassword,
    );
    await tester.tap(find.widgetWithText(FilledButton, l10n.authLogin));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigationBar), findsOneWidget);
    expect(find.text(l10n.homeGreeting('Nguyễn Minh Anh')), findsOneWidget);
  });
}
