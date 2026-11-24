import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';

import '../../support/test_app.dart';

void main() {
  const items = [
    AppNavigationItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Trang chủ',
    ),
    AppNavigationItem(
      icon: Icons.kitchen_outlined,
      activeIcon: Icons.kitchen_rounded,
      label: 'Tủ lạnh',
    ),
  ];

  Widget bar({required ValueChanged<int> onSelected}) => testApp(
    Scaffold(
      bottomNavigationBar: AppNavigationBar(
        items: items,
        currentIndex: 0,
        onSelected: onSelected,
      ),
    ),
  );

  testWidgets('tapping a tab selects it', (tester) async {
    int? selected;
    await tester.pumpWidget(bar(onSelected: (index) => selected = index));

    await tester.tap(find.text('Tủ lạnh'));

    expect(selected, 1);
  });

  testWidgets('each tab is a labelled button a screen reader can activate', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    int? selected;
    await tester.pumpWidget(bar(onSelected: (index) => selected = index));

    final fridge = tester.getSemantics(find.text('Tủ lạnh'));
    expect(fridge.label, 'Tủ lạnh');
    expect(fridge.flagsCollection.isButton, isTrue);
    expect(fridge.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(
      tester.getSemantics(find.text('Trang chủ')).flagsCollection.isSelected,
      Tristate.isTrue,
    );

    tester.semantics.tap(find.semantics.byLabel('Tủ lạnh'));
    expect(selected, 1);
    semantics.dispose();
  });
}
