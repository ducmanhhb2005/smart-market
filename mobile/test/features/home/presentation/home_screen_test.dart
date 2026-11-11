import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/home/presentation/home_screen.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  testWidgets('greets the user; the avatar opens the account', (tester) async {
    await pumpApp(tester, signedIn: true);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(l10n.homeGreeting('minhanh')), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.profileTitle));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await pumpApp(tester, signedIn: true, location: AppRoutes.home);
    useSmallScreenWithLargeText(tester);
    await tester.pumpAndSettle();
    // The shortcut cards are below the fold: scroll so they are laid out.
    await tester.scrollUntilVisible(
      find.text(l10n.navFamily),
      200,
      scrollable: find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.navShopping), findsOneWidget);
  });
}
