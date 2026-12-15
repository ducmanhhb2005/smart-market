import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_demo.dart';
import 'package:smart_market/features/market/market_planning.dart';

final marketUpdateServiceProvider = Provider<MarketUpdateService>(
  (ref) => MarketUpdateService(ref.watch(marketApiProvider)),
);

String marketRequestId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class MarketUpdateService {
  const MarketUpdateService(this.api);

  final MarketApi api;
  bool get demo => api is DemoMarketApi;

  Future<MarketRecord> snapshot({bool owner = false}) async {
    final data = await api.load();
    if (owner && data.child('family')?.flag('isOwner') != true) {
      throw const FormatException('Chức năng này dành cho trưởng nhóm.');
    }
    return data;
  }

  Future<void> act(
    String action,
    MarketJson values, {
    bool owner = false,
  }) async {
    if (owner || !action.startsWith('family.')) {
      final data = await snapshot(owner: owner);
      if (data.child('family') == null) {
        throw const FormatException(
          'Hãy tham gia một nhóm gia đình trước khi lưu.',
        );
      }
    }
    await api.act(action, values);
  }

  Future<({String message, List<PlannedDish> dishes})> suggest(
    String prompt, {
    List<String> previous = const [],
    int variation = 0,
  }) async {
    final response = await api.suggest(
      prompt,
      previous: previous,
      variation: variation,
    );
    return (
      message: response.text('message'),
      dishes: response.rows('dishes').map(readPlannedDish).toList(),
    );
  }

  Future<void> saveMeals(List<PlannedDish> dishes) => api.act(
    'meal.plan.save',
    {'dishes': dishes.map(plannedDishPayload).toList()},
  );

  Future<void> addShortage({
    required String listId,
    required List<IngredientNeed> expected,
    required Map<String, num> quantities,
    required List<PlannedDish> dishes,
    String? requestId,
  }) => api.act('item.add-shortages', {
    'listId': listId,
    'dishes': dishes.map(plannedDishPayload).toList(),
    'items': [
      for (final need in expected)
        if (quantities[need.key] case final amount?)
          {
            'name': need.name,
            'unit': need.unit,
            'quantity': amount,
            'inStock': need.inStock,
            'onList': need.onList,
          },
    ],
    'requestId': ?requestId,
  });

  Future<void> mergeShoppingItem({
    required String listId,
    required MarketRecord food,
    required num quantity,
    required String category,
    required String assigneeId,
  }) async {
    final fresh = await snapshot(owner: true);
    final list = fresh
        .rows('lists')
        .where((row) => row.id == listId)
        .firstOrNull;
    if (list == null) {
      throw const FormatException('Danh sách không còn khả dụng.');
    }
    final name = normalizeFood(food.name);
    final item = list
        .rows('items')
        .where(
          (row) =>
              row.text('purchasedAt').isEmpty &&
              normalizeFood(row.name) == name,
        )
        .firstOrNull;
    await api.act('item.merge', {
      'listId': listId,
      'name': food.name,
      'unit': food.text('unit'),
      'quantity': quantity,
      'category': category,
      'assigneeId': assigneeId,
      if (item != null) ...{
        'id': item.id,
        'expectedQuantity': item.number('quantity'),
      },
    });
  }

  Future<void> recordPurchase({
    required String listId,
    required String itemId,
    required num quantity,
    required num? unitPrice,
    String? store,
  }) => api.act('item.purchase', {
    'listId': listId,
    'id': itemId,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'store': ?store,
  });
}
