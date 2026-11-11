import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/page_header.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  testWidgets('shows the title and subtitle', (tester) async {
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: PageHeader(title: 'Tủ lạnh của tôi', subtitle: '12 món'),
        ),
      ),
    );

    expect(find.text('Tủ lạnh của tôi'), findsOneWidget);
    expect(find.text('12 món'), findsOneWidget);
    expect(find.byType(AppBackButton), findsNothing);
  });

  testWidgets('the back button is an accessible button that goes back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var pressed = 0;
    await tester.pumpWidget(
      testApp(Scaffold(body: AppBackButton(onPressed: () => pressed++))),
    );

    final node = tester.getSemantics(find.byType(AppBackButton));
    expect(node.label, l10n.actionBack);
    expect(node.flagsCollection.isButton, isTrue);
    expect(tester.getSize(find.byType(AppBackButton)), const Size.square(48));

    await tester.tap(find.byType(AppBackButton));
    expect(pressed, 1);
    semantics.dispose();
  });
}
