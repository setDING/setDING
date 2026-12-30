import 'dart:async';

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:drift/drift.dart' show Value;
import 'package:chordpro/chordpro.dart' as cp show Key;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/annotation_providers.dart';
import '../../data/attachment_lookup.dart';
import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../midi/midi_connection.dart';
import '../../settings/settings.dart';
import '../songs/song_attention.dart' show songReportedIcon;
import '../render/diagram_data.dart';
import '../render/render_cache.dart';
import '../songs/midi_program_field.dart' show midiPatchShortLabel;
import '../widgets/capo_picker.dart';
import '../widgets/chord_view_picker.dart' show chordViewLabel;
import '../widgets/dialogs.dart';
import '../widgets/key_picker.dart';
import '../widgets/menu_action.dart';
import '../widgets/menu_padding.dart';
import '../widgets/note_space_picker.dart';
import '../widgets/scope_info.dart';
import '../widgets/verse_chords_picker.dart';
import 'live_beat.dart';
import 'live_chordpro_page.dart';
import 'live_hidden_parts.dart';
import 'live_item.dart';

/// The keyboard program the song [songId] wants for this device's profile
/// (ADR-0039, ADR-0042), short as in the song's program list, e.g. "A:11"
/// (#609);
/// nothing when it has none (#605).
class LiveMidiProgramLabel extends ConsumerWidget {
  const LiveMidiProgramLabel({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlay = ref.watch(overlayProvider(songId)).value;
    if (overlay == null) return const SizedBox.shrink();
    final profile = ref.watch(midiProfileProvider);
    final program = SongRepository.midiProgramsOf(
      overlay,
      profile.id,
    )[profile.id];
    if (program == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        midiPatchShortLabel(
          AppLocalizations.of(context),
          profile.toPatch(program),
        ),
        key: const Key('live-midi-program'),
        maxLines: 1,
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

/// [picker] with the badge of the set where it changes the set's key.
Widget _markedForSet(bool inSet, bool canEditSet, Widget picker) => inSet
    ? ScopeBadge(
        // A key for now is the user's own (#1602).
        scope: canEditSet ? SettingScope.set : SettingScope.personal,
        inset: -5,
        child: picker,
      )
    : picker;

/// Minimum width for the chord view toggle in the same row as the controls.
const _wideControlBar = 720.0;

/// Minimum screen width for short labels under the controls (#1463): on a
/// tablet in landscape the icons alone had to be remembered.
const labelledControlBarWidth = 1100.0;

/// A menu of the control bar that the quick button opens (#2097).
enum LiveControlMenu { key, capo, font }

/// The controls of live mode, shown on a tap in the middle of the stage
/// (ADR-0007).
class LiveControlBar extends ConsumerWidget {
  const LiveControlBar({
    super.key,
    required this.item,
    required this.index,
    required this.onOverview,
    required this.onAdjust,
    this.onAdjustClick,
    required this.onFit,
    required this.onSetKey,
    this.canEditSet = true,
    this.onUseKeyForBand,
    this.onDraw,
    this.onReport,
    this.onSync,
    this.onSendProgram,
    this.onEditProgram,
    this.onProject,
    this.projecting = false,
    this.drummerView = false,
    required this.shownHiddenParts,
    this.openMenu,
  });

  final LiveItem item;
  final int index;
  final VoidCallback onOverview;
  final Future<void> Function(SongOverlay Function(SongOverlay))? onAdjust;

  /// Changes the grouping and subdivisions of the click (#698); also where
  /// [onAdjust] is null because the song is not shown.
  final Future<void> Function(SongOverlay Function(SongOverlay))? onAdjustClick;
  final VoidCallback onFit;
  final ValueChanged<int> onSetKey;

  /// Whether the user may edit the set (ADR-0023). Otherwise the key of a
  /// set item is a key for now, on this device only (#1602), and marked so.
  final bool canEditSet;

  /// Makes the key of the set item the band's key (#1592), with its label;
  /// null for those who may not change the band's key.
  final ValueChanged<String>? onUseKeyForBand;

  /// Starts drawing mode (ADR-0032); null when the item cannot be drawn on.
  final VoidCallback? onDraw;

  /// Reports a mistake in the song (ADR-0060), from the overflow menu at
  /// the end of the bar (#1487); null without a song.
  /// Starts a sync by hand (ADR-0089), e.g. in a rehearsal; null while
  /// signed out.
  final VoidCallback? onSync;

  final VoidCallback? onReport;

  /// Sends the song's keyboard program again (ADR-0039), on a long press
  /// of the keyboard symbol.
  final Future<bool> Function()? onSendProgram;

  /// Opens the keyboard program of the song (#607), on a tap of the
  /// keyboard symbol; null hides it.
  final VoidCallback? onEditProgram;

  /// Starts the lyrics projection (ADR-0068), or shows its links while it
  /// is [projecting]; null hides the button.
  final VoidCallback? onProject;
  final bool projecting;

  /// The drummer view is shown (ADR-0026): the set list and the song map
  /// instead of the chord sheet. The font menu then changes the font of
  /// the drummer view (#1757), and the controls of the chord sheet are
  /// left out; the caller passes no [onAdjust] then.
  final bool drummerView;

  /// Opened together with the bar (#2097).
  final LiveControlMenu? openMenu;

  /// The songs whose hidden parts are shown for now (#1981).
  final ShownHiddenParts shownHiddenParts;

  /// Whether the personal settings hide parts of the song as it is shown:
  /// not in a PDF and not in the song map of the drummer view.
  bool _hidesParts(WidgetRef ref, Song parsed, SongOverlay? overlay) {
    final (keepOutside, chorusOnce) = ref.watch(
      settingsProvider.select(
        (s) => (s.showOutsideSequence, s.repeatedChorusOnce),
      ),
    );
    final attachments =
        ref.watch(attachmentsProvider(item.song!.id)).value ??
        const <AttachmentEntry>[];
    final pdf = livePdfFor(
      attachments,
      item.attachmentId ?? overlay?.liveView,
      hasChordPro: parsed.hasContent,
    );
    return pdf == null &&
        HiddenParts.of(
          parsed,
          sequence: liveSequenceOf(item, parsed),
          keepOutside: keepOutside,
          chorusOnce: chorusOnce,
        ).isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final adjust = onAdjust;
    final song = item.song;
    final overlay = song == null
        ? null
        : ref.watch(overlayProvider(song.id)).value;
    // In a set, the key is stored on the set item (the song stays
    // unchanged); a single song uses the personal transposition.
    final inSet = item.setItemId != null;
    // The band's key is the reference (ADR-0025).
    final originalKey = song?.songKey == null
        ? null
        : cp.Key.tryParse(song!.songKey!)?.transpose(item.bandTranspose);
    final deviceView = ref.watch(settingsProvider.select((s) => s.chordView));
    final parsed = song == null
        ? null
        : parseChordProCached(
            song.chordproSource,
            selectors: ref.watch(selectorsProvider),
          );
    // Labels under the controls where the screen has room (#1463); a
    // tap on a label does what its button does.
    // Set while one variant of the bar is built, see [_LabelsIfTheyFit].
    var labels = false;
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    // [shown] where the label is added later, after [labels] is reset.
    Widget labeled(
      Widget button,
      String label, {
      VoidCallback? onTap,
      bool? shown,
    }) => !(shown ?? labels)
        ? button
        // A small gap, so long labels next to each other stay apart.
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                button,
                GestureDetector(
                  onTap: onTap,
                  // The button's tooltip already names it.
                  child: ExcludeSemantics(
                    child: Text(label, style: labelStyle),
                  ),
                ),
              ],
            ),
          );
    Widget? toggle() => adjust == null || parsed == null
        ? null
        : _ChordViewToggle(
            full: labels,
            selected: overlay?.chordView ?? deviceView,
            hasKey: parsed.key != null,
            onChanged: (view) => adjust(
              (o) => o.copyWith(
                chordView: Value(view == deviceView ? null : view),
              ),
            ),
          );
    // Leaving is in the bar at the top (LiveTopBar, #1657).
    List<Widget> leading() => [
      labeled(
        IconButton(
          tooltip: l10n.liveSetOverview,
          icon: const Icon(Icons.format_list_numbered),
          onPressed: onOverview,
        ),
        l10n.liveLabelSet,
        onTap: onOverview,
      ),
      // Tap: the program (#607); long press: send it again at once, the
      // quick way on stage (ADR-0039).
      if (onEditProgram case final edit?)
        labeled(
          // No tooltip: on touch screens it would take the long press.
          Semantics(
            label: l10n.liveMidiButton,
            onLongPressHint: l10n.liveMidiSendAgain,
            child: GestureDetector(
              onLongPress: onSendProgram,
              child: IconButton(
                key: const Key('live-midi-button'),
                icon: const Icon(Icons.piano),
                onPressed: edit,
              ),
            ),
          ),
          l10n.liveLabelProgram,
          onTap: edit,
        ),
    ];
    final annotated =
        // The annotations lie on the chord sheet (#1757).
        !drummerView &&
        song != null &&
        (ref.watch(annotationCountProvider(song.id)).value ?? 0) > 0;
    final annotationsShown = ref.watch(
      settingsProvider.select((s) => s.showAnnotations),
    );
    // How verses show their chords (#518, #521), and freehand annotations
    // (ADR-0032): draw, and show or hide them.
    // The verse chords are offered for songs where a choice changes
    // something, and always to turn it off again.
    // A song without an own choice follows the setting of the device
    // (#1493).
    final deviceVerseChords = ref.watch(
      settingsProvider.select((s) => s.verseChords),
    );
    final deviceStackedChoruses = ref.watch(
      settingsProvider.select((s) => s.stackedChoruses),
    );
    final verseChords = overlay?.verseChords ?? deviceVerseChords;
    final stackedChoruses = overlay?.stackedChoruses ?? deviceStackedChoruses;
    void toggleAnnotations() => ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(showAnnotations: !annotationsShown));
    List<Widget> extraButtons() => [
      // With the extra buttons: on phones they get the row above.
      if (adjust != null &&
          parsed != null &&
          // Not for the setting of the device alone: on a song it does not
          // change there is nothing to choose.
          verseChordsOffered(
            parsed,
            overlay?.verseChords ?? VerseChords.all,
            overlay?.stackedChoruses ?? false,
          ))
        labeled(
          VerseChordsPicker(
            song: parsed,
            mode: verseChords,
            stackedChoruses: stackedChoruses,
            compact: true,
            onChanged: (mode) => adjust(
              (o) => o.copyWith(
                verseChords: Value(mode == deviceVerseChords ? null : mode),
              ),
            ),
            onStackedChorusesChanged: (on) => adjust(
              (o) => o.copyWith(
                stackedChoruses: Value(on == deviceStackedChoruses ? null : on),
              ),
            ),
          ),
          l10n.liveLabelVerses,
        ),
      if (annotated)
        labeled(
          IconButton(
            key: const Key('live-annotations-visible'),
            tooltip: annotationsShown
                ? l10n.annotationsHide
                : l10n.annotationsShow,
            icon: Icon(
              annotationsShown ? Icons.visibility : Icons.visibility_off,
            ),
            onPressed: toggleAnnotations,
          ),
          l10n.liveLabelAnnotations,
          onTap: toggleAnnotations,
        ),
      if (onDraw case final draw?)
        labeled(
          IconButton(
            key: const Key('live-annotations-draw'),
            tooltip: l10n.annotationsDraw,
            icon: const Icon(Icons.draw),
            onPressed: draw,
          ),
          l10n.liveLabelDraw,
          onTap: draw,
        ),
    ];
    // Rare actions, out of the way of the stage tools: reporting a mistake
    // is mostly done after the song (#1487), the projection started once
    // before the gig (#1489).
    // The chord diagrams of this song shown or hidden (#1501), a personal
    // adjustment: offered where the song has diagrams for the instrument,
    // and always to take a choice back.
    final diagramsWritten = parsed == null
        ? DiagramsPosition.off
        : diagramsPosition(
            parsed.diagrams,
            ref.watch(settingsProvider.select((s) => s.diagrams)),
          );
    final diagramsShown =
        overlay?.diagrams ?? diagramsWritten != DiagramsPosition.off;
    final diagramsOffered =
        adjust != null &&
        parsed != null &&
        (overlay?.diagrams != null ||
            hasDiagrams(
              parsed,
              ref.watch(
                settingsProvider.select(
                  (s) => diagramInstrumentFor(
                    s.instrument,
                    bassStrings: s.bassStrings,
                    violinChords: s.violinChords,
                  ),
                ),
              ),
              showTones: ref.watch(
                settingsProvider.select((s) => s.chordTones),
              ),
            ));
    final VoidCallback? onDiagrams = !diagramsOffered
        ? null
        : () => adjust(
            (o) => o.copyWith(
              diagrams: Value(
                diagramsChoice(shown: !diagramsShown, written: diagramsWritten),
              ),
            ),
          );
    // The hidden parts of this song shown for now (#1981).
    final VoidCallback? onHiddenParts =
        adjust != null && parsed != null && _hidesParts(ref, parsed, overlay)
        ? () => shownHiddenParts.toggle(song!.id)
        : null;
    Widget? more() {
      if (onReport == null &&
          onSync == null &&
          onProject == null &&
          onDiagrams == null &&
          onHiddenParts == null) {
        return null;
      }
      final shown = labels;
      return _MoreMenu(
        onHiddenParts: onHiddenParts,
        hiddenPartsShown: () =>
            song != null && shownHiddenParts.contains(song.id),
        onDiagrams: onDiagrams,
        diagramsShown: diagramsShown,
        onReport: onReport,
        onSync: onSync,
        onProject: onProject,
        projecting: projecting,
        wrap: (button, open) =>
            labeled(button, l10n.liveLabelMore, onTap: open, shown: shown),
      );
    }

    // The personal capo (ADR-0006, ADR-0025), next to the key: a new
    // key in rehearsal often means a new capo (#1399). Beside the key where
    // the row has room, else in the row above.
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final fitDisabled =
        ref.watch(settingsProvider.select((s) => s.autoFit)) &&
        (overlay == null || overlay.fontScale == 1.0);
    final capo = adjust == null || parsed == null
        ? null
        : _OpensWithBar(
            opens: openMenu == LiveControlMenu.capo,
            create: MenuController.new,
            open: (menu) => menu.open(),
            builder: (menu) => CapoPicker(
              controller: menu,
              compact: true,
              capoFret: overlay?.capoFret,
              songCapo: parsed.capoFret,
              formatter: ChordFormatter.forSong(
                parsed,
                // As the page shows the song (#1406).
                transpose: item.transposeWith(overlay?.transpose ?? 0),
                capo: overlay?.capoFret,
                notation: notation,
              ),
              hasKey: parsed.key != null,
              onChanged: (fret) =>
                  adjust((o) => o.copyWith(capoFret: Value(fret))),
            ),
          );
    void scaleFont(
      Future<void> Function(SongOverlay Function(SongOverlay)) adjust,
      double step,
    ) => adjust(
      (o) => o.copyWith(
        fontScale: (o.fontScale + step).clamp(
          minLiveFontScale,
          maxLiveFontScale,
        ),
      ),
    );
    // The space for notes below the sequence (ADR-0082): the setting is
    // no choice of the song, as for the verse chords.
    final noteSpaceSetting = ref.watch(
      settingsProvider.select((s) => s.noteSpace),
    );
    // One menu for the font size (#1491): it stays open for Smaller and
    // Larger, so the size changes in several steps.
    // The font of the drummer view (#1757): one value for the set list and
    // the song map of every song, on this device.
    void scaleDrumFont(double step) => ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(
            drumFontScale: (s.drumFontScale + step).clamp(
              AppSettings.minDrumFontScale,
              AppSettings.maxDrumFontScale,
            ),
          ),
        );
    Widget drumFontMenu() {
      final shown = labels;
      return _OpensWithBar(
        opens: openMenu == LiveControlMenu.font,
        create: MenuController.new,
        open: (menu) => menu.open(),
        builder: (menu) => _FontMenu(
          menu: menu,
          onSmaller: () => scaleDrumFont(-0.1),
          onLarger: () => scaleDrumFont(0.1),
          wrap: (button, open) =>
              labeled(button, l10n.liveLabelFont, onTap: open, shown: shown),
        ),
      );
    }

