import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';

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
    when(api.getCurrentUser).thenAnswer((_) async {
      if (offline) throw const NetworkException();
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
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigationBar), findsOneWidget);
  });
}
