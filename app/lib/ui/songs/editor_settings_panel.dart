import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../settings/editor_settings.dart';
import '../widgets/side_panel.dart';

/// The settings of the editor next to its text, which follows at once
/// (#1893).
class EditorSettingsPanel extends StatelessWidget {
  const EditorSettingsPanel({super.key, required this.sampleStyle});

  /// The style of the editor's text, for a sample where the panel covers the
  /// text (phones); null without one.
  final TextStyle? sampleStyle;

  @override
  Widget build(BuildContext context) => SidePanel(
    icon: Icons.tune,
    title: AppLocalizations.of(context).editorSettings,
    children: [
      ListTileTheme.merge(
        contentPadding: EdgeInsets.zero,
        child: EditorSettings(
          sample: sampleStyle == null
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'A[G]mazing [C]grace',
                    key: const ValueKey('editor-settings-sample'),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: sampleStyle,
                  ),
                ),
        ),
      ),
    ],
  );
}
