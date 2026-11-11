import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/ui/widgets/status_badge.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('shows the label and the icon, not only a color (UI-8)', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const StatusBadge(
          label: 'Sắp hết hạn',
          tone: StatusTone.warning,
          icon: Icons.schedule_rounded,
        ),
      ),
    );

    expect(find.text('Sắp hết hạn'), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
  });

  testWidgets('a long label in a narrow space with large text is cut, not '
      'overflowing', (tester) async {
    await tester.pumpWidget(
      testApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Center(
            child: SizedBox(
              width: 120,
              child: StatusBadge(
                label: 'Hết hạn hôm nay, dùng ngay',
                tone: StatusTone.danger,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
