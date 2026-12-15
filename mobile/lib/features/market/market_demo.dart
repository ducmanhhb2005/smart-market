import 'dart:convert';
import 'dart:typed_data';

import 'package:smart_market/features/market/market_model.dart';
import 'package:smart_market/features/market/market_planning.dart';

/// The preview is scoped to the signed-in demo session. Real writes use NestJS.
class DemoMarketApi implements MarketApi {
  DemoMarketApi(this._userId) {
    final today = _date(0);
    _family = {
      'id': 'demo-family',
      'name': 'Nhà của Minh Anh',
      'isOwner': true,
      'ownerId': _userId,
      'inviteCode': 'FAMILY2026',
      'members': [
        {'id': _userId, 'name': 'Minh Anh'},
        {'id': 'dad', 'name': 'Bố'},
        {'id': 'mom', 'name': 'Mẹ'},
        {'id': 'nam', 'name': 'Anh Nam'},
      ],
      'requests': <MarketJson>[],
    };
    _lists.add({
      'id': 'today',
      'name': 'Đi chợ hôm nay',
      'date': today,
      'note': 'Danh sách gia đình',
      'items': <MarketJson>[
        _item('tomato', 'Cà chua', 1, 'kg', false),
        _item('pork', 'Thịt lợn', 500, 'g', false),
        _item('eggs', 'Trứng gà', 10, 'quả', false),
        _item('greens', 'Rau cải', 2, 'bó', true),
        _item('milk', 'Sữa tươi', 2, 'hộp', true),
        _item('fish', 'Cá', 1, 'kg', false),
        _item('bread', 'Bánh mì', 2, 'ổ', true),
        _item('rice', 'Gạo', 1, 'kg', false),
      ],
    });
    _fridge.addAll([
      {
        ..._item('greens', 'Rau cải', 2, 'bó', false),
        'storedOn': today,
        'expiresOn': _date(2),
        'location': 'chilled',
      },
      {
        ..._item('tomato', 'Cà chua', 1, 'kg', false),
        'storedOn': today,
        'expiresOn': _date(3),
        'location': 'chilled',
      },
      {
        ..._item('milk', 'Sữa tươi', 1, 'hộp', false),
        'storedOn': today,
        'expiresOn': _date(5),
        'location': 'chilled',
      },
    ]);
    _recipes.add({
      'id': 'soup',
      'name': 'Canh rau cải thịt băm',
      'minutes': 20,
      'servings': 2,
      'creatorId': _userId,
      'saved': true,
      'match': 100,
      'ingredients': <MarketJson>[
        {'name': 'Rau cải', 'quantity': 1, 'unit': 'bó', 'available': true},
      ],
      'instructions':
          'Rửa sạch rau. Đun nước sôi rồi cho rau vào và nêm vừa ăn.',
    });
    _recipes.addAll([
      _previewRecipe('tomato-eggs', 'Trứng xào cà chua', 15, 50, [
        {'name': 'Cà chua', 'quantity': 180, 'unit': 'g', 'available': true},
        {'name': 'Trứng gà', 'quantity': 2, 'unit': 'quả'},
      ], 'Xào mềm cà chua. Cho trứng đã đánh vào và đảo đến khi trứng chín.'),
      _previewRecipe(
        'braised-fish',
        'Cá kho tiêu',
        30,
        0,
        [
          {'name': 'Cá', 'quantity': 350, 'unit': 'g'},
          {'name': 'Hành tím', 'quantity': 15, 'unit': 'g'},
        ],
        'Ướp cá với hành tím và gia vị. Kho lửa nhỏ đến khi nước kho sánh lại.',
      ),
      _previewRecipe('pork-rice', 'Cơm thịt rang', 35, 0, [
        {'name': 'Gạo', 'quantity': 160, 'unit': 'g'},
        {'name': 'Thịt lợn', 'quantity': 250, 'unit': 'g'},
      ], 'Nấu cơm. Thái thịt thành miếng mỏng rồi rang cùng gia vị.'),
      _previewRecipe('egg-bread', 'Bánh mì trứng', 12, 50, [
        {'name': 'Bánh mì', 'quantity': 2, 'unit': 'ổ'},
        {'name': 'Trứng gà', 'quantity': 2, 'unit': 'quả'},
        {'name': 'Cà chua', 'quantity': 100, 'unit': 'g', 'available': true},
      ], 'Áp chảo bánh mì. Chiên trứng, thêm cà chua thái lát và dùng nóng.'),
    ]);
    _meals.add({
      'id': 'meal',
      'date': today,
      'slot': 'dinner',
      'recipeId': 'soup',
    });
  }

