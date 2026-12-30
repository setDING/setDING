import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

/// Personal adjustments, annotations, settings (ADR-0006) and band arrangements on PocketBase.
mixin PocketBasePersonal on PocketBaseSession {
  @override
  Future<List<RemoteOverlay>> pullOverlays(int since) async => [
    for (final r in await recordsSince(
      'overlays',
      'user',
      currentUser?.id ?? '',
      since,
    ))
      from.overlay(r),
  ];

  @override
  Future<RemoteOverlay> pushOverlay(
    RemoteOverlay overlay, {
    required bool create,
  }) => signedIn(() async {
    final changed = create ? null : overlay.changedKeys;
    final body = {
      // Always whole, for a server that does not know `data_keys` yet.
      'data': overlay.data,
      'data_keys': ?changed?.toList(),
      if (changed == null || changed.contains('midi'))
        'midi': overlay.midi?.toJson(),
      if (changed == null || changed.contains('midi_programs'))
        'midi_programs': overlay.midiPrograms?.toJson(),
      'deleted': overlay.deleted,
    };
    return from.overlay(
      create
          ? await pb
                .collection('overlays')
                .create(
                  body: {
                    'id': overlay.id,
                    'user': overlay.userId,
                    'song': overlay.songId,
                    ...body,
                  },
                )
          : await pb.collection('overlays').update(overlay.id, body: body),
    );
  });

  @override
  Future<List<RemoteAnnotations>> pullAnnotations(int since) async => [
    for (final r in await recordsSince(
      'annotations',
      'user',
      currentUser?.id ?? '',
      since,
    ))
      from.annotations(r),
  ];

  @override
  Future<RemoteAnnotations> pushAnnotations(
    RemoteAnnotations annotations, {
    required bool create,
  }) => signedIn(() async {
    final body = {'data': annotations.data};
    return from.annotations(
      create
          ? await pb
                .collection('annotations')
                .create(
                  body: {
                    'id': annotations.id,
                    'user': annotations.userId,
                    'song': annotations.songId,
                    'attachment': ?annotations.attachmentId,
                    ...body,
                  },
                )
          : await pb
                .collection('annotations')
                .update(annotations.id, body: body),
    );
  });

  @override
  Future<RemoteUserSettings?> pullUserSettings(int since) async {
    final records = await recordsSince(
      'user_settings',
      'user',
      currentUser?.id ?? '',
      since,
    );
    return records.isEmpty ? null : from.userSettings(records.last);
  }

  @override
  Future<RemoteUserSettings> pushUserSettings(
    RemoteUserSettings settings, {
    required bool create,
  }) => signedIn(() async {
    return from.userSettings(
      create
          ? await pb
                .collection('user_settings')
                .create(
                  body: {
                    'id': settings.id,
                    'user': settings.userId,
                    'data': settings.data,
                  },
                )
          : await pb
                .collection('user_settings')
                .update(settings.id, body: {'data': settings.data}),
    );
  });

  @override
  Future<List<RemoteArrangement>> pullArrangements(
    String bandId,
    int since,
  ) async => [
    for (final r in await recordsSince('arrangements', 'band', bandId, since))
      from.arrangement(r),
  ];

  @override
  Future<RemoteArrangement> pushArrangement(
    RemoteArrangement arrangement, {
    required bool create,
  }) => signedIn(() async {
    final body = {
      'transpose': arrangement.transpose,
      'sequence': arrangement.sequence ?? '',
      'tempo': arrangement.tempo ?? 0,
      'deleted': arrangement.deleted,
    };
    return from.arrangement(
      create
          ? await pb
                .collection('arrangements')
                .create(
                  body: {
                    'id': arrangement.id,
                    'band': arrangement.bandId,
                    'song': arrangement.songId,
                    ...body,
                  },
                )
          : await pb
                .collection('arrangements')
                .update(arrangement.id, body: body),
    );
  });
}
