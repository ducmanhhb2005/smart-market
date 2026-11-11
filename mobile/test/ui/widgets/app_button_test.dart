import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/ui/widgets/app_button.dart';

import '../../support/test_app.dart';

void main() {
  Widget button({required bool isLoading, required VoidCallback onPressed}) {
    return testApp(
      Scaffold(
        body: AppButton(
          label: 'Lưu',
          isLoading: isLoading,
          onPressed: onPressed,
        ),
      ),
    );
  }

  testWidgets('taps call onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(button(isLoading: false, onPressed: () => taps++));

    await tester.tap(find.text('Lưu'));

    expect(taps, 1);
  });

  testWidgets('while loading: a spinner, and taps are ignored (no double '
      'submit)', (tester) async {
    var taps = 0;
    await tester.pumpWidget(button(isLoading: true, onPressed: () => taps++));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppButton), warnIfMissed: false);

    expect(taps, 0);
  });

  testWidgets('at least the minimum tap target high (UI-8)', (tester) async {
    await tester.pumpWidget(button(isLoading: false, onPressed: () {}));

    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
