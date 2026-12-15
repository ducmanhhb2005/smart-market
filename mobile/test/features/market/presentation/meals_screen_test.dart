import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_demo.dart';

import '../../../support/test_app.dart';

void main() {
  testWidgets('adds two dishes to an existing dinner and removes only one', (
    tester,
  ) async {
    final api = DemoMarketApi('meal-test');
    for (final name in ['Cơm trắng', 'Cá kho']) {
      await api.act('recipe.save', {
        'name': name,
        'minutes': 20,
        'servings': 2,
        'instructions': 'Nấu chín trước khi dùng.',
        'ingredients': <MarketJson>[
          {'name': 'Gạo', 'quantity': 1, 'unit': 'kg'},
        ],
      });
    }
    await pumpApp(
      tester,
      signedIn: true,
      location: AppRoutes.meals,
      overrides: [marketApiProvider.overrideWithValue(api)],
    );

    final addDinner = find.byTooltip('Thêm món vào bữa tối');
    await tester.ensureVisible(addDinner);
    await tester.tap(addDinner);
    await tester.pumpAndSettle();
    expect(find.text('Canh rau cải thịt băm'), findsNothing);
    await tester.tap(find.text('Cơm trắng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cá kho'));
    await tester.pumpAndSettle();
    expect(find.text('Đã chọn 2 món'), findsOneWidget);

    final save = find.text('Lưu món đã chọn');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Canh rau cải thịt băm'), findsOneWidget);
    expect(find.text('Cơm trắng'), findsOneWidget);
    expect(find.text('Cá kho'), findsOneWidget);

    final manageFish = find.byTooltip('Quản lý Cá kho');
    await tester.ensureVisible(manageFish);
    await tester.tap(manageFish);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ món'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();

    expect(find.text('Cá kho'), findsNothing);
    expect(find.text('Canh rau cải thịt băm'), findsOneWidget);
    expect(find.text('Cơm trắng'), findsOneWidget);
  });
}
