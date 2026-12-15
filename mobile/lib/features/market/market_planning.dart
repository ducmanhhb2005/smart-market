import 'dart:math' as math;

import 'package:smart_market/features/market/market_model.dart';

typedef PlannedDish = ({
  String date,
  String slot,
  String recipeId,
  int servings,
});

PlannedDish readPlannedDish(MarketRecord row) => (
  date: row.text('date'),
  slot: row.text('slot'),
  recipeId: row.text('recipeId'),
  servings: row.number('servings').toInt(),
);

MarketJson plannedDishPayload(PlannedDish dish) => {
  'date': dish.date,
  'slot': dish.slot,
  'recipeId': dish.recipeId,
  'servings': dish.servings,
};

typedef PlanRequest = ({int days, int servings, bool prioritizeExpiry});
typedef IngredientNeed = ({
  String key,
  String name,
  String unit,
  num required,
  num inStock,
  num onList,
  num missing,
  bool unitConflict,
});

const mealSlots = {
  'breakfast': 'Bữa sáng',
  'lunch': 'Bữa trưa',
  'dinner': 'Bữa tối',
};

String normalizeFood(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

String searchFood(String value) {
  const accents = {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'd': 'đ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
  };
  var text = normalizeFood(value);
  for (final entry in accents.entries) {
    text = text.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return text;
}

(String, num) unitScale(String unit) => switch (normalizeFood(unit)) {
  'g' || 'gram' => ('g', 1),
  'kg' || 'kilogram' => ('g', 1000),
  'ml' => ('ml', 1),
  'l' || 'lít' => ('ml', 1000),
  final unit => (unit, 1),
};

num? convertFoodAmount(num amount, String from, String to) {
  final (source, sourceScale) = unitScale(from);
  final (target, targetScale) = unitScale(to);
  if (source != target || source.isEmpty) return null;
  return amount * sourceScale / targetScale;
}

String foodKey(String name, String unit) =>
    '${normalizeFood(name)}\u0000${unitScale(unit).$1}';

String planDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

num roundFood(num value, {int decimals = 3}) =>
    num.parse(value.toStringAsFixed(decimals));

PlanRequest parsePlanRequest(String prompt) {
  final text = searchFood(prompt);
  int value(String pattern, int fallback, int maximum) {
    final match = RegExp(pattern).firstMatch(text);
    return (int.tryParse(match?.group(1) ?? '') ?? fallback).clamp(1, maximum);
  }

  return (
    days: value(r'(\d+)\s*ngay', text.contains('tuan') ? 7 : 3, 7),
    servings: value(r'(\d+)\s*(?:nguoi|khau phan)', 4, 30),
    prioritizeExpiry: RegExp(r'sap het han|uu tien|can han').hasMatch(text),
  );
}

List<PlannedDish> suggestMeals(
  MarketRecord snapshot,
  PlanRequest request,
  DateTime start, {
  int variation = 0,
}) {
  final recipes = snapshot
      .rows('recipes')
      .where((r) => r.rows('ingredients').isNotEmpty)
      .toList();
  final expiry = planDay(DateTime(start.year, start.month, start.day + 3));
  final today = planDay(start);
  final expiring = snapshot
      .rows('fridge')
      .where((item) {
        final date = item.text('expiresOn');
        return date.compareTo(today) >= 0 && date.compareTo(expiry) <= 0;
      })
      .map((item) => foodKey(item.name, item.text('unit')))
      .toSet();
  int priority(MarketRecord recipe) => request.prioritizeExpiry
      ? recipe
            .rows('ingredients')
            .where(
              (item) =>
                  expiring.contains(foodKey(item.name, item.text('unit'))),
            )
            .length
      : 0;
  recipes.sort((a, b) {
    final byExpiry = priority(b).compareTo(priority(a));
    if (byExpiry != 0) return byExpiry;
    final byStock = b.number('match').compareTo(a.number('match'));
    return byStock != 0 ? byStock : a.name.compareTo(b.name);
  });
  if (recipes.isEmpty) return [];
  final slots = mealSlots.keys
      .skip(math.max(0, mealSlots.length - recipes.length))
      .toList();
  return [
    for (var day = 0; day < request.days; day++)
      for (final (index, slot) in slots.indexed)
        (
          date: planDay(DateTime(start.year, start.month, start.day + day)),
          slot: slot,
          recipeId:
              recipes[(day * slots.length + index + variation) % recipes.length]
                  .id,
          servings: request.servings,
        ),
  ];
}

List<IngredientNeed> ingredientNeeds(
  Iterable<MarketRecord> ingredients,
  MarketRecord snapshot, {
  MarketRecord? list,
  DateTime? now,
}) {
  final totals = <String, ({String name, String unit, num quantity})>{};
  for (final ingredient in ingredients) {
    final unit = ingredient.text('unit');
    final quantity = ingredient.number('quantity');
    if (ingredient.name.trim().isEmpty || unit.isEmpty || quantity <= 0) {
      continue;
    }
    final key = foodKey(ingredient.name, unit);
    final total = totals[key];
    totals[key] = total == null
        ? (name: ingredient.name, unit: unit, quantity: quantity)
        : (
            name: total.name,
            unit: total.unit,
            quantity:
                total.quantity +
                (convertFoodAmount(quantity, unit, total.unit) ?? 0),
          );
  }
  final today = planDay(now ?? DateTime.now());
  final pantry = snapshot
      .rows('fridge')
      .where(
        (item) =>
            item.text('expiresOn').isEmpty ||
            item.text('expiresOn').compareTo(today) >= 0,
      );
  final shopping = (list?.rows('items') ?? []).where(
    (item) => item.text('purchasedAt').isEmpty,
  );
  return [
    for (final MapEntry(key: key, value: total) in totals.entries)
      _remaining(key, total, pantry, shopping),
  ];
}

IngredientNeed _remaining(
  String key,
  ({String name, String unit, num quantity}) total,
  Iterable<MarketRecord> pantry,
  Iterable<MarketRecord> shopping,
) {
  final name = normalizeFood(total.name);
  num sum(Iterable<MarketRecord> rows) => rows
      .where((item) => normalizeFood(item.name) == name)
      .fold<num>(
        0,
        (sum, item) =>
            sum +
            (convertFoodAmount(
                  item.number('quantity'),
                  item.text('unit'),
                  total.unit,
                ) ??
                0),
      );
  final inStock = sum(pantry);
  final onList = sum(shopping);
  return (
    key: key,
    name: total.name,
    unit: total.unit,
    required: roundFood(total.quantity),
    inStock: roundFood(inStock),
    onList: roundFood(onList),
    missing: roundFood(math.max(0, total.quantity - inStock - onList)),
    unitConflict: [...pantry, ...shopping].any(
      (item) =>
          normalizeFood(item.name) == name &&
          convertFoodAmount(1, item.text('unit'), total.unit) == null,
    ),
  );
}

List<MarketRecord> mealIngredients(
  Iterable<PlannedDish> dishes,
  MarketRecord snapshot,
) {
  final recipes = {
    for (final recipe in snapshot.rows('recipes')) recipe.id: recipe,
  };
  final counted = <(String, String, String)>{};
  return [
    for (final dish in dishes)
      if (counted.add((dish.date, dish.slot, dish.recipeId)))
        if (recipes[dish.recipeId] case final recipe?)
          for (final ingredient in recipe.rows('ingredients'))
            MarketRecord({
              ...ingredient.json,
              'quantity':
                  ingredient.number('quantity') *
                  dish.servings /
                  math.max(1, recipe.number('servings')),
            }),
  ];
}

List<PlannedDish> weekMeals(MarketRecord snapshot, DateTime date) {
  final monday = DateTime(date.year, date.month, date.day - date.weekday + 1);
  final first = planDay(monday);
  final last = planDay(DateTime(monday.year, monday.month, monday.day + 6));
  final recipes = {
    for (final recipe in snapshot.rows('recipes')) recipe.id: recipe,
  };
  return [
    for (final meal in snapshot.rows('meals'))
      if (meal.text('date').compareTo(first) >= 0 &&
          meal.text('date').compareTo(last) <= 0)
        if (recipes[meal.text('recipeId')] case final recipe?)
          (
            date: meal.text('date'),
            slot: meal.text('slot'),
            recipeId: recipe.id,
            servings: math.max(
              1,
              (meal.json['servings'] as num? ?? recipe.number('servings'))
                  .toInt(),
            ),
          ),
  ];
}
