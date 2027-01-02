import 'dart:async';

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../sync_hints.dart';
import '../../data/annotation_providers.dart';
import '../../data/arrangement_providers.dart';
import '../../data/attachment_lookup.dart';
import '../../data/attachment_storage.dart';
import '../../data/band_providers.dart';
import '../../data/database.dart';
import '../../data/play_history_providers.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../data/song_review.dart' show SongReportRowX;
import '../../data/org_storage_providers.dart';
import '../../data/storage_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../live/live_play_button.dart';
import '../live/live_screen.dart';
import '../render/diagram_data.dart';
import '../render/render_cache.dart';
import '../render/song_header.dart';
import '../widgets/app_bar_actions.dart';
import '../widgets/app_shortcuts.dart';
import '../widgets/dialogs.dart';
import 'song_archive_dialogs.dart';
import '../widgets/file_actions.dart';
import '../widgets/key_picker.dart';
import '../widgets/scope_info.dart';
import '../widgets/side_panel.dart';
import '../bands/copy_to_band.dart';
import '../../sync/auth_providers.dart' show maxFileBytesProvider;
import '../../sync/sync_controller.dart';
import 'chordpro_problems_badge.dart';
import 'conflict_banner.dart';
import 'review_banner.dart';
import 'song_conversions.dart';
import 'song_reports.dart';
import 'song_tags.dart';
import 'song_attention.dart' show songReportedIcon, songToReviewIcon;
import 'image_attachment_view.dart';
import 'save_attachment.dart';
import 'midi_program_field.dart';
import 'band_arrangement_panel.dart';
import 'play_history_panel.dart';
import 'adjustment_offer.dart';
import 'language_versions.dart';
import 'song_language.dart';
import 'song_links_panel.dart';
import 'storage_usage.dart';
import '../widgets/menu_action.dart';
import '../routes.dart';
import '../share_link.dart';
import 'fitted_song_body.dart';
import 'song_annotations_section.dart';
import 'song_adjustments_bar.dart';
import 'song_attachments_card.dart';
import 'song_changes_screen.dart' show songChangesIcon;

/// Shows a song. The band arrangement, the personal adjustments, the
/// sources and the attachments open in side panels from the app bar, so the
/// song itself gets the screen.
class SongScreen extends ConsumerStatefulWidget {
  const SongScreen({
    super.key,
    required this.songId,
    this.pickPdfOnOpen = false,
    this.setSongs,
    this.setIndex = 0,
  });

  final String songId;
  final bool pickPdfOnOpen;

  /// The songs of the set the song was opened from, in order, and the
  /// song's place among them: ← and → open the previous and next one (#729).
  final List<String>? setSongs;
  final int setIndex;

  @override
  ConsumerState<SongScreen> createState() => _SongScreenState();
}

/// The side panels of the song screen.
enum _Panel { band, played, personal, attachments, links, reports }

class _SongScreenState extends ConsumerState<SongScreen> {
  final _scaffold = GlobalKey<ScaffoldState>();

  /// What the person sees, for the screenshot of a report (ADR-0060).
  final _view = GlobalKey();
  _Panel? _panel;

