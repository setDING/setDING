import 'package:chordpro/chordpro.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/song_header.dart';
import '../render/song_view.dart';

/// The live preview next to (or behind a tab of) the ChordPro editor
/// (ADR-0003). Tapping a line or section shows its source in the editor.
class SongEditorPreview extends ConsumerWidget {
  const SongEditorPreview({super.key, required this.song, required this.onTap});

  final Song song;

  /// A line or section was tapped: the editor shows its source.
  final ValueChanged<SourceTap> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (notation, fontSize, style, superscript) = ref.watch(
      settingsProvider.select(
        (s) => (s.notation, s.fontSize, s.chordStyle, s.chordSuperscript),
      ),
    );
    final formatter = ChordFormatter.forSong(
      song,
      notation: notation,
      style: style,
      superscript: superscript,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SongHeader(
            title: song.title ?? AppLocalizations.of(context).untitled,
            artist: song.artist,
            song: song,
            formatter: formatter,
          ),
          const SizedBox(height: 16),
          SongBody(
            song: song,
            options: SongRenderOptions(
              formatter: formatter,
              fontSize: fontSize,
              onElementTap: (tap) {
                // On narrow screens, switch to the editor tab first.
                DefaultTabController.maybeOf(context)?.index = 0;
                onTap(tap);
              },
            ),
          ),
        ],
      ),
    );
  }
}
