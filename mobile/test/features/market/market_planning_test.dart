import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/features/market/market_demo.dart';
import 'package:smart_market/features/market/market_model.dart';
import 'package:smart_market/features/market/market_planning.dart';
import 'package:smart_market/features/market/market_update_service.dart';

void main() {
  test('đề xuất không lặp một công thức nhiều bữa trong cùng ngày', () {
    const data = MarketRecord({
      'recipes': [
        {
          'id': 'soup',
          'name': 'Canh rau cải',
          'ingredients': [
            {'name': 'Rau cải', 'quantity': 1, 'unit': 'bó'},
          ],
        },
      ],
    });
    final proposed = suggestMeals(data, (
      days: 3,
      servings: 4,
      prioritizeExpiry: true,
    ), DateTime(2026, 12, 15));
    expect(proposed, hasLength(3));
    expect(proposed.map((dish) => dish.date).toSet(), hasLength(3));
  });

  test('trừ tồn kho một lần, quy đổi đơn vị và bỏ qua lô đã quá hạn', () {
    const snapshot = MarketRecord({
      'fridge': [
        {
          'name': 'Thịt ba chỉ',
          'unit': 'kg',
          'quantity': .2,
          'expiresOn': '2026-12-20',
        },
        {
          'name': 'Thịt ba chỉ',
          'unit': 'g',
          'quantity': 500,
          'expiresOn': '2026-12-14',
        },
      ],
    });
    final needs = ingredientNeeds(
      const [
        MarketRecord({'name': 'Thịt ba chỉ', 'unit': 'g', 'quantity': 300}),
        MarketRecord({'name': '  thịt ba chỉ ', 'unit': 'kg', 'quantity': .2}),
      ],
      snapshot,
      now: DateTime(2026, 12, 15),
    );
    expect(needs.single.required, 500);
    expect(needs.single.inStock, 200);
    expect(needs.single.missing, 300);
    expect(convertFoodAmount(1, 'kg', 'lít'), isNull);
  });

  test('gộp chỉ phần chưa có trong danh sách và chặn gửi trùng', () async {
    final api = DemoMarketApi('buyer');
    final service = MarketUpdateService(api);
    await api.act('recipe.save', {
      'name': 'Canh cà chua',
      'servings': 2,
      'ingredients': [
        {'name': 'Cà chua', 'unit': 'g', 'quantity': 2300},
      ],
    });
    final first = await api.load();
    final target = first.rows('lists').single;
    final dishes = [
      (
        date: target.text('date'),
        slot: 'dinner',
        recipeId: first.rows('recipes').last.id,
        servings: 2,
      ),
    ];
    final needs = ingredientNeeds(
      mealIngredients(dishes, first),
      first,
      list: target,
    );
    final quantities = {needs.single.key: needs.single.missing};
    expect(needs.single.missing, 300);
    Future<void> submit() => service.addShortage(
      listId: target.id,
      dishes: dishes,
      expected: needs,
      quantities: quantities,
    );
    await submit();
    await expectLater(submit(), throwsFormatException);
    final after = (await api.load()).rows('lists').single.rows('items');
    expect(
      after.where((item) => item.name == 'Cà chua').single.number('quantity'),
      1.3,
    );
  });

  test('hiểu số ngày, khẩu phần và yêu cầu ưu tiên thực phẩm gần hạn', () {
    expect(
      parsePlanRequest(
        'Lên thực đơn 3 ngày cho 4 người, ưu tiên thực phẩm sắp hết hạn',
      ),
      (days: 3, servings: 4, prioritizeExpiry: true),
    );
  });
}
