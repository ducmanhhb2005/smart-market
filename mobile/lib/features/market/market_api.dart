import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/market/market_demo.dart';
import 'package:smart_market/features/market/market_model.dart';

export 'package:smart_market/features/market/market_model.dart';

class HttpMarketApi implements MarketApi {
  const HttpMarketApi(this._http);

  final HttpClient _http;

  @override
  Future<MarketRecord> load() =>
      _http.get('/market', decode: MarketRecord.decode);

  @override
  Future<MarketRecord> suggest(
    String prompt, {
    List<String> previous = const [],
    int variation = 0,
  }) => _http.post(
    '/market/ai/suggest',
    body: {'prompt': prompt, 'previous': previous},
    decode: MarketRecord.decode,
  );

  @override
  Future<void> act(String action, MarketJson payload) => _http.post(
    '/market/actions',
    body: {'action': action, 'payload': payload},
    decode: ignoreBody,
  );

  @override
  Future<MarketRecord> report(String from, String to) => _http.get(
    '/market/report',
    params: {'from': from, 'to': to},
    decode: MarketRecord.decode,
  );

  @override
  Future<void> saveRecipeWithPhoto(MarketJson payload, Uint8List photo) =>
      _http.post(
        '/market/recipes/photo',
        body: FormData.fromMap({
          'recipe': jsonEncode(payload),
          'photo': MultipartFile.fromBytes(photo, filename: 'recipe-photo'),
        }),
        decode: ignoreBody,
      );

  @override
  Future<Uint8List> image(String id) => _http.get(
    '/market/images/$id',
    decode: (value) => base64Decode(MarketRecord.decode(value).text('data')),
  );
}

final marketApiProvider = Provider<MarketApi>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (ref.watch(appConfigProvider).useFakeApi) {
    return DemoMarketApi(userId ?? '');
  }
  return HttpMarketApi(ref.watch(httpClientProvider));
});

final marketProvider = FutureProvider.autoDispose<MarketRecord>((ref) {
  ref.refetchOnResume();
  return ref.watch(marketApiProvider).load();
});

final marketReportProvider = FutureProvider.autoDispose
    .family<MarketRecord, (String, String)>((ref, dates) {
      ref.refetchOnResume();
      return ref.watch(marketApiProvider).report(dates.$1, dates.$2);
    });

final marketImageProvider = FutureProvider.autoDispose
    .family<Uint8List, String>(
      (ref, id) => ref.watch(marketApiProvider).image(id),
    );
