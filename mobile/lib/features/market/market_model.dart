import 'dart:typed_data';

import 'package:smart_market/core/network/json.dart';

typedef MarketJson = Map<String, Object?>;

class MarketRecord {
  const MarketRecord(this.json);

  factory MarketRecord.decode(Object? raw) => MarketRecord(asJsonMap(raw));

  final MarketJson json;
  String get id => text('id');
  String get name => text('name');
  String text(String key) => json[key] as String? ?? '';
  num number(String key) => json[key] as num? ?? 0;
  bool flag(String key) => json[key] == true;

  MarketRecord? child(String key) {
    final value = json[key];
    return value == null ? null : MarketRecord.decode(value);
  }

  List<MarketRecord> rows(String key) {
    final values = json[key] as List<Object?>? ?? const [];
    return values.map(MarketRecord.decode).toList();
  }
}

abstract interface class MarketApi {
  Future<MarketRecord> load();
  Future<MarketRecord> suggest(
    String prompt, {
    List<String> previous = const [],
    int variation = 0,
  });
  Future<void> act(String action, MarketJson payload);
  Future<MarketRecord> report(String from, String to);
  Future<void> saveRecipeWithPhoto(MarketJson payload, Uint8List photo);
  Future<Uint8List> image(String id);
}
