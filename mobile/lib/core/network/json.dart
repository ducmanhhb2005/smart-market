/// A JSON value decoded into a DTO. `HttpClient` turns any error thrown by a
/// decoder into `InvalidResponseException`.
typedef JsonDecoder<T> = T Function(Object? json);

/// Narrows a decoded JSON value to an object, or throws [FormatException].
Map<String, dynamic> asJsonMap(Object? json) {
  if (json is Map<String, dynamic>) return json;
  throw FormatException('Expected a JSON object, got ${json.runtimeType}.');
}

/// Decoder for endpoints whose body is ignored (204, or a body nobody reads):
/// `decode: ignoreBody`.
void ignoreBody(Object? json) {}

/// Builds a decoder for a single DTO from its `fromJson`:
/// `decode: jsonObject(FoodResponse.fromJson)`.
JsonDecoder<T> jsonObject<T>(T Function(Map<String, dynamic> json) fromJson) {
  return (json) => fromJson(asJsonMap(json));
}

/// Builds a decoder for an unwrapped JSON array of DTOs.
JsonDecoder<List<T>> jsonList<T>(
  T Function(Map<String, dynamic> json) fromJson,
) {
  return (json) {
    if (json is! List<Object?>) {
      throw FormatException('Expected a JSON array, got ${json.runtimeType}.');
    }
    return [for (final item in json) fromJson(asJsonMap(item))];
  };
}
