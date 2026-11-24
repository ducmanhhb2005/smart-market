import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/ui/widgets/app_text_field.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('the label is announced with the field (UI-8)', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AppTextField(
            label: 'Họ',
            hint: 'Nguyễn',
            suffixIcon: IconButton(
              tooltip: 'Xoá',
              onPressed: () {},
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ),
    );

    final field = tester.getSemantics(find.byType(TextField));
    expect(field.label, startsWith('Họ'));
    // The suffix button keeps its own node and action.
    expect(find.byTooltip('Xoá'), findsOneWidget);
    expect(tester.getSemantics(find.byType(IconButton)).tooltip, 'Xoá');
    semantics.dispose();
  });
}
