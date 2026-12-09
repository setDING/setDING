import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sync/auth_providers.dart';
import 'band_providers.dart';
import 'database.dart';
import 'other_band_sets.dart';
import 'storage_providers.dart';

/// The stored sets of the other bands of [userId]'s organizations
/// (ADR-0081); [OtherBandSets.empty] before the first sync that fetched
/// them.
Stream<OtherBandSets> watchOtherBandSets(AppDatabase db, String userId) =>
    (db.select(
      db.otherBandSetsCache,
    )..where((c) => c.userId.equals(userId))).watchSingleOrNull().map(
      (row) => row == null
          ? OtherBandSets.empty
          : OtherBandSets.decode(row.data, fetchedAt: row.fetchedAt),
    );

/// Forgets the sets of other bands of [userId], when the account leaves the
/// device (ADR-0078).
Future<void> forgetOtherBandSets(AppDatabase db, String userId) => (db.delete(
  db.otherBandSetsCache,
)..where((c) => c.userId.equals(userId))).go();

/// The sets of the other bands of the organization [organizationId] the
/// signed-in account sees (ADR-0081); empty when signed out.
final otherBandSetsProvider = StreamProvider.autoDispose
    .family<OtherBandSets, String>((ref, organizationId) {
      final userId = ref.watch(authProvider.select((u) => u?.id));
      if (userId == null) return Stream.value(OtherBandSets.empty);
      return watchOtherBandSets(
        ref.watch(databaseProvider),
        userId,
      ).map((all) => all.ofOrganization(organizationId));
    });

/// Per song of the current band's library, the sets of the organization's
/// other bands within four weeks before or after today (ADR-0081 §7); empty
/// for who does not plan the current band's sets.
final otherBandGigsProvider =
    Provider.autoDispose<Map<String, List<OtherBandGig>>>((ref) {
      final band = ref.watch(currentBandProvider);
      if (!band.canSeeOtherBandSets) return const {};
      final data = ref
          .watch(otherBandSetsProvider(band.organizationId ?? ''))
          .value;
      if (data == null) return const {};
      return data.gigsAround(DateTime.now());
    });