  MarketJson _previewRecipe(
    String id,
    String name,
    int minutes,
    int match,
    List<MarketJson> ingredients,
    String instructions,
  ) => {
    'id': id,
    'name': name,
    'minutes': minutes,
    'servings': 2,
    'creatorId': _userId,
    'saved': false,
    'match': match,
    'ingredients': ingredients,
    'instructions': instructions,
  };

  final String _userId;
  late MarketJson? _family;
  String? _pending;
  final List<MarketJson> _lists = [];
  final _personalFoods = <String, MarketJson>{};
  final List<MarketJson> _fridge = [];
  final List<MarketJson> _recipes = [];
  final _images = <String, Uint8List>{};

  @override
  Future<Uint8List> image(String id) async => _images[id]!;

  @override
  Future<void> saveRecipeWithPhoto(MarketJson payload, Uint8List photo) {
    final id = 'image-${++_sequence}';
    _images[id] = photo;
    return act('recipe.save', {...payload, 'imageId': id, 'imageUrl': ''});
  }

  final List<MarketJson> _meals = [];
  final List<MarketJson> _usage = [];
  final List<MarketJson> _listHistory = [];
  final Set<String> _importedPurchases = {};
  final Set<String> _savedShortages = {};
  final List<MarketJson> _activity = [];
  MarketJson _settings = {
    'expiry': true,
    'assignment': true,
    'meal': false,
    'activity': false,
    'reminderDays': 3,
  };
  int _sequence = 0;

  static String _date(int offset) => DateTime.now()
      .add(Duration(days: offset))
      .toIso8601String()
      .substring(0, 10);

