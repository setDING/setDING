import 'package:drift/drift.dart';

import 'database.dart';

/// Which accounts of this device see which bands only as a substitute
/// (ADR-0061, ADR-0078 #1604).

/// The entries that count for [userId]: their own and those without an
/// account, from before schema 53.
Expression<bool> substituteOf(SubstituteBands s, String userId) =>
    s.userId.isIn([userId, '']);

/// The bands [userId] sees as a substitute by the last answer of the lineup
/// route. A band the person is a member or organization admin of is not
/// among them once they synced.
Future<Set<String>> substituteBandsOf(AppDatabase db, String userId) async => {
  for (final s in await (db.select(
    db.substituteBands,
  )..where((s) => substituteOf(s, userId))).get())
    s.bandId,
};

/// Forgets what [userId] sees as a substitute, when the account leaves the
/// device. The sets stay until the next sync of another account cleans up.
Future<void> forgetSubstituteBands(AppDatabase db, String userId) =>
    (db.delete(db.substituteBands)..where((s) => s.userId.equals(userId))).go();
