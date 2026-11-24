import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/home/presentation/home_screen.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  Finder tab(String label) => find.descendant(
    of: find.byType(AppNavigationBar),
    matching: find.text(label),
  );

  testWidgets('tapping the current tab again goes back to its root', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true, location: AppRoutes.account);
    expect(find.byType(AccountScreen), findsOneWidget);

    await tester.tap(tab(l10n.navHome));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AccountScreen), findsNothing);
  });

  testWidgets('each tab keeps its own place', (tester) async {
    await pumpApp(tester, signedIn: true, location: AppRoutes.account);

    await tester.tap(tab(l10n.navFridge));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsNothing);

    // Back on Home: still on the account page opened from it.
    await tester.tap(tab(l10n.navHome));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
  });
}