  MarketJson _item(
    String id,
    String name,
    num quantity,
    String unit,
    bool purchased,
  ) => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'category': switch (id) {
      'pork' || 'fish' => 'Thịt & cá',
      'eggs' || 'milk' => 'Sữa & trứng',
      'bread' || 'rice' => 'Đồ khô',
      _ => 'Rau củ',
    },
    'purchasedAt': purchased ? _date(0) : null,
    'assigneeId': _userId,
    'cost': purchased ? 20000 : null,
  };

  @override
  Future<MarketRecord> load() async => _snapshot();

  MarketRecord _snapshot() {
    final until = _date(_settings['reminderDays'] as int);
    final notices = <MarketJson>[
      if (_settings['expiry'] == true)
        for (final row in _fridge)
          if ((row['expiresOn'] as String).compareTo(
                row['reminderDays'] is int
                    ? _date(row['reminderDays'] as int)
                    : until,
              ) <=
              0)
            {
              'id': row['id'],
              'date': _date(0),
              'kind': 'expiry',
              'title': "${row['name']} sắp hết hạn",
              'detail': "Hạn sử dụng: ${row['expiresOn']}",
            },
      if (_settings['assignment'] == true) ..._activity,
      if (_settings['meal'] == true)
        for (final row in _meals.where((row) => row['date'] == _date(0)))
          {
            'id': row['id'],
            'date': _date(0),
            'kind': 'meal',
            'title': 'Đến giờ chuẩn bị bữa ăn',
            'detail': 'Xem thực đơn hôm nay',
          },
    ];
    final snapshot = {
      'userId': _userId,
      'family': _family,
      'pendingFamily': _pending,
      'lists': _lists,
      'fridge': _fridge,
      'recipes': _recipes,
      'meals': _meals,
      'usageHistory': _usage,
      'listHistory': _listHistory,
      'importedPurchases': _importedPurchases.toList(),
      'notifications': notices,
      'settings': _settings,
      'foods': [
        for (final (name, category, unit) in const [
          ('Cà chua', 'Rau củ', 'kg'),
          ('Rau cải', 'Rau củ', 'bó'),
          ('Cà rốt', 'Rau củ', 'kg'),
          ('Thịt ba chỉ', 'Thịt & cá', 'kg'),
          ('Cá', 'Thịt & cá', 'kg'),
          ('Trứng gà', 'Sữa & trứng', 'quả'),
          ('Sữa tươi', 'Sữa & trứng', 'hộp'),
          ('Gạo', 'Đồ khô', 'kg'),
        ])
          {'name': name, 'category': category, 'unit': unit},
      ],
      'personalFoods': _personalFoods.values.toList().reversed.toList(),
      'catalog': [
        for (final name in ['kg', 'g', 'quả', 'bó', 'hộp', 'gói', 'lít'])
          {'kind': 'unit', 'name': name},
        for (final name in [
          'Rau củ',
          'Thịt & cá',
          'Sữa & trứng',
          'Đồ khô',
          'Khác',
        ])
          {'kind': 'category', 'name': name},
      ],
    };
    return MarketRecord.decode(jsonDecode(jsonEncode(snapshot)));
  }

  @override
  Future<MarketRecord> suggest(
    String prompt, {
    List<String> previous = const [],
    int variation = 0,
  }) async {
    final dishes = suggestMeals(
      _snapshot(),
      parsePlanRequest(prompt),
      DateTime.now(),
      variation: variation,
    );
    return MarketRecord({
      'message': dishes.isEmpty
          ? 'Chưa có công thức để lập thực đơn. Hãy thêm công thức có nguyên liệu.'
          : 'Đã đối chiếu thực phẩm trong tủ với công thức của gia đình. Bạn có thể sửa từng bữa trước khi lưu.',
      'dishes': dishes.map(plannedDishPayload).toList(),
    });
  }

  MarketJson _find(List<MarketJson> rows, Object? id) =>
      rows.firstWhere((row) => row['id'] == id);

  Iterable<MarketJson> _dishes(MarketJson values) => _meals.where(
    (dish) => dish['date'] == values['date'] && dish['slot'] == values['slot'],
  );

  void _save(List<MarketJson> rows, MarketJson values) {
    if (values['id'] case final String id) {
      _find(rows, id).addAll(values);
    } else {
      rows.add({...values, 'id': 'demo-${_sequence++}'});
    }
  }

  void _logList(Object? listId, String title, String detail) {
    _listHistory.insert(0, {
      'listId': listId,
      'title': title,
      'detail': detail,
      'date': DateTime.now().toIso8601String(),
    });
  }

  void _requireOwner() {
    if (_family?['isOwner'] != true) {
      throw const FormatException('Chức năng này dành cho trưởng nhóm.');
    }
  }

  void _rememberFood(MarketRecord food) {
    final key = normalizeFood(food.name);
    final category = food.text('category');
    _personalFoods.remove(key);
    _personalFoods[key] = {
      'name': food.name.trim(),
      'category': category.isEmpty ? 'Khác' : category,
      'unit': food.text('unit'),
      'quantity': food.number('quantity'),
    };
  }

  void _notifyAssignment(MarketRecord item) {
    if (item.text('assigneeId') != _userId) return;
    _activity.add({
      'id': 'notice-${_sequence++}',
      'date': _date(0),
      'kind': 'assignment',
      'title': 'Bạn được giao mua ${item.name}',
      'detail': 'Danh sách mua sắm',
    });
  }

  void _mergeItem(MarketRecord draft) {
    _requireOwner();
    final listId = draft.text('listId');
    final items = _find(_lists, listId)['items'] as List<MarketJson>;
    final matches = items.where(
      (row) =>
          row['purchasedAt'] == null &&
          normalizeFood(row['name'] as String) == normalizeFood(draft.name),
    );
    final current = matches.firstOrNull;
    final unit = draft.text('unit');
    final targetUnit = current?['unit'] as String? ?? unit;
    final added = convertFoodAmount(draft.number('quantity'), unit, targetUnit);
    if (added == null ||
        matches.any(
          (row) => convertFoodAmount(1, unit, row['unit'] as String) == null,
        )) {
      throw const FormatException('Đơn vị trong danh sách chưa tương thích.');
    }
    final previous = current?['quantity'] as num? ?? 0;
    final quantity = roundFood(previous + added);
    if (!quantity.isFinite || quantity <= previous || quantity > 1000000000) {
      throw const FormatException('Số lượng sau quy đổi không hợp lệ.');
    }
    if (draft.json['id'] != current?['id'] ||
        (current != null && draft.json['expectedQuantity'] != previous)) {
      throw const FormatException(
        'Mặt hàng đã thay đổi. Vui lòng kiểm tra lại.',
      );
    }
    if (current == null) {
      _save(items, {
        'name': draft.name,
        'category': draft.text('category'),
        'quantity': quantity,
        'unit': unit,
        'assigneeId': draft.text('assigneeId'),
        'purchasedAt': null,
      });
      _notifyAssignment(draft);
    } else {
      current['quantity'] = quantity;
    }
    _rememberFood(draft);
    _logList(
      listId,
      "${current == null ? 'Đã thêm' : 'Đã gộp'} ${draft.name}",
      '$quantity $targetUnit',
    );
  }

  void _recordPurchase(MarketRecord purchase) {
    final listId = purchase.text('listId');
    final items = _find(_lists, listId)['items'] as List<MarketJson>;
    final item = _find(items, purchase.id);
    final assignee = MarketRecord(item).text('assigneeId');
    if (_family == null ||
        (_family?['isOwner'] != true &&
            assignee.isNotEmpty &&
            assignee != _userId)) {
      throw const FormatException('Bạn không có quyền ghi nhận mặt hàng này.');
    }
    final quantity = purchase.number('quantity');
    final price = purchase.json['unitPrice'] as num?;
    final total = price == null ? null : quantity * price;
    if (!quantity.isFinite ||
        quantity < .001 ||
        quantity > 1000000000 ||
        (price != null &&
            (!price.isFinite || price < 0 || price > 1000000000)) ||
        (total != null && total.round() > 1000000000)) {
      throw const FormatException(
        'Số lượng, đơn giá hoặc thành tiền không hợp lệ.',
      );
    }
    if (_importedPurchases.contains(purchase.id) &&
        quantity != item['quantity']) {
      throw const FormatException(
        'Mặt hàng đã nhập tủ lạnh. Số lượng mua không thể thay đổi.',
      );
    }
    final wasPurchased = item['purchasedAt'] != null;
    final cost = total?.round();
    final store = purchase.text('store').trim();
    if (wasPurchased &&
        item['quantity'] == quantity &&
        item['unitPrice'] == price &&
        item['cost'] == cost &&
        (item['store'] ?? '') == store) {
      return;
    }
    item['plannedQuantity'] ??= item['quantity'];
    item['purchasedAt'] ??= _date(0);
    item.addAll({
      'quantity': quantity,
      'unitPrice': price,
      'cost': cost,
      'store': store,
    });
    _logList(
      listId,
      "${wasPurchased ? 'Đã cập nhật lần mua' : 'Đã mua'} ${item['name']}",
      "$quantity ${item['unit']}",
    );
  }

  List<PlannedDish> _submittedDishes(MarketRecord request) {
    final dishes = request.rows('dishes').map(readPlannedDish).toList();
    final keys = <(String, String, String)>{};
    if (dishes.isEmpty ||
        dishes.length > 100 ||
        dishes.any(
          (dish) =>
              !_recipes.any((row) => row['id'] == dish.recipeId) ||
              !mealSlots.containsKey(dish.slot) ||
              dish.servings < 1 ||
              dish.servings > 100 ||
              !keys.add((dish.date, dish.slot, dish.recipeId)),
        )) {
      throw const FormatException(
        'Công thức hoặc khẩu phần không hợp lệ. Hãy xem lại thực đơn.',
      );
    }
    return dishes;
  }

  void _addShortages(MarketRecord request) {
    _requireOwner();
    final requestId = request.text('requestId');
    if (_savedShortages.contains(requestId)) return;
    final listId = request.text('listId');
    final snapshot = _snapshot();
    final list = MarketRecord(_find(_lists, listId));
    final needs = {
      for (final need in ingredientNeeds(
        mealIngredients(_submittedDishes(request), snapshot),
        snapshot,
        list: list,
      ))
        need.key: need,
    };
    final selected = request.rows('items');
    if (selected.isEmpty || selected.length > 100) {
      throw const FormatException('Chọn từ 1 đến 100 nguyên liệu cần mua.');
    }
    final seen = <String>{};
    final changes = <MarketJson>[];
    for (final item in selected) {
      final unit = item.text('unit');
      final key = foodKey(item.name, unit);
      final need = needs[key];
      final quantity = item.number('quantity');
      if (!seen.add(key) ||
          need == null ||
          need.unitConflict ||
          need.missing <= 0 ||
          roundFood(convertFoodAmount(need.inStock, need.unit, unit)!) !=
              item.json['inStock'] ||
          roundFood(convertFoodAmount(need.onList, need.unit, unit)!) !=
              item.json['onList']) {
        throw const FormatException(
          'Tồn kho hoặc danh sách đã thay đổi. Hãy kiểm tra lại nguyên liệu.',
        );
      }
      final current = list
          .rows('items')
          .where(
            (row) =>
                row.text('purchasedAt').isEmpty &&
                foodKey(row.name, row.text('unit')) == key,
          )
          .firstOrNull;
      final outputUnit = current?.text('unit') ?? unit;
      final added = roundFood(
        convertFoodAmount(quantity, unit, outputUnit) ?? 0,
      );
      if (!quantity.isFinite ||
          quantity < .001 ||
          quantity > 1000000000 ||
          added <= 0) {
        throw const FormatException('Số lượng sau quy đổi không hợp lệ.');
      }
      changes.add({
        ...?current?.json,
        'name': current?.name ?? need.name,
        'unit': outputUnit,
        'quantity': roundFood((current?.number('quantity') ?? 0) + added),
        'category': current?.text('category') ?? 'Khác',
      });
    }
    final items = list.json['items'] as List<MarketJson>;
    for (final change in changes) {
      _save(items, change);
    }
    _logList(listId, 'Đã cập nhật nguyên liệu từ thực đơn', '');
    if (requestId.isNotEmpty) _savedShortages.add(requestId);
  }

  @override
  Future<void> act(String action, MarketJson payload) async {
    final id = payload['id'];
    switch (action) {
      case 'list.save':
        _save(_lists, {
          'items': id == null ? <MarketJson>[] : _find(_lists, id)['items'],
          ...payload,
        });
        _logList(
          id ?? _lists.last['id'],
          id == null ? 'Đã tạo danh sách' : 'Đã sửa danh sách',
          "${payload['name']}",
        );
      case 'list.delete':
        _lists.removeWhere((row) => row['id'] == id);
      case 'item.merge':
        _mergeItem(MarketRecord(payload));
      case 'item.purchase':
        _recordPurchase(MarketRecord(payload));
      case 'item.save':
      case 'item.toggle':
      case 'item.delete':
        final items =
            _find(_lists, payload['listId'])['items'] as List<MarketJson>;
        if (action == 'item.delete') {
          items.removeWhere((row) => row['id'] == id);
        } else if (action == 'item.toggle') {
          _find(items, id)['purchasedAt'] = payload['purchased'] == true
              ? _date(0)
              : null;
        } else {
          final modified = {...payload};
          if (payload['purchased'] case final bool bought) {
            modified['purchasedAt'] = bought ? _date(0) : null;
          }
          final previousAssignee = id == null
              ? null
              : _find(items, id)['assigneeId'];
          _save(items, modified);
          if (payload['assigneeId'] != previousAssignee) {
            _notifyAssignment(MarketRecord(payload));
          }
          if (id == null && payload['purchased'] != true) {
            _rememberFood(MarketRecord(payload));
          }
          _logList(
            payload['listId'],
            payload['purchased'] == true
                ? "Đã mua ${payload['name']}"
                : id == null
                ? "Đã thêm ${payload['name']}"
                : "Đã cập nhật ${payload['name']}",
            "${payload['quantity']} ${payload['unit']}",
          );
        }
      case 'item.add-shortages':
        _addShortages(MarketRecord(payload));
      case 'fridge.save':
        if (payload['sourcePurchaseId'] case final String purchaseId) {
          if (!_importedPurchases.add(purchaseId)) return;
        }
        _save(_fridge, payload);
      case 'fridge.consume':
        final row = _find(_fridge, id);
        final quantity = payload['quantity'] as num;
        final remaining = (row['quantity'] as num) - quantity;
        if (remaining < 0) {
          throw ArgumentError('Số lượng lớn hơn số còn trong tủ.');
        }
        _usage.add({
          ...row,
          'quantity': quantity,
          'kind': payload['kind'],
          'date': payload['date'] ?? _date(0),
          'reason': payload['reason'],
        });
        row['quantity'] = remaining;
        if (remaining == 0) _fridge.remove(row);
      case 'fridge.delete':
        _fridge.removeWhere((row) => row['id'] == id);
      case 'recipe.save':
        _save(_recipes, {
          'creatorId': _userId,
          'saved': true,
          'match': 0,
          ...payload,
        });
      case 'recipe.favorite':
        _find(_recipes, id)['saved'] = payload['saved'];
      case 'recipe.delete':
        _recipes.removeWhere((row) => row['id'] == id);
        _meals.removeWhere((row) => row['recipeId'] == id);
      case 'meal.plan.save':
        _requireOwner();
        for (final dish in _submittedDishes(MarketRecord(payload))) {
          final values = plannedDishPayload(dish);
          final existing = _dishes(values)
              .where((row) => row['recipeId'] == dish.recipeId)
              .firstOrNull;
          _save(_meals, {...values, 'id': existing?['id']});
        }
      case 'meal.add':
        final recipeIds = (payload['recipeIds'] as List<Object?>)
            .map((id) => _find(_recipes, id)['id'])
            .toSet();
        final servings = payload['servings'];
        for (final current in _dishes(payload)) {
          if (recipeIds.remove(current['recipeId']) && servings is int) {
            current['servings'] = servings;
          }
        }
        for (final recipeId in recipeIds) {
          _save(_meals, {
            'date': payload['date'],
            'slot': payload['slot'],
            'recipeId': recipeId,
            if (servings is int) 'servings': servings,
          });
        }
      case 'meal.save':
        final current = id == null
            ? _dishes(payload).firstOrNull
            : _find(_meals, id);
        final recipeId = _find(_recipes, payload['recipeId'])['id'];
        if (_dishes(payload).any(
          (dish) =>
              dish['recipeId'] == recipeId && dish['id'] != current?['id'],
        )) {
          throw StateError('Món này đã có trong bữa ăn.');
        }
        _save(_meals, {...payload, 'id': current?['id']});
      case 'meal.delete':
        _meals.removeWhere((row) => row['id'] == id);
      case 'family.create':
        _family = {
          'id': 'demo-family',
          'name': payload['name'],
          'description': payload['description'],
          'isOwner': true,
          'ownerId': _userId,
          'inviteCode': 'FAMILY2026',
          'members': <MarketJson>[
            {'id': _userId, 'name': 'Minh Anh'},
          ],
        };
        _pending = null;
      case 'family.join':
        _pending = 'Gia đình demo';
      case 'family.cancel':
        _pending = null;
      case 'family.rename':
        _family?['name'] = payload['name'];
      case 'family.remove':
        (_family?['members'] as List<Object?>?)?.removeWhere(
          (row) => MarketRecord.decode(row).id == payload['memberId'],
        );
      case 'family.rotate':
        _family?['inviteCode'] = 'FAMILY${++_sequence}';
      case 'family.invite':
        _family?['lastInvitedEmail'] = payload['email'];
      case 'family.leave':
        _family = null;
      case 'family.transfer':
        _family?['ownerId'] = payload['memberId'];
        _family?['isOwner'] = false;
      case 'preferences.save':
        _settings = {...payload};
      default:
        throw UnsupportedError('Thao tác chỉ hỗ trợ với Backend thật.');
    }
  }

  @override
  Future<MarketRecord> report(String from, String to) async {
    bool within(Object? value) =>
        value is String &&
        value.compareTo(from) >= 0 &&
        value.compareTo(to) <= 0;
    final items = _lists
        .expand((list) => list['items'] as List<MarketJson>)
        .where((row) => within(row['purchasedAt']));
    final usage = _usage.where((row) => within(row['date']));
    final categories = <String, num>{};
    for (final item in items) {
      if (item['cost'] case final num cost) {
        final key = item['category'] as String;
        categories.update(key, (value) => value + cost, ifAbsent: () => cost);
      }
    }
    return MarketRecord({
      'total': categories.values.fold<num>(0, (sum, value) => sum + value),
      'missingPrices': items.where((row) => row['cost'] == null).length,
      'usedCount': usage.where((row) => row['kind'] == 'used').length,
      'wasteCount': usage.where((row) => row['kind'] == 'waste').length,
      'spending': [
        for (final entry in categories.entries)
          {'category': entry.key, 'total': entry.value},
      ],
      'consumption': [
        for (final row in usage)
          {
            'category': row['category'],
            'unit': row['unit'],
            'used': row['kind'] == 'used' ? row['quantity'] : 0,
            'waste': row['kind'] == 'waste' ? row['quantity'] : 0,
          },
      ],
    });
  }
}
