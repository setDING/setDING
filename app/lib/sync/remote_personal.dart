/// Personal data as a sync backend delivers it (ADR-0006): adjustments,
/// annotations and settings.
library;

import 'package:flutter/foundation.dart';

import '../midi/midi_message.dart';

/// Personal adjustments of a user for a song as stored on the server
/// (ADR-0020); [data] holds the fields of layer 3 (ADR-0006), [midi] the
/// keyboard program in its own field (ADR-0039) and [midiPrograms] the
/// programs per device profile (ADR-0042).
@immutable
class RemoteOverlay {
  const RemoteOverlay({
    required this.id,
    required this.userId,
    required this.songId,
    this.data = const {},
    this.midi,
    this.midiPrograms,
    this.changedKeys,
    this.revision = 0,
    this.deleted = false,
  });

  final String id;
  final String userId;
  final String songId;
  final Map<String, dynamic> data;

  /// Sent with an update: the keys of [data], and `midi` and
  /// `midi_programs`, that changed on this device; the server keeps its
  /// values of the others (#2028). Null = everything.
  final Set<String>? changedKeys;

  /// Keyboard program (`overlays.midi`); a separate field, so clients
  /// that only push [data] leave it untouched (ADR-0039).
  final MidiProgram? midi;

  /// Keyboard programs per device profile (`overlays.midi_programs`,
  /// ADR-0042); null = never written. v0.16.0 clients leave it untouched.
  final MidiPrograms? midiPrograms;
  final int revision;
  final bool deleted;
}

/// Freehand annotations of a user on a song as stored on the server
/// (ADR-0032): one record per user, song and target (the ChordPro text, or
/// the PDF attachment [attachmentId]); [data] maps stroke IDs to strokes or
/// tombstones. An update is merged per stroke ID by the server.
@immutable
class RemoteAnnotations {
  const RemoteAnnotations({
    required this.id,
    required this.userId,
    required this.songId,
    this.attachmentId,
    this.data = const {},
    this.revision = 0,
    this.deleted = false,
  });

  final String id;
  final String userId;
  final String songId;

  /// Null for the ChordPro text.
  final String? attachmentId;
  final Map<String, dynamic> data;
  final int revision;
  final bool deleted;
}

/// Personal settings of a user as stored on the server (ADR-0027); [data]
/// holds the personal settings (layer 4a) by key.
@immutable
class RemoteUserSettings {
  const RemoteUserSettings({
    required this.id,
    required this.userId,
    this.data = const {},
    this.revision = 0,
  });

  final String id;
  final String userId;
  final Map<String, dynamic> data;
  final int revision;
}
