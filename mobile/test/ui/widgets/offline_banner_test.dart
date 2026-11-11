import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/offline_banner.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  testWidgets('shows while offline, and goes away when the network is back', (
    tester,
  ) async {
    final connectivity = FakeConnectivityMonitor();
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(connectivity: connectivity),
        child: testApp(const Scaffold(body: OfflineBanner())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.offlineBanner), findsNothing);

    connectivity.emit(online: false);
    await tester.pumpAndSettle();
    expect(find.text(l10n.offlineBanner), findsOneWidget);

    connectivity.emit(online: true);
    await tester.pumpAndSettle();
    expect(find.text(l10n.offlineBanner), findsNothing);
  });
}