    Widget fontMenu(
      Future<void> Function(SongOverlay Function(SongOverlay)) adjust,
    ) {
      final shown = labels;
      return _OpensWithBar(
        opens: openMenu == LiveControlMenu.font,
        create: MenuController.new,
        open: (menu) => menu.open(),
        builder: (menu) => _FontMenu(
          menu: menu,
          onSmaller: () => scaleFont(adjust, -0.1),
          onLarger: () => scaleFont(adjust, 0.1),
          // With fitting on, 100 % is the fitted size (ADR-0007).
          onFit: fitDisabled ? null : onFit,
          noteSpace: overlay?.noteSpace ?? noteSpaceSetting,
          onNoteSpace: (space) => adjust(
            (o) => o.copyWith(
              noteSpace: Value(space == noteSpaceSetting ? null : space),
            ),
          ),
          wrap: (button, open) =>
              labeled(button, l10n.liveLabelFont, onTap: open, shown: shown),
        ),
      );
    }

    List<Widget> trailing({required bool wide}) => [
      if (adjust != null) ...[
        labeled(
          // In a set the key is the one control of the bar that changes
          // something for the whole band (#1581).
          _markedForSet(
            inSet,
            canEditSet,
            _OpensWithBar(
              opens: openMenu == LiveControlMenu.key,
              create: GlobalKey<PopupMenuButtonState<int>>.new,
              open: (menu) => menu.currentState?.showButtonMenu(),
              builder: (menu) => KeyPicker(
                menuKey: menu,
                baseKey: originalKey,
                transpose: inSet
                    ? item.playedSetTranspose
                    : overlay?.transpose ?? 0,
                notation: notation,
                tooltip: !inSet
                    ? l10n.keyPickerPersonal
                    : canEditSet
                    ? l10n.keyPickerSet
                    : l10n.keyPickerTemporary,
                songOffset: inSet ? -item.bandTranspose : null,
                setOffset: inSet && !canEditSet ? item.setTranspose : null,
                onChanged: (value) => inSet
                    ? onSetKey(value)
                    : adjust((o) => o.copyWith(transpose: value)),
                onUseForBand: !inSet || onUseKeyForBand == null
                    ? null
                    : () => onUseKeyForBand!(
                        originalKey == null
                            ? formatSemitones(
                                normalizeSemitones(
                                  item.bandTranspose + item.setTranspose,
                                ),
                              )
                            : originalKey
                                  .transpose(item.setTranspose)
                                  .format(notation),
                      ),
              ),
            ),
          ),
          l10n.liveLabelKey,
        ),
        if (wide && capo != null) labeled(capo, l10n.capo),
        const SizedBox(width: 8),
        fontMenu(adjust),
      ] else if (drummerView)
        drumFontMenu(),
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        // The toggle sits in the middle, easy to reach on stage; on narrow
        // screens it gets a row of its own above the other controls.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= _wideControlBar;
            // On narrow screens these extra buttons go with the toggle
            // into the row above.
            Widget buildRow({required bool labelled}) {
              labels = labelled;
              final t = toggle();
              final row = Row(
                children: [
                  ...leading(),
                  if (wide) ...extraButtons(),
                  const Spacer(),
                  if (t != null && wide) ...[t, const Spacer()],
                  ...trailing(wide: wide),
                  // On phones in the row above, with the extra buttons.
                  if (wide) ?more(),
                ],
              );
              labels = false;
              return row;
            }

            // Labels on wide screens where they fit (#1463); never on a
            // phone, where the bar must not take more of the song.
            final row =
                MediaQuery.sizeOf(context).width >= labelledControlBarWidth
                ? _FirstThatFits(
                    preferred: buildRow(labelled: true),
                    fallback: buildRow(labelled: false),
                  )
                : buildRow(labelled: false);
            // Tempo on stage (ADR-0026) in a row of its own.
            final beat = LiveBeatScope.of(context);
            // Scaled down on phones rather than cut off (#421).
            final tempo = beat != null && beat.canBeat(index)
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: StageTempoControls(
                      index: index,
                      onAdjust: onAdjustClick,
                    ),
                  )
                : null;
            final narrowExtras = wide
                ? null
                : [?toggle(), ?capo, ...extraButtons(), ?more()];
            if ((narrowExtras == null || narrowExtras.isEmpty) &&
                tempo == null) {
              return row;
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?tempo,
                if (narrowExtras != null && narrowExtras.isNotEmpty)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: narrowExtras,
                  ),
                row,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The overflow menu (⋮) of the bar, for rare actions (#1487).
class _MoreMenu extends StatefulWidget {
  const _MoreMenu({
    required this.onHiddenParts,
    required this.hiddenPartsShown,
    required this.onDiagrams,
    required this.diagramsShown,
    required this.onReport,
    required this.onSync,
    required this.onProject,
    required this.projecting,
    required this.wrap,
  });

  /// Shows the hidden parts of the song for now, or hides them again
  /// (#1981); null where nothing is hidden.
  final VoidCallback? onHiddenParts;

  /// Asked when the menu opens: the chip in the header changes it too.
  final bool Function() hiddenPartsShown;

  /// Shows or hides the chord diagrams of the song (#1501); null where it
  /// has none to show.
  final VoidCallback? onDiagrams;
  final bool diagramsShown;

  final VoidCallback? onReport;

  /// Starts a sync by hand (ADR-0089); null while signed out.
  final VoidCallback? onSync;

  /// Starts the lyrics projection (ADR-0068), or shows its links while it
  /// is [projecting]; a dot on ⋮ shows that it runs.
  final VoidCallback? onProject;
  final bool projecting;

  /// Adds the label, whose tap opens the menu as well (#1463).
  final Widget Function(Widget button, VoidCallback open) wrap;

  @override
  State<_MoreMenu> createState() => _MoreMenuState();
}

class _MoreMenuState extends State<_MoreMenu> {
  final _menu = GlobalKey<PopupMenuButtonState<void>>();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return widget.wrap(
      KeyedSubtree(
        key: const Key('live-more'),
        child: PopupMenuButton<void>(
          key: _menu,
          icon: Badge(
            isLabelVisible: widget.projecting,
            child: const Icon(Icons.more_vert),
          ),
          itemBuilder: (context) => [
            if (widget.onHiddenParts case final hiddenParts?)
              MenuAction(
                key: const Key('live-hidden-parts'),
                icon: widget.hiddenPartsShown()
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                label: widget.hiddenPartsShown()
                    ? l10n.hiddenPartsHide
                    : l10n.hiddenPartsShow,
                onTap: hiddenParts,
              ),
            if (widget.onDiagrams case final diagrams?)
              MenuAction(
                key: const Key('live-diagrams'),
                icon: widget.diagramsShown
                    ? Icons.grid_off_outlined
                    : Icons.grid_view_outlined,
                label: widget.diagramsShown
                    ? l10n.diagramsHide
                    : l10n.diagramsShow,
                onTap: diagrams,
              ),
            if (widget.onProject case final project?)
              MenuAction(
                key: const Key('live-project'),
                icon: widget.projecting ? Icons.cast_connected : Icons.cast,
                label: widget.projecting
                    ? l10n.projectionLinks
                    : l10n.projectionStart,
                active: widget.projecting,
                onTap: project,
              ),
            if (widget.onSync case final sync?)
              MenuAction(
                key: const Key('live-sync-now'),
                icon: Icons.sync,
                label: l10n.syncNow,
                onTap: sync,
              ),
            if (widget.onReport case final report?)
              MenuAction(
                key: const Key('live-report'),
                icon: songReportedIcon,
                label: l10n.reportMistakeMenu,
                onTap: report,
              ),
          ],
        ),
      ),
      () => _menu.currentState?.showButtonMenu(),
    );
  }
}

/// The font size of the song in a menu (ADR-0007, #1491): smaller and
/// larger keep it open, fit to page closes it.
class _FontMenu extends StatelessWidget {
  const _FontMenu({
    required this.menu,
    required this.onSmaller,
    required this.onLarger,
    this.onFit,
    this.noteSpace,
    this.onNoteSpace,
    required this.wrap,
  });