  void _open(_Panel panel) {
    setState(() => _panel = panel);
    // The end drawer exists only after the rebuild with the new panel.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scaffold.currentState?.openEndDrawer(),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.pickPdfOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addAttachment());
    }
  }

  SongRepository get _repo => ref.read(songRepositoryProvider);

  /// Opens the song [delta] places away in the set, in place of this one.
  void Function()? _setSibling(int delta) {
    final songs = widget.setSongs;
    final index = widget.setIndex + delta;
    if (songs == null || index < 0 || index >= songs.length) return null;
    return () => context.pushReplacement(
      AppPaths.song(songs[index]),
      extra: songExtra(setSongs: songs, setIndex: index),
    );
  }

  Future<void> _updateOverlay(SongOverlay Function(SongOverlay) change) =>
      _repo.updateOverlay(widget.songId, change);

  /// Attaches picked files. A file over its maximum size (the server's
  /// for a PDF or an image, ADR-0070) is refused at once, also offline, as is an image
  /// whose content is not its type (#1227); a file that does not fit
  /// into the organization's storage any more (when it is known) too, with
  /// the usage and the way to the trash.
  Future<void> _addAttachment() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final song = await _repo.getSong(widget.songId);
    if (!mounted) return;
    final storage = song == null ? null : readOrgStorage(ref, song.libraryId);
    final files = await pickFiles(extensions: ['pdf', ...imageExtensions]);
    if (!mounted) return;
    final maxFileBytes = ref.read(maxFileBytesProvider);
    var added = 0;
    for (final file in files) {
      final check = checkAttachment(
        file.name,
        file.bytes.length,
        maxFileBytes: maxFileBytes,
        bytes: file.bytes,
        storage: storage,
        added: added,
      );
      if (check == AttachmentCheck.tooLarge) {
        final limit = formatLimit(
          maxAttachmentBytesFor(file.name, maxFileBytes),
        );
        showMessageOn(messenger, l10n.attachmentTooLarge(limit));
        continue;
      }
      if (check == AttachmentCheck.wrongType) {
        final type = p.extension(file.name).replaceFirst('.', '');
        showMessageOn(
          messenger,
          l10n.attachmentWrongType(file.name, type.toUpperCase()),
          key: const Key('attachment-wrong-type'),
        );
        continue;
      }
      if (check == AttachmentCheck.doesNotFit) {
        showMessageOn(
          messenger,
          l10n.attachmentDoesNotFit(
            file.name,
            formatBytes(file.bytes.length),
            formatBytes(storage!.usedBytes + added),
            formatLimit(storage.limitBytes!),
          ),
          key: const Key('attachment-does-not-fit'),
          action: (
            label: l10n.trash,
            key: const Key('attachment-open-trash'),
            onPressed: () {
              if (!mounted) return;
              unawaited(
                context.push<void>(AppPaths.songsTrash(song!.libraryId)),
              );
            },
          ),
        );
        continue;
      }
      final pdf = isPdfFile(file.name);
      final extension = p.extension(file.name).replaceFirst('.', '');
      await _repo.addAttachment(
        widget.songId,
        // Images keep their file name so {image: src="…"} finds them.
        name: pdf ? p.basenameWithoutExtension(file.name) : file.name,
        bytes: file.bytes,
        pages: pdf ? await countPdfPages(file.bytes) : null,
        extension: extension,
      );
      added += file.bytes.length;
    }
  }

  /// Attaches picked PDFs that only [userId] sees (ADR-0083). A file over
  /// the maximum size is refused at once, also offline; so is one over the number per
  /// song or, when it is known, over the person's own storage.
  Future<void> _addPersonalPdf(String userId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final song = await _repo.getSong(widget.songId);
    if (song == null || !mounted) return;
    final storage = ref.read(personalStorageProvider(song.libraryId)).value;
    var count = (await _repo.getAttachments(widget.songId))
        .where((a) => a.ownerId == userId)
        .length;
    final files = await pickFiles(extensions: ['pdf']);
    if (!mounted) return;
    final maxFileBytes = ref.read(maxFileBytesProvider);
    var added = 0;
    for (final file in files) {
      if (count >= maxPersonalPdfsPerSong) {
        showMessageOn(messenger, l10n.myPdfsFull(maxPersonalPdfsPerSong));
        break;
      }
      if (!isPdfFile(file.name) || file.bytes.length > maxFileBytes) {
        showMessageOn(
          messenger,
          l10n.attachmentTooLarge(formatLimit(maxFileBytes)),
        );
        continue;
      }
      if (storage != null && !storage.fits(added + file.bytes.length)) {
        showMessageOn(
          messenger,
          l10n.myPdfDoesNotFit(
            file.name,
            formatBytes(file.bytes.length),
            formatBytes(storage.usedBytes + added),
            formatLimit(storage.limitBytes!),
          ),
          key: const Key('my-pdf-does-not-fit'),
        );
        continue;
      }
      await _repo.addAttachment(
        widget.songId,
        name: p.basenameWithoutExtension(file.name),
        bytes: file.bytes,
        pages: await countPdfPages(file.bytes),
        ownerId: userId,
      );
      added += file.bytes.length;
      count++;
    }
  }

  /// Opens the editor; with [showProblem], the first ChordPro problem is
  /// selected (#314).
  Future<void> _editSource(SongEntry song, {bool showProblem = false}) =>
      context.push(
        AppPaths.songEdit(song.id),
        extra: editorExtra(
          initialSource: song.chordproSource,
          selectFirstProblem: showProblem,
        ),
      );

  /// Sets the language of [song] by hand or back to the detected one
  /// (ADR-0053).
  Future<void> _chooseLanguage(SongEntry song) async {
    final repo = ref.read(songRepositoryProvider);
    final detected = await repo.detectedLanguage(song.id);
    if (!mounted) return;
    final choice = await chooseSongLanguage(
      context,
      current: song.language,
      detected: detected,
    );
    if (choice == null) return;
    await repo.setLanguage(song.id, choice.language);
  }

  Future<void> _editTitle(SongEntry song) async {
    final l10n = AppLocalizations.of(context);
    final title = await askText(
      context,
      title: l10n.editTitle,
      initial: song.title,
      label: l10n.title,
    );
    if (title == null || !mounted) return;
    final artist = await askText(
      context,
      title: l10n.artist,
      initial: song.artist ?? '',
      label: l10n.artist,
      allowEmpty: true,
    );
    await _repo.updateTitleArtist(song.id, title, artist ?? song.artist);
  }

  Future<void> _delete(SongEntry song) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.deleteSongTitle,
      message: l10n.deleteSongMessage(song.title),
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final repo = _repo;
    final deleted = await repo.deleteSong(song.id);
    if (mounted) Navigator.pop(context);
    showUndo(
      messenger,
      l10n.songDeleted(song.title.isEmpty ? l10n.untitled : song.title),
      undoLabel: l10n.undo,
      onUndo: () => repo.restoreSong(deleted),
      onGone: () => repo.purgeFiles(deleted.attachments),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Someone else changed or deleted the song (#691).
    listenForSyncHints(
      context,
      ref,
      recordId: widget.songId,
      isSet: false,
      onDeleted: () => closeRoute(context),
    );
    final songValue = ref.watch(songProvider(widget.songId));
    final overlay =
        ref.watch(overlayProvider(widget.songId)).value ??
        SongRepository.defaultOverlay(widget.songId);
    final attachments =
        ref.watch(attachmentsProvider(widget.songId)).value ?? const [];
    // The web client loads the images for {image} now (#1227).
    watchWebImages(ref, attachments);
    final settings = ref.watch(settingsProvider);

    return AsyncBody(
      value: songValue,
      data: (song) {
        if (song == null) return const Scaffold();
        // Permissions of the song's library, wherever it was opened from.
        final library = ref.watch(libraryProvider(song.libraryId));
        // The arrangement of the band chosen on the sets tab (ADR-0025):
        // shown and edited in its own card only; the song itself is shown
        // as written.
        final band = ref.watch(arrangementBandProvider(song.libraryId));
        final arrangement = band == null
            ? null
            : ref
                  .watch(arrangementProvider((band: band.id, song: song.id)))
                  .value;
        final parsed = parseChordProCached(
          song.chordproSource,
          selectors: ref.watch(selectorsProvider),
        );
        final formatter = ChordFormatter.forSong(
          parsed,
          transpose: overlay.transpose,
          capo: overlay.capoFret,
          notation: settings.notation,
          view: overlay.chordView ?? settings.chordView,
          numeralSpelling: settings.numeralSpelling,
          style: settings.chordStyle,
          superscript: settings.chordSuperscript,
        );
        final hasSourceTitle = parsed.title != null;
        // Band leaders edit only their own songs (ADR-0023).
        final canEdit = library.canEditSong(song);
        final reports =
            ref.watch(songReportsProvider(song.id)).value ??
            const <SongReportRow>[];
        final hasVersions =
            (ref.watch(languageVersionsProvider(song.id)).value?.length ?? 0) >
            1;

        // Sources (`{x_link}`): recordings to listen to.
        final links = parsed.links;
        // The SongSelect page of the CCLI number (`{x_ccli}`).
        final songSelect = parsed.songSelect;
        // Shown when there is something to see, change or choose (#556).
        final showBand =
            band != null &&
            (arrangement != null ||
                band.canManageSets ||
                ref.watch(arrangementBandsProvider(song.libraryId)).length > 1);
        // The play history (ADR-0046) of the band's arrangement, or of the
        // local library's sets for a song of the local library.
        final current = ref.watch(currentBandProvider);
        final historyBand =
            band ??
            (current.isLocal && current.libraryId == song.libraryId
                ? current
                : null);
        final plays = historyBand == null
            ? 0
            : ref
                      .watch(
                        songPlaysProvider((
                          band: historyBand.id,
                          song: song.id,
                        )),
                      )
                      .value
                      ?.total ??
                  0;
        // Plays of the other bands of the organization (ADR-0046).
        final otherPlays = historyBand == null || historyBand.isLocal
            ? 0
            : ref
                      .watch(
                        otherBandPlaysProvider((
                          song: song.id,
                          exceptBand: historyBand.id,
                        )),
                      )
                      .value
                      ?.length ??
                  0;
        // Songs without ChordPro content show their attachments in the body.
        // Personal PDFs (ADR-0083): everyone in the organization.
        final personalUser = library.canAddPersonalPdfs ? library.userId : null;
        final attachmentsInPanel =
            parsed.hasContent &&
            (canEdit || personalUser != null || attachments.isNotEmpty);
        Widget attachmentsCard({required bool inPanel}) => SongAttachmentsCard(
          attachments: attachments,
          overlay: overlay,
          hasChordPro: parsed.hasContent,
          inPanel: inPanel,
          onAdd: canEdit ? _addAttachment : null,
          canRename: canEdit,
          canDelete: library.canDeleteSongs,
          onLiveView: (id) =>
              _updateOverlay((o) => o.copyWith(liveView: Value(id))),
          // Cutting off is the default, stored as no choice.
          onCropPdf: (crop) => _updateOverlay(
            (o) => o.copyWith(cropPdf: Value(crop ? null : false)),
          ),
          onOpen: (a) => isPdfFile(a.fileName)
              ? LiveScreen.openSong(context, song.id, attachmentId: a.id)
              : showImageAttachment(context, a),
          onSave: (a) => saveAttachment(context, ref, a, songTitle: song.title),
          libraryId: song.libraryId,
          songId: song.id,
          personalUserId: personalUser,
          onAddPersonal: personalUser == null
              ? null
              : () => _addPersonalPdf(personalUser),
        );

        final openReports = reports.where((r) => r.isOpen).length;
        void transpose(int delta) => _updateOverlay(
          (o) => o.copyWith(transpose: normalizeSemitones(o.transpose + delta)),
        );
        return PageShortcuts(
          bindings: {
            editShortcut: canEdit
                ? () =>
                      _editSource(song, showProblem: song.chordproProblems > 0)
                : null,
            liveShortcut: () => LiveScreen.openSong(context, song.id),
            for (final a in transposeUpShortcuts) a: () => transpose(1),
            for (final a in transposeDownShortcuts) a: () => transpose(-1),
            previousSongShortcut: _setSibling(-1),
            nextSongShortcut: _setSibling(1),
          },
          child: Scaffold(
            key: _scaffold,
            // The song stays readable behind a side panel.
            drawerScrimColor: Colors.black12,
            endDrawerEnableOpenDragGesture: false,
            endDrawer: switch (_panel) {
              _Panel.band when band != null => BandArrangementPanel(
                band: band,
                song: song,
                parsed: parsed,
                arrangement: arrangement,
              ),
              _Panel.played when historyBand != null => PlayHistoryPanel(
                band: historyBand,
                song: song,
                parsed: parsed,
              ),
              _Panel.personal => SidePanel(
                key: const Key('personal-adjustments'),
                icon: Icons.person_outline,
                title: l10n.personalAdjustments,
                scope: SettingScope.personal,
                children: [
                  SongAdjustmentsBar(
                    songKey: parsed.key,
                    formatter: formatter,
                    songCapo: parsed.capoFret,
                    notation: settings.notation,
                    overlay: overlay,
                    deviceChordView: settings.chordView,
                    deviceVerseChords: settings.verseChords,
                    deviceStackedChoruses: settings.stackedChoruses,
                    diagramsWritten: diagramsPosition(
                      parsed.diagrams,
                      settings.diagrams,
                    ),
                    diagramsOffered: hasDiagrams(
                      parsed,
                      diagramInstrumentFor(
                        settings.instrument,
                        bassStrings: settings.bassStrings,
                        violinChords: settings.violinChords,
                      ),
                      showTones: settings.chordTones,
                    ),
                    hasKey: parsed.key != null,
                    song: parsed,
                    beatEnabled: settings.beatEnabled,
                    playClick: settings.playClick,
                    usesClickSubdivision: settings.usesClickSubdivision,
                    subdivisionSetting: settings.clickSubdivision,
                    accentSetting: settings.clickAccent,
                    noteSpaceSetting: settings.noteSpace,
                    onChanged: _updateOverlay,
                  ),
                  // The keyboard programs per profile (ADR-0039, ADR-0042).
                  if (SongRepository.midiProgramsOf(
                        overlay,
                        settings.midiDeviceProfile.id,
                      )
                      case final programs
                      when MidiProgramField.visible(
                        keyboard: settings.isKeyboard,
                        midiEnabled: settings.midiEnabled,
                        programs: programs,
                      )) ...[
                    const SizedBox(height: 16),
                    MidiProgramField(songId: song.id, programs: programs),
                  ],
                  const SizedBox(height: 16),
                  SongAnnotationsSection(
                    songId: song.id,
                    overlay: overlay,
                    onChanged: _updateOverlay,
                  ),
                ],
              ),
              _Panel.links => SongLinksPanel(
                links: links,
                songSelect: songSelect,
                onAdd: canEdit
                    ? (url, label) => _repo.updateSource(
                        song.id,
                        addSourceLink(song.chordproSource, url, label: label),
                      )
                    : null,
                onChange: canEdit
                    ? (index, url, label) => _repo.updateSource(
                        song.id,
                        replaceSourceLink(
                          song.chordproSource,
                          index,
                          url,
                          label: label,
                        ),
                      )
                    : null,
              ),
              _Panel.reports => SongReportsPanel(
                song: song,
                canResolve: canEdit,
                captureKey: _view,
              ),
              _Panel.attachments => SidePanel(
                key: const Key('song-attachments'),
                icon: Icons.attach_file,
                title: l10n.attachments,
                children: [attachmentsCard(inPanel: true)],
              ),
              _ => null,
            },
            appBar: AppBar(
              title: Text(song.title.isEmpty ? l10n.untitled : song.title),
              actions: [
                if (canEdit) ...[
                  // Editing is a key function: its own button rather than an
                  // overflow menu entry (#600). ChordPro problems show as its
                  // badge and open the editor at the first one (#314).
                  IconButton(
                    key: const Key('edit-song'),
                    tooltip: song.chordproProblems > 0
                        ? l10n.chordProProblemsShow(song.chordproProblems)
                        : l10n.editSource,
                    icon: Badge(
                      key: song.chordproProblems > 0
                          ? const Key('song-problems')
                          : null,
                      isLabelVisible: song.chordproProblems > 0,
                      backgroundColor: chordProProblemColor(context),
                      textColor: Theme.of(context).colorScheme.surface,
                      label: Text('${song.chordproProblems}'),
                      child: const Icon(Icons.edit_outlined),
                    ),
                    onPressed: () => _editSource(
                      song,
                      showProblem: song.chordproProblems > 0,
                    ),
                  ),
                  // Sets the song's own edit button apart from the panels.
                  const VerticalDivider(
                    key: Key('edit-song-divider'),
                    width: 16,
                    indent: 16,
                    endIndent: 16,
                  ),
                ],
                // Panels: as buttons where the width allows, otherwise at
                // the top of the ⋮ menu (#838).
                AppBarActions<String>(
                  otherWidth:
                      (canEdit ? AppBarActions.actionWidth + 16 : 0) +
                      LivePlayButton.widthOn(MediaQuery.sizeOf(context).width),
                  actions: [
                    if (showBand)
                      AppBarAction(
                        id: 'open-band-arrangement',
                        label: l10n.bandArrangement,
                        icon: Icons.groups_outlined,
                        active: arrangement != null,
                        onPressed: () => _open(_Panel.band),
                      ),
                    AppBarAction(
                      id: 'open-personal-adjustments',
                      label: l10n.personalAdjustments,
                      icon: Icons.person_outline,
                      // Freehand annotations change how the song looks, too.
                      active:
                          overlay.hasAdjustments ||
                          (!overlay.hideAnnotations &&
                              settings.showAnnotations &&
                              (ref
                                          .watch(
                                            annotationCountProvider(song.id),
                                          )
                                          .value ??
                                      0) >
                                  0),
                      onPressed: () => _open(_Panel.personal),
                    ),
                    if (attachmentsInPanel)
                      AppBarAction(
                        id: 'open-attachments',
                        label: l10n.attachments,
                        icon: Icons.attach_file,
                        count: attachments.length,
                        // What belongs to the song, apart from how it is
                        // shown (#1503).
                        startsGroup: true,
                        onPressed: () => _open(_Panel.attachments),
                      ),
                    if (links.isNotEmpty || songSelect != null || canEdit)
                      AppBarAction(
                        id: 'open-song-links',
                        label: l10n.songLinks,
                        icon: Icons.headphones_outlined,
                        count: links.length + (songSelect == null ? 0 : 1),
                        startsGroup: !attachmentsInPanel,
                        onPressed: () => _open(_Panel.links),
                      ),
                  ],
                  // Open mistake reports wait in the menu (#1503).
                  menuBadge: openReports > 0,
                  onSelected: (value) => switch (value) {
                    'title' => _editTitle(song),
                    'reports' => _open(_Panel.reports),
                    'played' => _open(_Panel.played),
                    'toReview' => setSongToReview(context, ref, song.id),
                    'approve' => approveSong(context, ref, song.id),
                    'report' => reportMistake(
                      context,
                      ref,
                      songId: song.id,
                      captureKey: _view,
                    ),
                    'language' => _chooseLanguage(song),
                    'shareLink' => shareRecordLink(
                      context,
                      ref,
                      path: AppPaths.song(song.id),
                      title: song.title,
                    ),
                    'changes' => context.push<void>(
                      AppPaths.songChanges(song.id),
                    ),
                    'linkVersion' => linkLanguageVersion(context, ref, song),
                    'createVersion' => createSongVersion(context, ref, song),
                    'unlinkVersion' => unlinkLanguageVersion(
                      context,
                      ref,
                      song,
                    ),
                    'export' => exportSongs(context, ref, [song.id]),
                    'copyToLibrary' => copySongsToLibrary(context, ref, [
                      song.id,
                    ], fromLibraryId: song.libraryId),
                    'delete' => _delete(song),
                    _ => null,
                  },
                  itemBuilder: (_) => [
                    if (!hasSourceTitle && canEdit)
                      MenuAction(
                        value: 'title',
                        icon: Icons.title,
                        label: l10n.editTitle,
                      ),
                    // A link for the band's chat (ADR-0065); not for the
                    // local library, which nobody else can open.
                    if (song.libraryId != localBandId)
                      MenuAction(
                        key: const Key('song-share-link'),
                        value: 'shareLink',
                        icon: Icons.share_outlined,
                        label: l10n.linkShare,
                      ),
                    // How the band played the song before (ADR-0046), needed
                    // too rarely for a button (#2219).
                    if (historyBand != null && (plays > 0 || otherPlays > 0))
                      MenuAction(
                        key: const Key('open-play-history'),
                        value: 'played',
                        icon: Icons.history,
                        label: l10n.playHistory,
                        count: plays,
                      ),
                    // Who changed it when (ADR-0092); not for the local
                    // library, which only its person changes.
                    if (song.libraryId != localBandId)
                      MenuAction(
                        key: const Key('song-changes'),
                        value: 'changes',
                        icon: songChangesIcon,
                        label: l10n.songChanges,
                      ),
                    // Review status (ADR-0060), for whoever may edit.
                    if (canEdit && song.reviewState == null)
                      MenuAction(
                        key: const Key('song-set-to-review'),
                        value: 'toReview',
                        icon: songToReviewIcon,
                        label: l10n.setToReviewMenu,
                      ),
                    if (canEdit && song.reviewState != null)
                      MenuAction(
                        key: const Key('song-approve'),
                        value: 'approve',
                        icon: Icons.done,
                        label: l10n.approveSong,
                      ),
                    if (canEdit)
                      MenuAction(
                        key: const Key('song-language'),
                        value: 'language',
                        icon: Icons.language,
                        label: l10n.songLanguageMenu,
                      ),
                    if (canEdit)
                      MenuAction(
                        key: const Key('song-link-version'),
                        value: 'linkVersion',
                        icon: Icons.link,
                        label: l10n.linkLanguageVersion,
                      ),
                    // A new version of this song (ADR-0077, #1516): a new
                    // song, linked; starting a group changes this song too.
                    if (library.canCreateSongs &&
                        (canEdit || song.workId != null))
                      MenuAction(
                        key: const Key('song-create-version'),
                        value: 'createVersion',
                        icon: Icons.library_add_outlined,
                        label: l10n.createVersion,
                      ),
                    if (canEdit && hasVersions)
                      MenuAction(
                        key: const Key('song-unlink-version'),
                        value: 'unlinkVersion',
                        icon: Icons.link_off,
                        label: l10n.unlinkLanguageVersion,
                      ),
                    // Also on web: the archive loads the files (ADR-0018).
                    MenuAction(
                      key: const Key('song-export-menu'),
                      value: 'export',
                      icon: Icons.file_download_outlined,
                      label: l10n.exportMenu,
                    ),
                    MenuAction(
                      value: 'copyToLibrary',
                      icon: Icons.copy_all_outlined,
                      label: l10n.copyToLibrary,
                    ),
                    // Mistake reports (ADR-0060) as a group of their own
                    // (#1503): everyone may report one, and the reports open
                    // from here rather than from a button between the panels.
                    const PopupMenuDivider(),
                    MenuAction(
                      key: const Key('song-report'),
                      value: 'report',
                      icon: songReportedIcon,
                      label: l10n.reportMistakeMenu,
                    ),
                    if (reports.isNotEmpty)
                      MenuAction(
                        key: const Key('open-song-reports'),
                        value: 'reports',
                        icon: songReportedIcon,
                        label: l10n.reportsTitle,
                        count: openReports,
                      ),
                    if (library.canDeleteSongs) ...[
                      const PopupMenuDivider(),
                      MenuAction(
                        value: 'delete',
                        icon: Icons.delete_outline,
                        label: l10n.delete,
                        destructive: true,
                      ),
                    ],
                  ],
                ),
                LivePlayButton(
                  onPressed: () => LiveScreen.openSong(context, song.id),
                ),
              ],
            ),
            // The song is fitted to the visible area below the app bar; the
            // header scrolls away above it.
            body: RepaintBoundary(
              key: _view,
              child: LayoutBuilder(
                builder: (context, constraints) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (ref.watch(songConflictProvider(song.id)).value
                        case final conflict?)
                      ConflictBanner(conflict: conflict),
                    ReviewBanner(
                      song: song,
                      canApprove: canEdit,
                      onShowReports: () => _open(_Panel.reports),
                    ),
                    if (canEdit)
                      ConversionBanner(
                        song: song,
                        title: song.title.isEmpty ? l10n.untitled : song.title,
                      ),
                    // The app bar shows the title (#268).
                    SongHeader(
                      title: song.title.isEmpty ? l10n.untitled : song.title,
                      showTitle: false,
                      artist: song.artist,
                      song: parsed,
                      formatter: formatter,
                    ),
                    SongTagChips(source: song.chordproSource),
                    LanguageVersionChips(song: song),
                    AdjustmentOfferBanner(song: song, overlay: overlay),
                    if (!parsed.hasContent) ...[
                      const SizedBox(height: 12),
                      attachmentsCard(inPanel: false),
                    ],
                    const SizedBox(height: 16),
                    if (parsed.hasContent)
                      FittedSongBody(
                        songId: song.id,
                        source: song.chordproSource,
                        song: songForDisplay(
                          parsed,
                          overlay.verseChordsOn(settings),
                          stackedChoruses: overlay.stackedChorusesOn(settings),
                          repeatedChorusOnce: settings.repeatedChorusOnce,
                        ),
                        overlay: overlay,
                        formatter: formatter,
                        // The visible area without the list's padding.
                        page: Size(
                          constraints.maxWidth - 32,
                          constraints.maxHeight - 40,
                        ),
                        attachments: attachments,
                        imageLookup: (src) {
                          final image = imageAttachmentFor(attachments, src);
                          return image == null
                              ? null
                              : ref
                                    .read(attachmentStorageProvider)
                                    .file(image.fileName);
                        },
                      )
                    else
                      Card.outlined(
                        child: ListTile(
                          leading: const Icon(Icons.text_snippet_outlined),
                          title: Text(l10n.noContent),
                          trailing: !canEdit
                              ? null
                              : FilledButton.tonal(
                                  onPressed: () => _editSource(song),
                                  child: Text(l10n.addChordPro),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
