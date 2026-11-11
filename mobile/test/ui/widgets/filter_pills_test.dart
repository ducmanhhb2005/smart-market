import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/filter_pills.dart';

import '../../support/test_app.dart';

void main() {
  const options = [
    FilterOption(value: 'all', label: 'Tất cả (8)'),
    FilterOption(value: 'todo', label: 'Chưa mua (5)'),
  ];

  Widget pills({required String selected, ValueChanged<String>? onSelected}) {
    return testApp(
      Scaffold(
        body: FilterPills(
          options: options,
          selected: selected,
          onSelected: onSelected ?? (_) {},
        ),
      ),
    );
  }

  testWidgets('tapping an option selects it', (tester) async {
    String? picked;
    await tester.pumpWidget(
      pills(selected: 'all', onSelected: (value) => picked = value),
    );

    await tester.tap(find.text('Chưa mua (5)'));

    expect(picked, 'todo');
  });

  testWidgets('every option meets the tap target guidelines (UI-8)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(pills(selected: 'all'));

    for (final option in options) {
      final pill = find.ancestor(
        of: find.text(option.label),
        matching: find.byType(InkWell),
      );
      expect(
        tester.getSize(pill).height,
        greaterThanOrEqualTo(AppSizes.minTapTarget),
      );
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('the selected option is announced as selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(pills(selected: 'todo'));

    expect(
      tester.getSemantics(find.text('Chưa mua (5)')),
      matchesSemantics(
        label: 'Chưa mua (5)',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });
}