  final VoidCallback onSmaller;
  final VoidCallback onLarger;

  /// Null when the song is already fitted.
  final VoidCallback? onFit;

  /// The space for notes the song is shown with (ADR-0082); without
  /// [onNoteSpace] (the drummer view, #1757) there is no chord sheet, and
  /// neither fitting nor the space for notes is offered.
  final NoteSpace? noteSpace;
  final ValueChanged<NoteSpace>? onNoteSpace;

  /// Adds the label, whose tap opens the menu as well (#1463).
  final Widget Function(Widget button, VoidCallback open) wrap;

  final MenuController menu;

  void _toggle() => menu.isOpen ? menu.close() : menu.open();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return wrap(
      MenuAnchor(
        controller: menu,
        reservedPadding: menuReservedPadding(context),
        builder: (context, controller, _) => IconButton(
          key: const Key('live-font'),
          tooltip: l10n.liveFontMenu,
          icon: const Icon(Icons.format_size),
          onPressed: _toggle,
        ),
        menuChildren: [
          MenuItemButton(
            key: const Key('live-font-smaller'),
            closeOnActivate: false,
            leadingIcon: const Icon(Icons.text_decrease),
            onPressed: onSmaller,
            child: Text(l10n.fontSmaller),
          ),
          MenuItemButton(
            key: const Key('live-font-larger'),
            closeOnActivate: false,
            leadingIcon: const Icon(Icons.text_increase),
            onPressed: onLarger,
            child: Text(l10n.fontLarger),
          ),
          if (onNoteSpace case final onNoteSpace?) ...[
            MenuItemButton(
              key: const Key('live-font-fit'),
              leadingIcon: const Icon(Icons.fit_screen),
              onPressed: onFit,
              child: Text(l10n.fitToPage),
            ),
            SubmenuButton(
              key: const Key('live-note-space'),
              leadingIcon: const Icon(noteSpaceIcon),
              menuChildren: noteSpaceMenuItems(
                l10n,
                noteSpace ?? NoteSpace.none,
                onNoteSpace,
              ),
              child: Text(l10n.noteSpace),
            ),
          ],
        ],
      ),
      _toggle,
    );
  }
}

