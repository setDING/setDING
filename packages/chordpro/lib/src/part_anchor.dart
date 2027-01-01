/// Where a personal note on a part of a song hangs in the song map
/// (ADR-0091).
library;

import 'sequence.dart';

/// A place in the song map: a part at the time it is played ("the second
/// chorus"), or with [time] null every part of its kind ("every chorus").
class PartAnchor {
  const PartAnchor(this.part, {this.name = '', this.number, this.time});

  final SequencePart part;

  /// Name in lower case of a part of its own (`coda`), whose name is its
  /// kind; empty for the known parts.
  final String name;

  /// Number of the section that is played, e.g. 2 for the second verse.
  final int? number;

  /// The first, second, … time the part is played, from 1; null = every
  /// part of the kind.
  final int? time;

  /// The anchor for every part of this kind.
  PartAnchor get every => PartAnchor(part, name: name);

  bool get isEvery => time == null;

  /// The part as a sequence item, to name it.
  SequenceItem get item => SequenceItem(
    code: part == SequencePart.other && name.isNotEmpty
        ? '${name[0].toUpperCase()}${name.substring(1)}'
        : '${sequenceAbbreviations[part] ?? part.name}${number ?? ''}',
    part: part,
    number: number,
  );

  /// The stored form: `chorus` (every one), `verse|2|1`, `chorus||2`,
  /// `other:coda||1`.
  String get key {
    final kind = part == SequencePart.other ? 'other:$name' : part.name;
    return time == null ? kind : '$kind|${number ?? ''}|$time';
  }

  /// Reads a [key]; null when it is none, e.g. one of a newer app.
  static PartAnchor? parse(String key) {
    final fields = key.split('|');
    if (fields.length != 1 && fields.length != 3) return null;
    final kind = fields.first;
    final other = kind.startsWith('other:');
    final name = other ? kind.substring('other:'.length) : '';
    final part = other ? SequencePart.other : _parts[kind];
    if (part == null || (other && name.isEmpty)) return null;
    if (fields.length == 1) return PartAnchor(part, name: name);
    final number = int.tryParse(fields[1]);
    final time = int.tryParse(fields[2]);
    if (time == null || time < 1) return null;
    if (number == null && fields[1].isNotEmpty) return null;
    return PartAnchor(part, name: name, number: number, time: time);
  }

  @override
  bool operator ==(Object other) => other is PartAnchor && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'PartAnchor($key)';
}

final _parts = {
  for (final part in SequencePart.values)
    if (part != SequencePart.other) part.name: part,
};
