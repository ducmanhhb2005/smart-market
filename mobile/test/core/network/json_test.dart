import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/json.dart';

void main() {
  String nameOf(Map<String, dynamic> json) => json['name']! as String;

  test('asJsonMap accepts objects and rejects anything else', () {
    expect(asJsonMap({'a': 1}), {'a': 1});
    expect(() => asJsonMap([1]), throwsFormatException);
    expect(() => asJsonMap(null), throwsFormatException);
  });

  test('jsonObject decodes one DTO', () {
    expect(jsonObject(nameOf)({'name': 'Sữa'}), 'Sữa');
    expect(() => jsonObject(nameOf)('Sữa'), throwsFormatException);
  });

  test('jsonList decodes an array of DTOs', () {
    final decode = jsonList(nameOf);

    expect(
      decode([
        {'name': 'Sữa'},
        {'name': 'Trứng'},
      ]),
      ['Sữa', 'Trứng'],
    );
    expect(decode(<Object?>[]), isEmpty);
  });

  test('jsonList rejects a non-array, or an item that is not an object', () {
    final decode = jsonList(nameOf);

    expect(() => decode({'items': <Object?>[]}), throwsFormatException);
    expect(() => decode([1]), throwsFormatException);
  });
}