/// A menu of the bar that opens with it when [opens] (#2097). The bar
/// builds a variant with labels and one without, and lays out only the one
/// that fits: only that one opens. [create] makes the handle of the menu,
/// kept here, since each variant needs its own.
class _OpensWithBar<T> extends StatefulWidget {
  const _OpensWithBar({
    required this.opens,
    required this.create,
    required this.open,
    required this.builder,
  });

  final bool opens;
  final T Function() create;
  final void Function(T menu) open;
  final Widget Function(T menu) builder;

  @override
  State<_OpensWithBar<T>> createState() => _OpensWithBarState<T>();
}

class _OpensWithBarState<T> extends State<_OpensWithBar<T>> {
  late final T _menu = widget.create();

  @override
  void initState() {
    super.initState();
    if (!widget.opens) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize) widget.open(_menu);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(_menu);
}

/// Switches the current song between chord names, Nashville numbers and
/// Roman numerals (ADR-0055); stored as the personal chord view of the song
/// (ADR-0006).
class _ChordViewToggle extends StatelessWidget {
  const _ChordViewToggle({
    this.full = false,
    required this.selected,
    required this.hasKey,
    required this.onChanged,
  });

  final ChordView selected;

  /// The views' names instead of their short symbols, where the bar has
  /// room (#1463).
  final bool full;

