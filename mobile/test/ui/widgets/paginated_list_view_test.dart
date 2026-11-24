import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/paginated_controller.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/paginated_list_view.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

import '../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;
  late int total;
  late List<int> requestedPages;
  late Set<int> failingPages;

  setUpAll(() async => l10n = await loadL10n());

  setUp(() {
    total = 45;
    requestedPages = [];
    failingPages = {};
  });

  final provider = paginatedProvider<String, String>((ref, _) {
    return (request, _) async {
      requestedPages.add(request.page);
      if (failingPages.contains(request.page)) throw const NetworkException();
      final start = (request.page - 1) * request.limit;
      return Paginated(
        items: [
          for (var i = start; i < total && i < start + request.limit; i++)
            'Món $i',
        ],
        page: request.page,
        limit: request.limit,
        total: total,
        totalPages: (total / request.limit).ceil(),
      );
    };
  });

  Future<void> pumpList(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        retry: noRetry,
        child: testApp(
          Scaffold(
            body: PaginatedListView(
              provider: provider('all'),
              itemBuilder: (_, item) => SizedBox(height: 80, child: Text(item)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the empty state for an empty first page', (tester) async {
    total = 0;
    await pumpList(tester);

    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('loads the next pages, once each, while scrolling to the end', (
    tester,
  ) async {
    await pumpList(tester);
    expect(requestedPages, [1]);

    await scrollToEnd(tester);
    await scrollToEnd(tester);

    expect(requestedPages, [1, 2, 3]);
    expect(find.text('Món 44'), findsOneWidget);
  });

  testWidgets('a failed page shows its error; only Retry loads it again', (
    tester,
  ) async {
    failingPages = {2};
    await pumpList(tester);

    await scrollToEnd(tester);
    final message = l10n.stateLoadMoreFailed(
      errorMessageOf(const NetworkException(), l10n),
    );
    expect(find.text(message), findsOneWidget);
    expect(requestedPages, [1, 2]);

    // Scrolling again doesn't retry by itself (no request per frame offline).
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await scrollToEnd(tester);
    expect(requestedPages, [1, 2]);

    failingPages = {};
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(requestedPages, [1, 2, 2]);
    expect(find.text(message), findsNothing);

    // Back to normal: scrolling loads the rest.
    await scrollToEnd(tester);
    await scrollToEnd(tester);
    expect(requestedPages, [1, 2, 2, 3]);
    expect(find.text('Món 44'), findsOneWidget);
  });

  testWidgets('pull-to-refresh reloads page 1', (tester) async {
    await pumpList(tester);
    total = 3;

    await tester.fling(find.text('Món 0'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(requestedPages, [1, 1]);
    expect(find.text('Món 2'), findsOneWidget);
    expect(find.text('Món 3'), findsNothing);
  });

  testWidgets('a failed pull-to-refresh shows the error, without an '
      'uncaught error', (tester) async {
    await pumpList(tester);
    failingPages = {1};

    await tester.fling(find.text('Món 0'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.errorNetwork), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });
}
