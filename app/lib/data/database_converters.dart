/// Column converters of the local database and the stored chord view.
library;

import 'dart:convert';

import 'package:chordpro/chordpro.dart' show ChordView;
import 'package:drift/drift.dart';

import '../midi/midi_message.dart';
import 'part_notes.dart';
import 'played_values.dart';

/// The chord view stored as [view] by name, reconciled with the Nashville
/// flag [legacy] that older app versions read and write (ADR-0055): an
/// older version only turns the flag on or off, so a flag that is off means
/// chord names, and a flag that is on with no numbers view means Nashville
/// numbers. Null when neither is set.
ChordView? chordViewOf(Object? view, Object? legacy) {
  final named = ChordView.values.asNameMap()[view];
  return switch (legacy) {
    false => ChordView.chords,
    true when named == null || named == ChordView.chords => ChordView.nashville,
    _ => named,
  };
}

/// Stores a [MidiProgram] as its JSON (ADR-0039); a value that cannot be
/// read is no program.
class MidiProgramConverter extends TypeConverter<MidiProgram?, String?> {
  const MidiProgramConverter();

  @override
  MidiProgram? fromSql(String? fromDb) {
    if (fromDb == null) return null;
    try {
      return MidiProgram.fromJson(jsonDecode(fromDb));
    } on FormatException {
      return null;
    }
  }

  @override
  String? toSql(MidiProgram? value) =>
      value == null ? null : jsonEncode(value.toJson());
}

/// Stores a list of user IDs as a JSON array (a set's lineup, ADR-0061); a
/// value that cannot be read is nobody.
class UserIdsConverter extends TypeConverter<List<String>, String> {
  const UserIdsConverter();

  @override
  List<String> fromSql(String fromDb) {
    try {
      final json = jsonDecode(fromDb);
      return json is List
          ? [
              for (final id in json)
                if (id is String) id,
            ]
          : [];
    } on FormatException {
      return const [];
    }
  }

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Stores [PlayedValues] as their JSON (ADR-0046); a value that cannot be
/// read counts as not frozen.
class PlayedValuesConverter extends TypeConverter<PlayedValues?, String?> {
  const PlayedValuesConverter();

  @override
  PlayedValues? fromSql(String? fromDb) {
    if (fromDb == null) return null;
    try {
      final json = jsonDecode(fromDb);
      return json is Map<String, dynamic> ? PlayedValues.fromJson(json) : null;
    } on FormatException {
      return null;
    }
  }

  @override
  String? toSql(PlayedValues? value) =>
      value == null ? null : jsonEncode(value.toJson());
}

/// Stores [MidiPrograms] as their JSON (ADR-0042); null = never written
/// (a v0.16.0 program in `midi` still counts), a value that cannot be read
/// is no program.
class MidiProgramsConverter extends TypeConverter<MidiPrograms?, String?> {
  const MidiProgramsConverter();

  @override
  MidiPrograms? fromSql(String? fromDb) {
    if (fromDb == null) return null;
    try {
      return MidiPrograms.fromJson(jsonDecode(fromDb)) ?? const MidiPrograms();
    } on FormatException {
      return const MidiPrograms();
    }
  }

  @override
  String? toSql(MidiPrograms? value) =>
      value == null ? null : jsonEncode(value.toJson());
}

/// Stores [PartNotes] as their JSON (ADR-0091); no notes, or a value that
/// cannot be read, are null.
class PartNotesConverter extends TypeConverter<PartNotes?, String?> {
  const PartNotesConverter();

  @override
  PartNotes? fromSql(String? fromDb) {
    if (fromDb == null) return null;
    try {
      return PartNotes.fromJson(jsonDecode(fromDb));
    } on FormatException {
      return null;
    }
  }

  @override
  String? toSql(PartNotes? value) =>
      value == null || value.isEmpty ? null : jsonEncode(value.toJson());
}

/// Stores a list of dates as a JSON array of milliseconds since the epoch
/// (the plays of a song by a band, ADR-0046); a value that cannot be read
/// is no date.
class DatesConverter extends TypeConverter<List<DateTime>, String> {
  const DatesConverter();

  @override
  List<DateTime> fromSql(String fromDb) {
    try {
      final json = jsonDecode(fromDb);
      return json is List
          ? [
              for (final ms in json)
                if (ms is int) DateTime.fromMillisecondsSinceEpoch(ms),
            ]
          : [];
    } on FormatException {
      return [];
    }
  }

  @override
  String toSql(List<DateTime> value) =>
      jsonEncode([for (final d in value) d.millisecondsSinceEpoch]);
}

/// Dates as a JSON list of UTC ISO strings, read back as local times
/// (the further dates of a set, ADR-0088); entries that are not dates are
/// left out.
class GigDatesConverter extends TypeConverter<List<DateTime>, String> {
  const GigDatesConverter();

  @override
  List<DateTime> fromSql(String fromDb) {
    try {
      final json = jsonDecode(fromDb);
      return json is List
          ? [
              for (final d in json)
                if (d is String) ?DateTime.tryParse(d)?.toLocal(),
            ]
          : [];
    } on FormatException {
      return const [];
    }
  }

  @override
  String toSql(List<DateTime> value) =>
      jsonEncode([for (final d in value) d.toUtc().toIso8601String()]);
}
