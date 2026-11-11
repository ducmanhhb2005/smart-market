import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smart_market/core/network/json.dart';

part 'paginated.freezed.dart';
part 'paginated.g.dart';

/// A page of results, matching the backend list response
/// `{items, page, limit, total, totalPages}` (`?page=&limit=`, limit ≤ 100).
@Freezed(genericArgumentFactories: true)
abstract class Paginated<T> with _$Paginated<T> {
  const factory Paginated({
    required List<T> items,
    required int page,
    required int limit,
    required int total,
    required int totalPages,
  }) = _Paginated<T>;

  const Paginated._();

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) => _$PaginatedFromJson(json, fromJsonT);

  /// A decoder for `HttpClient`, given the item DTO's `fromJson`:
  /// `decode: Paginated.decoder(FoodResponse.fromJson)`.
  static Paginated<T> Function(Object? json) decoder<T>(
    T Function(Map<String, dynamic> json) itemFromJson,
  ) {
    return (json) => Paginated.fromJson(
      asJsonMap(json),
      (item) => itemFromJson(asJsonMap(item)),
    );
  }

  /// Whether a next page exists.
  bool get hasMore => page < totalPages;
}

/// Page request sent as `?page=&limit=`.
@freezed
abstract class PageRequest with _$PageRequest {
  const factory PageRequest({@Default(1) int page, @Default(20) int limit}) =
      _PageRequest;

  factory PageRequest.fromJson(Map<String, dynamic> json) =>
      _$PageRequestFromJson(json);

  /// The backend rejects a larger `limit`.
  static const maxLimit = 100;
}
