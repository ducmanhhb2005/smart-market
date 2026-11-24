import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

import '../../support/test_app.dart';

class _MockAccountApi extends Mock implements AccountApi {}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  testWidgets('offline at startup: explains, keeps the session, retries', (
    tester,
  ) async {
    final api = _MockAccountApi();
    var offline = true;
    final backOnline = Completer<void>();
    when(api.getCurrentUser).thenAnswer((_) async {
      if (offline) throw const NetworkException();
      await backOnline.future;
      return UserResponse(
        id: 'user-1',
        email: DemoAccount.email,
        username: 'minhanh',
        status: 'active',
        emailVerified: true,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
    });

    await pumpApp(
      tester,
      signedIn: true,
      overrides: [accountApiProvider.overrideWithValue(api)],
    );

    expect(
      find.text(l10n.authRestoreFailed(l10n.errorNetwork)),
      findsOneWidget,
    );

    offline = false;
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pump();

    // While the retry runs: a spinner, and no second retry to tap.
    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.text(l10n.actionRetry), findsNothing);

    backOnline.complete();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigationBar), findsOneWidget);
  });

  testWidgets('the offline error fits a small screen with large text', (
    tester,
  ) async {
    final api = _MockAccountApi();
    when(api.getCurrentUser)
        .thenAnswer((_) async => throw const NetworkException());

    await pumpApp(
      tester,
      signedIn: true,
      overrides: [accountApiProvider.overrideWithValue(api)],
    );
    useSmallScreenWithLargeText(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(l10n.actionRetry));
    expect(find.text(l10n.actionRetry), findsOneWidget);
  });
}
