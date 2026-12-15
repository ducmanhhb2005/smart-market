import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/home/presentation/home_screen.dart';
import 'package:smart_market/features/market/presentation/meals_screen.dart';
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

  testWidgets('opens a suggested recipe from Discover', (tester) async {
    await pumpApp(tester, signedIn: true);

    await tester.tap(find.text('Xem công thức'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.text('Bỏ lưu công thức'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await pumpApp(tester, signedIn: true, location: AppRoutes.home);
    useSmallScreenWithLargeText(tester);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -550));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.navFamily), findsOneWidget);
    expect(find.text(l10n.navShopping), findsOneWidget);
  });
}
