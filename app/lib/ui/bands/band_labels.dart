import 'package:material_ui/material_ui.dart';

import '../../data/band_role.dart';
import '../../data/band_view.dart';
import '../../l10n/generated/app_localizations.dart';

/// Name of a band; the local library is shown as "On this device".
String bandLabel(AppLocalizations l10n, BandView band) =>
    band.isLocal ? l10n.bandLocal : band.name;

/// Band roles (ADR-0023): the band `admin` is shown as leader.
String roleLabel(AppLocalizations l10n, BandRole role) => switch (role) {
  BandRole.admin => l10n.bandRoleLeader,
  BandRole.planner => l10n.bandRolePlanner,
  BandRole.member => l10n.bandRoleMember,
};

/// Organization roles (ADR-0023).
String orgRoleLabel(AppLocalizations l10n, OrgRole role) => switch (role) {
  OrgRole.admin => l10n.bandRoleAdmin,
  OrgRole.librarian => l10n.orgRoleLibrarian,
  OrgRole.member => l10n.bandRoleMember,
};

/// The user's role in a band; organization admins outside the band are
/// shown as such, and a band seen through set lineups as *Substitute*
/// (ADR-0061).
String bandRoleLabel(AppLocalizations l10n, BandView band) => band.substitute
    ? l10n.lineupSubstitute
    : band.role == null
    ? l10n.bandRoleOrgAdmin
    : roleLabel(l10n, band.role!);

/// The role of a person at the end of their row (#1568): a small tag, shown
/// only for a role above *Member*, so the people with more rights stand out.
class RoleTag extends StatelessWidget {
  const RoleTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