  /// Numbers and numerals need a key in the song.
  final bool hasKey;
  final ValueChanged<ChordView> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: hasKey ? '' : l10n.noKeyForDegrees,
      child: SegmentedButton<ChordView>(
        key: const Key('live-chord-view'),
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: [
          for (final view in ChordView.values)
            ButtonSegment(
              value: view,
              // Short symbols fit the control bar also on phones; the
              // tooltip names the view.
              tooltip: chordViewLabel(l10n, view),
              label: Text(
                full
                    ? chordViewLabel(l10n, view)
                    : switch (view) {
                        ChordView.chords => l10n.liveChordViewChords,
                        ChordView.nashville => l10n.liveChordViewNashville,
                        ChordView.numerals => l10n.liveChordViewNumerals,
                      },
                key: Key('live-chord-view-${view.name}'),
              ),
            ),
        ],
        selected: {hasKey ? selected : ChordView.chords},
        onSelectionChanged: hasKey ? (s) => onChanged(s.single) : null,
      ),
    );
  }
}

/// Shows [preferred] if its natural width fits, else [fallback] (#1463).
///
/// Only the shown child is laid out, painted, hit and found by tests; the
/// other stays mounted, so switching keeps no state of its own.
class _FirstThatFits extends MultiChildRenderObjectWidget {
  _FirstThatFits({required Widget preferred, required Widget fallback})
    : super(children: [preferred, fallback]);

