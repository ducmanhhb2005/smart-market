import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/ui/widgets/async_value_view.dart';

import '../../support/test_app.dart';

void main() {
  Widget view(AsyncValue<String> value, {VoidCallback? onRetry}) {
    return testApp(
      Scaffold(
        body: AsyncValueView(value: value, onRetry: onRetry, data: Text.new),
      ),
    );
  }

  testWidgets('shows a spinner while loading', (tester) async {
    await tester.pumpWidget(view(const AsyncLoading()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the data', (tester) async {
    await tester.pumpWidget(view(const AsyncData('Rau cải')));

    expect(find.text('Rau cải'), findsOneWidget);
  });

  testWidgets('shows the localized error and retries', (tester) async {
    final l10n = await loadL10n();
    var retries = 0;
    await tester.pumpWidget(
      view(
        const AsyncError(NetworkException(), StackTrace.empty),
        onRetry: () => retries++,
      ),
    );

    expect(find.text(l10n.errorNetwork), findsOneWidget);
    await tester.tap(find.text(l10n.actionRetry));
    expect(retries, 1);
  });

  testWidgets('keeps the previous data while reloading', (tester) async {
    final reloading = await tester.runAsync(() => reloadingWith('Sữa tươi'));
    expect(reloading!.isLoading, isTrue);
    await tester.pumpWidget(view(reloading));

    expect(find.text('Sữa tươi'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
