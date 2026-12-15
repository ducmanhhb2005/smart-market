import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/app_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_demo.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';

import '../../support/test_app.dart';

class _RetryShoppingApi extends DemoMarketApi {
  _RetryShoppingApi() : super('member');

  var attempts = 0;

  @override
  Future<void> act(String action, MarketJson payload) {
    if (action == 'item.add-shortages' && attempts++ == 0) {
      throw const FormatException('Chưa đồng bộ được danh sách.');
    }
    return super.act(action, payload);
  }
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label).last;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('32 màn hình cập nhật hiển thị ở khung 390 × 844', (
    tester,
  ) async {
    final container = await pumpApp(tester, signedIn: true);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    final router = container.read(routerProvider);
    for (final screen in MarketUpdateScreen.values) {
      router.go(AppRoutes.marketUpdate(screen.code));
      await tester.pumpAndSettle();
      expect(find.text(screen.code), findsOneWidget, reason: screen.title);
      expect(tester.takeException(), isNull, reason: screen.code);
    }
  });

  testWidgets('nhập thực phẩm mới rồi dùng lại số lượng trong mục cá nhân', (
    tester,
  ) async {
    final api = DemoMarketApi('buyer');
    final container = await pumpApp(
      tester,
      signedIn: true,
      location: AppRoutes.marketUpdate('S11'),
      overrides: [marketApiProvider.overrideWithValue(api)],
    );
    await tester.enterText(find.byType(TextField), 'Hạt mè đen');
    await _tap(tester, 'Nhập thực phẩm mới');
    expect(find.text('Hạt mè đen'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '0,25');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await _tap(tester, 'kg');
    await _tap(tester, 'Thêm vào danh sách');

    final saved = (await api.load()).rows('personalFoods').single;
    expect(saved.name, 'Hạt mè đen');
    expect(saved.number('quantity'), 0.25);
    expect(saved.text('unit'), 'kg');
    container.read(routerProvider).go(AppRoutes.marketUpdate('S11'));
    await tester.pumpAndSettle();
    expect(find.text('Thực phẩm của tôi'.toUpperCase()), findsOneWidget);
    final add = find.byTooltip('Thêm vào danh sách: Hạt mè đen');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('0,25'), findsOneWidget);
  });

  testWidgets('N68–N72 xác nhận riêng hai phần và chỉ thử lại phần lỗi', (
    tester,
  ) async {
    final api = _RetryShoppingApi();
    await pumpApp(
      tester,
      signedIn: true,
      location: AppRoutes.marketUpdate('N68'),
      overrides: [marketApiProvider.overrideWithValue(api)],
    );
    await tester.enterText(
      find.byType(TextField),
      'Lên thực đơn 3 ngày cho 4 người, ưu tiên đồ sắp hết hạn',
    );
    await _tap(tester, 'Tạo đề xuất thực đơn');
    expect((await api.load()).rows('meals'), hasLength(1));
    await _tap(tester, 'Xem thực đơn đề xuất');
    await _tap(tester, 'Tiếp tục: kiểm tra nguyên liệu');
    await _tap(tester, 'Kiểm tra trước khi lưu');

    final meal = find.widgetWithText(
      CheckboxListTile,
      'Lưu thực đơn vào Meal Planner',
    );
    final cart = find.widgetWithText(
      CheckboxListTile,
      'Thêm nguyên liệu thiếu vào Shopping List',
    );
    expect(tester.widget<CheckboxListTile>(meal).value, isTrue);
    await tester.tap(cart);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(meal).value, isTrue);
    expect(tester.widget<CheckboxListTile>(cart).value, isFalse);
    await tester.tap(cart);
    await tester.pumpAndSettle();
    expect((await api.load()).rows('meals'), hasLength(1));

    await _tap(tester, 'Xác nhận lưu');
    expect(find.text('Đã lưu một phần'), findsWidgets);
    expect(find.text('Chưa đồng bộ được danh sách.'), findsOneWidget);
    final saved = (await api.load())
        .rows('meals')
        .map((row) => row.json)
        .toList();
    expect(saved.length, greaterThanOrEqualTo(9));
    await _tap(tester, 'Thử lại phần chưa lưu');
    expect(find.text('Đã lưu thành công'), findsWidgets);
    expect(
      (await api.load()).rows('meals').map((row) => row.json).toList(),
      saved,
    );
    expect(api.attempts, 2);
  });
}
