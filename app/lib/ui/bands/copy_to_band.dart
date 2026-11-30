import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/band_providers.dart';
import '../../data/band_view.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import '../widgets/section_header.dart';
import 'band_labels.dart';

/// A song library songs can be copied to: the local library or an
/// organization's library (ADR-0017).
typedef _Library = ({String id, String label, bool isLocal});

/// Shows [sections] of targets to pick from, each under its heading (none
/// for a null heading), or [noTarget] when there is nothing to pick.
Future<T?> _pick<T>(
  BuildContext context, {
  required String title,
  required String noTarget,
  required List<(String?, List<T>)> sections,
  required Widget Function(T option) tile,
}) {
  if (sections.every((s) => s.$2.isEmpty)) {
    showMessage(context, noTarget);
    return Future.value();
  }
  return showDialog<T>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final (heading, options) in sections) ...[
          if (heading != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SectionHeader(
                heading,
                padding: SectionHeader.insetPadding,
              ),
            ),
          for (final o in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, o),
              child: tile(o),
            ),
        ],
      ],
    ),
  );
}

/// Copies songs of the library [fromLibraryId] into another song library
/// the user may edit: an organization's library (shared by its bands) or
/// the local library.
Future<void> copySongsToLibrary(
  BuildContext context,
  WidgetRef ref,
  List<String> songIds, {
  required String fromLibraryId,
}) async {
  final l10n = AppLocalizations.of(context);
  final libraries = <String, _Library>{
    for (final l in ref.read(librariesProvider).value ?? const <LibraryView>[])
      if (l.id != fromLibraryId && l.canCreateSongs)
        l.id: (
          id: l.id,
          label: l.isLocal ? l10n.bandLocal : l.name,
          isLocal: l.isLocal,
        ),
  };
  final target = await _pick<_Library>(
    context,
    title: l10n.copyToLibraryTitle,
    noTarget: l10n.copyToLibraryNoTarget,
    sections: [(null, libraries.values.toList())],
    tile: (l) => ListTile(
      leading: Icon(l.isLocal ? Icons.phone_android : Icons.domain),
      title: Text(l.label),
      subtitle: Text(l.isLocal ? l10n.bandLocalHint : l10n.orgSongsShared),
    ),
  );
  if (target == null || !context.mounted) return;
  await ref.read(bandCopyProvider).copySongs(songIds, target.id);
  if (context.mounted) {
    showMessage(context, l10n.copiedSongs(songIds.length, target.label));
  }
}

/// Copies a set into another band the user may manage sets of; its songs go
/// into that band's song library (unless it is the current one). The bands
/// are grouped by organization, since a set may go into another
/// organization and band names repeat across organizations.
Future<void> copySetToBand(
  BuildContext context,
  WidgetRef ref,
  String setId,
) async {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(currentBandProvider);
  final targets = [
    for (final b in ref.read(bandsProvider).value ?? const <BandView>[])
      if (b.id != current.id && b.canManageSets) b,
  ];
  final target = await _pick<BandView>(
    context,
    title: l10n.copyToBandTitle,
    noTarget: l10n.copyToBandNoTarget,
    sections: _byOrganization(targets),
    tile: (b) => ListTile(
      leading: Icon(b.isLocal ? Icons.phone_android : Icons.groups_outlined),
      title: Text(bandLabel(l10n, b)),
      subtitle: Text(b.isLocal ? l10n.bandLocalHint : bandRoleLabel(l10n, b)),
    ),
  );
  if (target == null || !context.mounted) return;
  await ref
      .read(bandCopyProvider)
      .copySet(
        setId,
        targetBandId: target.id,
        targetLibraryId: target.libraryId,
        copySongs: target.libraryId != current.libraryId,
      );
  if (context.mounted) {
    showMessage(context, l10n.copiedSet(bandLabel(l10n, target)));
  }
}

/// [bands] grouped by organization, headed by the organization's name and
/// sorted by it; the local library comes first without a heading.
List<(String?, List<BandView>)> _byOrganization(List<BandView> bands) {
  final local = [
    for (final b in bands)
      if (b.isLocal) b,
  ];
  final byOrg = <String, List<BandView>>{};
  final names = <String, String>{};
  for (final b in bands) {
    if (b.isLocal) continue;
    final org = b.organizationId ?? '';
    (byOrg[org] ??= []).add(b);
    names[org] = b.organizationName;
  }
  final orgs = byOrg.keys.toList()
    ..sort(
      (a, b) => names[a]!.toLowerCase().compareTo(names[b]!.toLowerCase()),
    );
  return [
    if (local.isNotEmpty) (null, local),
    for (final org in orgs) (names[org], byOrg[org]!),
  ];
}
