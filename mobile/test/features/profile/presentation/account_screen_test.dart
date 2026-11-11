import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  Future<void> openAccount(WidgetTester tester) => pumpApp(
    tester,
    signedIn: true,
    overrides: [
      profileApiProvider.overrideWithValue(
        FakeProfileApi.seeded(latency: Duration.zero),
      ),
    ],
    location: AppRoutes.account,
  );

  Future<void> tapLogout(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, l10n.profileLogout);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the profile name and email', (tester) async {
    await openAccount(tester);

    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
    expect(find.text('demo@smartmarket.vn'), findsOneWidget);
  });

  testWidgets('logging out asks first; cancelling stays signed in', (
    tester,
  ) async {
    await openAccount(tester);

    await tapLogout(tester);
    expect(find.text(l10n.profileLogoutConfirm), findsOneWidget);

    await tester.tap(find.text(l10n.actionCancel));
    await tester.pumpAndSettle();

    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('confirming signs out and returns to login', (tester) async {
    final container = await pumpApp(
      tester,
      signedIn: true,
      location: AppRoutes.account,
    );

    await tapLogout(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(l10n.profileLogout),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(
      container.read(sessionControllerProvider).value,
      const Session.unauthenticated(),
    );
  });
}
