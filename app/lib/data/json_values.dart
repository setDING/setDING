// Reading JSON that other people or a server wrote.
library;

/// [value] if it is a text, otherwise null: other people write the items of
/// a set through the API, and a value of the wrong type must not stop the
/// sync of everyone who reads the set.
String? textOrNull(Object? value) => value is String ? value : null;

/// [value] as a whole number, or null if it is no (finite) number, like
/// [textOrNull].
int? intOrNull(Object? value) =>
    value is num && value.isFinite ? value.toInt() : null;
