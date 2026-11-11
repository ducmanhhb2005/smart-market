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

  testWidgets('keeps the previous data while refreshing', (tester) async {
    final refreshing = await tester.runAsync(() => refreshingWith('Sữa tươi'));
    expect(refreshing!.isRefreshing, isTrue);
    await tester.pumpWidget(view(refreshing));

    expect(find.text('Sữa tươi'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('hides the previous data when an input changed (STATE-4)', (
    tester,
  ) async {
    final reloading = await tester.runAsync(() => reloadingWith('Nhóm A'));
    expect(reloading!.isReloading, isTrue);
    await tester.pumpWidget(view(reloading));

    expect(find.text('Nhóm A'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a retry from the error view shows the spinner, with or '
      'without earlier data', (tester) async {
    final l10n = await loadL10n();
    for (final previous in [null, 'Hồ sơ']) {
      final retrying = await tester.runAsync(
        () => retryingAfterError<String>(previous: previous),
      );
      expect(retrying!.hasError, isTrue);
      expect(retrying.isRefreshing, isTrue);

      await tester.pumpWidget(view(retrying, onRetry: () {}));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(l10n.actionRetry), findsNothing);
      expect(find.text('Hồ sơ'), findsNothing);
    }
  });

  testWidgets('with keepDataOnError, a refetch after a failed one keeps the '
      'data', (tester) async {
    final retrying = await tester.runAsync(
      () => retryingAfterError(previous: 'Hồ sơ'),
    );
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AsyncValueView(
            value: retrying!,
            keepDataOnError: true,
            data: Text.new,
          ),
        ),
      ),
    );

    expect(find.text('Hồ sơ'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('while a failed refresh is retried: a form keeps its data, '
      'other views show the spinner', (tester) async {
    final retrying = await tester.runAsync(() => retryingRefreshWith('Hồ sơ'));
    expect(retrying!.retrying, isTrue);
    expect(retrying.isReloading, isTrue);

    // Riverpod reports it like a reload: the old data may belong to
    // another input (STATE-4), so it isn't shown...
    await tester.pumpWidget(view(retrying));
    expect(find.text('Hồ sơ'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // ...except in a form, which must not lose what was typed.
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AsyncValueView(
            value: retrying,
            keepDataOnError: true,
            data: Text.new,
          ),
        ),
      ),
    );
    expect(find.text('Hồ sơ'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a failed refresh shows the error, or keeps the data when '
      'asked', (tester) async {
    final l10n = await loadL10n();
    final failed = await tester.runAsync(() => failedRefreshWith('Hồ sơ'));
    expect(failed!.hasError, isTrue);

    await tester.pumpWidget(view(failed));
    expect(find.text(l10n.errorNetwork), findsOneWidget);

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AsyncValueView(
            value: failed,
            keepDataOnError: true,
            data: Text.new,
          ),
        ),
      ),
    );
    expect(find.text('Hồ sơ'), findsOneWidget);
  });
}