  @override
  _FirstThatFitsElement createElement() => _FirstThatFitsElement(this);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFirstThatFits();
}

class _FirstThatFitsElement extends MultiChildRenderObjectElement {
  _FirstThatFitsElement(super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final shown = (renderObject as _RenderFirstThatFits).shown;
    var i = 0;
    visitChildren((child) {
      if (i++ == shown) visitor(child);
    });
  }
}

class _FirstThatFitsParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFirstThatFits extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FirstThatFitsParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FirstThatFitsParentData> {
  /// The index of the shown child: 0 the preferred one, 1 the fallback.
  int shown = 1;

  RenderBox? get _shownChild => shown == 0 ? firstChild : lastChild;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FirstThatFitsParentData) {
      child.parentData = _FirstThatFitsParentData();
    }
  }

  @override
  void performLayout() {
    final preferred = firstChild!;
    shown =
        preferred.getMaxIntrinsicWidth(double.infinity) <= constraints.maxWidth
        ? 0
        : 1;
    final child = _shownChild!;
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(child.size);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _shownChild?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _shownChild?.getMaxIntrinsicHeight(width) ?? 0;

  @override
  double computeMinIntrinsicWidth(double height) =>
      lastChild?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      firstChild?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_shownChild case final child?) context.paintChild(child, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _shownChild?.hitTest(result, position: position) ?? false;

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_shownChild case final child?) visitor(child);
  }
}
