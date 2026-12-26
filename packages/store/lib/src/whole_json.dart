import 'dart:convert';

/// Reads what the store wrote as JSON in one of its own columns. A number that
/// is not whole is refused: an amount never goes through floating point
/// (`FND-002`), and so is what is no object.
Map<String, Object?> readWholeJson(String json) =>
    switch (jsonDecode(json, reviver: _whole)) {
      final Map<String, Object?> object => object,
      _ => throw const FormatException('no object'),
    };

/// A set of texts kept in one column.
Set<String> readTexts(String? json) => json == null
    ? const {}
    : {
        for (final text in jsonDecode(json, reviver: _whole) as List<Object?>)
          text! as String,
      };

/// Null for an empty one.
String? writeTexts(Set<String> texts) =>
    texts.isEmpty ? null : jsonEncode([...texts]..sort());

Object? _whole(Object? key, Object? value) => switch (value) {
  null || bool() || int() || String() || List() || Map() => value,
  _ => throw FormatException('not a whole number in "$key"'),
};
