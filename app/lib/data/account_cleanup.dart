import 'package:drift/drift.dart';

import 'attachment_storage.dart';
import 'database.dart';
import 'organization_cleanup.dart';
import 'other_band_sets_providers.dart' show forgetOtherBandSets;
import 'outbox.dart';
import 'substitute_bands.dart';

/// Removes what belonged to the deleted account [userId] from this device
/// (ADR-0052): the data of every organization it could see (as after
/// closing an organization), and its personal adjustments, annotations and
/// personal settings. The local library and the signed-out settings stay.
Future<void> removeAccountData(
  AppDatabase db,
  String userId, {
  AttachmentStorage? storage,
}) async {
  for (final org in await db.select(db.organizations).get()) {
    await removeOrganizationData(db, org.id, storage: storage);
  }
  await removePersonalData(db, userId);
  await forgetSubstituteBands(db, userId);
  await forgetOtherBandSets(db, userId);
}

/// Removes what belongs to the person [userId] alone from this device: the
/// personal adjustments, annotations and personal settings, with their
/// pending changes. Songs and sets stay. Used when an account is removed
/// from a shared device and the person asks for it (ADR-0078); what was
/// synced stays in the account on the server and comes back when the person
/// signs in on this device again.
Future<void> removePersonalData(AppDatabase db, String userId) =>
    db.transaction(() async {
      await (db.delete(
        db.personalOverlays,
      )..where((o) => o.ownerId.equals(userId))).go();
      await (db.delete(
        db.annotations,
      )..where((a) => a.ownerId.equals(userId))).go();
      await (db.delete(
        db.userSettings,
      )..where((s) => s.ownerId.equals(userId))).go();
      await (db.delete(db.syncOutbox)..where(
            (o) =>
                o.userId.equals(userId) &
                o.collection.isIn(const [
                  SyncCollection.overlays,
                  SyncCollection.annotations,
                  SyncCollection.userSettings,
                ]),
          ))
          .go();
      // The next sync of the person loads everything again.
      await (db.delete(
        db.syncCursors,
      )..where((c) => c.scope.equals(userId))).go();
    });

/// Names of the organizations on this device in which [userId] is the only
/// admin; the server refuses deleting the account while there are any
/// (ADR-0052). The server checks again.
Future<List<String>> soleAdminOrganizations(
  AppDatabase db,
  String userId,
) async {
  final names = <String>[];
  for (final org in await (db.select(
    db.organizations,
  )..where((o) => o.deleted.equals(false))).get()) {
    final admins =
        await (db.select(db.orgMemberships)..where(
              (m) =>
                  m.organizationId.equals(org.id) &
                  m.role.equalsValue(OrgRole.admin),
            ))
            .get();
    if (admins.length == 1 && admins.single.userId == userId) {
      names.add(org.name);
    }
  }
  return names;
}
