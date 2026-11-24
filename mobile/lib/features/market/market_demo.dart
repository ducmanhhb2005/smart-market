import 'dart:convert';
import 'dart:typed_data';

import 'package:smart_market/features/market/market_model.dart';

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
        {'name': 'Rau cải', 'quantity': 2, 'unit': 'bó', 'available': true},
      ],
      'instructions':
          'Rửa sạch rau. Đun nước sôi rồi cho rau vào và nêm vừa ăn.',
    });
    _meals.add({
      'id': 'meal',
      'date': today,
      'slot': 'dinner',
      'recipeId': 'soup',
    });
  }

  final String _userId;
  late MarketJson? _family;
  String? _pending;
  final List<MarketJson> _lists = [];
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
    'category': 'Rau củ',
    'purchasedAt': purchased ? _date(0) : null,
    'assigneeId': _userId,
    'cost': purchased ? 20000 : null,
  };

  @override
  Future<MarketRecord> load() async {
    final until = _date(_settings['reminderDays'] as int);
    final notices = <MarketJson>[
      if (_settings['expiry'] == true)
        for (final row in _fridge)
          if ((row['expiresOn'] as String).compareTo(until) <= 0)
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
      'notifications': notices,
      'settings': _settings,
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

  MarketJson _find(List<MarketJson> rows, Object? id) =>
      rows.firstWhere((row) => row['id'] == id);

  void _save(List<MarketJson> rows, MarketJson values) {
    if (values['id'] case final String id) {
      _find(rows, id).addAll(values);
    } else {
      rows.add({...values, 'id': 'demo-${_sequence++}'});
    }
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
      case 'list.delete':
        _lists.removeWhere((row) => row['id'] == id);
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
          if (payload['assigneeId'] == _userId) {
            _activity.add({
              'id': 'notice-${_sequence++}',
              'date': _date(0),
              'kind': 'assignment',
              'title': "Bạn được giao mua ${payload['name']}",
              'detail': 'Danh sách mua sắm',
            });
          }
          _save(items, modified);
        }
      case 'fridge.save':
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
          'date': _date(0),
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
      case 'meal.save':
        _meals.removeWhere(
          (row) =>
              row['date'] == payload['date'] && row['slot'] == payload['slot'],
        );
        _save(_meals, payload);
      case 'meal.delete':
        _meals.removeWhere((row) => row['id'] == id);
      case 'family.create':
        _family = {
          'id': 'demo-family',
          'name': payload['name'],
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
