import 'dart:convert';

/// Reads what the store wrote as JSON in one of its own columns. A number that
/// is not whole is refused: an amount never goes through floating point
/// (`FND-002`).
Map<String, Object?> readWholeJson(String json) =>
    jsonDecode(json, reviver: _whole) as Map<String, Object?>;

Object? _whole(Object? key, Object? value) => switch (value) {
  null || bool() || int() || String() || List() || Map() => value,
  _ => throw FormatException('not a whole number in "$key"'),
};
