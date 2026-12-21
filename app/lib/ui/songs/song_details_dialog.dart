import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../render/song_header.dart';
import '../widgets/section_header.dart';
import '../widgets/sequence_dialog.dart';
import '../widgets/tags_field.dart';
import 'song_links_panel.dart';

/// Metadata directives edited in the song details form, in form order.
const songDetailFields = [
  'title',
  'artist',
  'key',
  'capo',
  'tempo',
  'time',
  'x_sequence',
  ..._moreFields,
];

/// The fields behind *More details*, shown at once when the song has one.
const _moreFields = [
  'subtitle',
  'duration',
  'composer',
  'lyricist',
  'copyright',
  'album',
  'year',
];

/// Highest capo fret offered, as in the song view.
const maxCapoFret = 9;

/// Shows a form with the metadata of [source] (title, artist, key, capo,
/// tempo, time signature, tags, sequence, links, and more such as the
/// composer) and returns the source with the changed directives, or null
/// when cancelled. The ChordPro text stays the source of truth (ADR-0003):
/// the form only edits its directives. Keys are shown in [notation] and
/// written in international notation. The sequence is built from [parts]
/// (see `songParts`) in the same dialog as in a set. [tags] are the tags
/// used in the library, suggested for the song (#1550).
Future<String?> editSongDetails(
  BuildContext context,
  String source, {
  cp.ChordNotation notation = cp.ChordNotation.international,
  List<cp.SequenceItem> parts = const [],
  List<String> tags = const [],
}) => showDialog<String>(
  context: context,
  builder: (_) => _SongDetailsDialog(
    source: source,
    notation: notation,
    parts: parts,
    tags: tags,
  ),
);

/// One entry of a dropdown: the value written to the source and its label.
typedef DetailOption = ({String value, String label});

final _plainKey = RegExp(r'^[A-H][#b♯♭]?m?$');

/// Keys offered for [current] (the `{key}` value, empty if none): 12 major
/// and 12 minor keys in conventional spelling, labelled in [notation]. The
/// option matching [current] keeps its spelling (e.g. `A#`) so that an
/// unchanged key is not rewritten; a value that is no key is offered first.
List<DetailOption> keyDetailOptions(String current, cp.ChordNotation notation) {
  // Only a plain key matches an option; `G/D` is kept as written.
  final currentKey = _plainKey.hasMatch(current)
      ? cp.Key.tryParse(current)
      : null;
  var matched = current.isEmpty;
  final options = <DetailOption>[];
  for (final minor in [false, true]) {
    final c = cp.Key.tryParse(minor ? 'Cm' : 'C')!;
    for (var pitch = 0; pitch < 12; pitch++) {
      final key = c.transpose(pitch);
      final same = key == currentKey;
      matched |= same;
      options.add((
        value: same ? current : key.format(cp.ChordNotation.international),
        label: key.format(notation),
      ));
    }
  }
  return [if (!matched) (value: current, label: current), ...options];
}

bool _sameTags(List<String> a, List<String> b) =>
    a.length == b.length &&
    [for (final (i, t) in a.indexed) t == b[i]].every((same) => same);

class _SongDetailsDialog extends StatefulWidget {
  const _SongDetailsDialog({
    required this.source,
    required this.notation,
    required this.parts,
    required this.tags,
  });

  final String source;
  final cp.ChordNotation notation;
  final List<cp.SequenceItem> parts;

  /// The tags used in the library.
  final List<String> tags;

  @override
  State<_SongDetailsDialog> createState() => _SongDetailsDialogState();
}

class _SongDetailsDialogState extends State<_SongDetailsDialog> {
  late final Map<String, String> _values = {
    for (final name in songDetailFields)
      name: cp.sourceMetadata(widget.source, name) ?? '',
  };
  late final Map<String, TextEditingController> _text = {
    for (final name in ['title', 'artist', 'tempo', 'time', ..._moreFields])
      name: TextEditingController(text: _values[name]),
  };

  /// The song's tags (`{tag}`), written back only when they changed.
  late List<String> _tags = cp.sourceTags(widget.source);
  final _tagInput = TextEditingController();

  /// The song's sources (`{x_link}`, #1928), written back only when they
  /// changed.
  late List<cp.SongLink> _links = cp.sourceLinks(widget.source);

  /// The key suggested from the chords while the song has none (#919,
  /// ADR-0056); a person picks it, it is never written on its own.
  late final cp.KeyGuess? _keyGuess = cp.guessKey(_song);

  /// The sequence suggested from the song's parts while it has none
  /// (#1445): shown under the field, written only when picked and confirmed.
  late final String? _sequenceGuess = cp.suggestSequence(_song);

  late final cp.Song _song = cp.parseChordPro(widget.source);

  /// Bumped when a suggested key is picked, so the key dropdown shows it.
  int _keyRevision = 0;

  void _pickKey(cp.Key key) => setState(() {
    _values['key'] = key.format(cp.ChordNotation.international);
    _keyRevision++;
  });

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    _tagInput.dispose();
    super.dispose();
  }

  Future<void> _editSequence() async {
    final l10n = AppLocalizations.of(context);
    final current = _values['x_sequence']!;
    final choice = await editSequence(
      context,
      title: l10n.sequenceLabel,
      parts: widget.parts,
      initial: current.isEmpty ? null : current,
      suggestion: _sequenceGuess,
    );
    if (choice == null || !mounted) return;
    setState(
      // A brace or line break would end the directive.
      () => _values['x_sequence'] = (choice.value ?? '').replaceAll(
        RegExp(r'[{}\n]'),
        '',
      ),
    );
  }

  /// Asks for a new link ([index] null) or edits the link at [index].
  Future<void> _editLink([int? index]) async {
    final result = await showSongLinkDialog(
      context,
      link: index == null ? null : _links[index],
    );
    if (result == null || !mounted) return;
    final links = [..._links];
    final parsed = result.url == null ? null : cp.parseSongLink(result.url!);
    final link = parsed == null
        ? null
        : cp.SongLink(uri: parsed.uri, label: result.label);
    if (index == null) {
      if (link != null) links.add(link);
    } else if (link == null) {
      links.removeAt(index);
    } else {
      links[index] = link;
    }
    setState(() => _links = links);
  }

  void _apply() {
    for (final MapEntry(key: name, value: c) in _text.entries) {
      _values[name] = c.text;
    }
    var source = widget.source;
    for (final name in songDetailFields) {
      final value = _values[name]!.trim();
      if (value == (cp.sourceMetadata(source, name) ?? '')) continue;
      source = cp.setSourceMetadata(source, name, value);
    }
    // A tag typed but not added yet counts too.
    final tags = addTag(_tags, _tagInput.text, widget.tags);
    if (!_sameTags(tags, cp.sourceTags(source))) {
      source = cp.setSourceTags(source, tags);
    }
    source = cp.setSourceLinks(source, _links);
    Navigator.pop(context, source);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget field(
      String name,
      String label, {
      String? hint,
      bool number = false,
      bool autofocus = false,
    }) => TextFormField(
      key: ValueKey('songDetail-$name'),
      controller: _text[name],
      autofocus: autofocus,
      decoration: InputDecoration(labelText: label, hintText: hint),
      keyboardType: number ? TextInputType.number : TextInputType.text,
      inputFormatters: [
        if (number) FilteringTextInputFormatter.digitsOnly,
        // A closing brace would end the directive.
        FilteringTextInputFormatter.deny(RegExp(r'[{}\n]')),
      ],
      textInputAction: TextInputAction.next,
      onFieldSubmitted: name == 'time' ? (_) => _apply() : null,
    );
    Widget dropdown(
      String name,
      String label,
      String noneLabel,
      List<DetailOption> options,
    ) => DropdownButtonFormField<String>(
      key: ValueKey('songDetail-$name'),
      initialValue: _values[name],
      decoration: InputDecoration(labelText: label),
      menuMaxHeight: 640,
      // Long labels (e.g. "Capo: 3 (F#m)") are shortened in the field.
      isExpanded: true,
      items: [
        DropdownMenuItem(
          value: '',
          child: Text(noneLabel, overflow: TextOverflow.ellipsis),
        ),
        for (final o in options)
          DropdownMenuItem(
            value: o.value,
            child: Text(o.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => _values[name] = v ?? ''),
    );
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 16),
        Expanded(child: b),
      ],
    );

    final sequence = _values['x_sequence']!;
    final capo = _values['capo']!;
    final frets = [for (var f = 1; f <= maxCapoFret; f++) '$f'];
    // The capo options show the sounding key, as the song header does.
    final key = cp.Key.tryParse(_values['key']!);
    String capoLabel(int fret) => key == null
        ? l10n.capoLabel(fret)
        : l10n.capoLabelWithKey(
            fret,
            key.transpose(fret).format(widget.notation),
          );
    return AlertDialog(
      title: Text(l10n.songDetails),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field('title', l10n.title, autofocus: true),
              field('artist', l10n.artist),
              pair(
                KeyedSubtree(
                  key: ValueKey(_keyRevision),
                  child: dropdown(
                    'key',
                    l10n.metaKey,
                    l10n.noKey,
                    keyDetailOptions(_values['key']!, widget.notation),
                  ),
                ),
                dropdown('capo', l10n.capo, l10n.noCapo, [
                  if (capo.isNotEmpty && !frets.contains(capo))
                    (value: capo, label: capo),
                  for (final f in frets)
                    (value: f, label: capoLabel(int.parse(f))),
                ]),
              ),
              if (_keyGuess case final guess? when _values['key']!.isEmpty)
                _KeySuggestion(
                  guess: guess,
                  notation: widget.notation,
                  onPick: _pickKey,
                ),
              pair(
                field('tempo', l10n.metaTempo, number: true),
                field('time', l10n.metaTime, hint: l10n.timeHint),
              ),
              const SizedBox(height: 8),
              TagsField(
                key: const ValueKey('songDetail-tags'),
                tags: _tags,
                known: widget.tags,
                controller: _tagInput,
                onChanged: (tags) => setState(() => _tags = tags),
              ),
              const SizedBox(height: 8),
              // The sequence is edited in the dialog of the sets, not typed.
              InkWell(
                key: const ValueKey('songDetail-x_sequence'),
                onTap: _editSequence,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.sequenceLabel,
                    suffixIcon: Icon(
                      Icons.edit_outlined,
                      semanticLabel: l10n.sequenceChange,
                    ),
                  ),
                  child: sequence.isEmpty
                      ? Text(
                          l10n.noSequence,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        )
                      : SongSequenceView(cp.parseSequence(sequence)),
                ),
              ),
              if (_sequenceGuess case final guess? when sequence.isEmpty)
                _SequenceSuggestion(
                  sequence: guess,
                  onPick: () => setState(() => _values['x_sequence'] = guess),
                ),
              SectionHeader(
                l10n.songLinks,
                padding: SectionHeader.insetPadding,
              ),
              for (final (index, link) in _links.indexed)
                ListTile(
                  key: ValueKey('songDetail-link-$index'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(linkServiceIcon(link.service)),
                  title: Text(
                    link.label ?? linkServiceName(link.service) ?? link.domain,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    link.uri.toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    key: ValueKey('songDetail-editLink-$index'),
                    tooltip: l10n.editSongLink,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _editLink(index),
                  ),
                  onTap: () => _editLink(index),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('songDetail-addLink'),
                  icon: const Icon(Icons.add_link),
                  label: Text(l10n.addSongLink),
                  onPressed: _editLink,
                ),
              ),
              ExpansionTile(
                key: const ValueKey('songDetail-more'),
                title: Text(l10n.songDetailsMore),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                shape: const Border(),
                initiallyExpanded: _moreFields.any(
                  (name) => _values[name]!.isNotEmpty,
                ),
                children: [
                  field('subtitle', l10n.metaSubtitle),
                  field('composer', l10n.metaComposer),
                  field('lyricist', l10n.metaLyricist),
                  field('copyright', l10n.metaCopyright),
                  field('album', l10n.metaAlbum),
                  pair(
                    field('year', l10n.metaYear, number: true),
                    field('duration', l10n.metaDuration),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _apply, child: Text(l10n.ok)),
      ],
    );
  }
}

/// The keys suggested from the chords, as chips that set the key field.
class _KeySuggestion extends StatelessWidget {
  const _KeySuggestion({
    required this.guess,
    required this.notation,
    required this.onPick,
  });

  final cp.KeyGuess guess;
  final cp.ChordNotation notation;
  final ValueChanged<cp.Key> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget chip(cp.Key key) {
      final value = key.format(cp.ChordNotation.international);
      return ActionChip(
        key: ValueKey('songDetail-keyGuess-$value'),
        avatar: const Icon(Icons.auto_fix_high, size: 18),
        label: Text(key.format(notation)),
        tooltip: l10n.keyGuessUse(key.format(notation)),
        onPressed: () => onPick(key),
      );
    }

    return Container(
      // Left-aligned like the fields above, not centred in the column.
      width: double.infinity,
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        key: const ValueKey('songDetail-keyGuess'),
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.keyGuessHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          chip(guess.key),
          if (guess.alternative case final alternative?) chip(alternative),
        ],
      ),
    );
  }
}

/// The sequence suggested from the song's parts (#1445), as a chip that
/// fills the sequence field; like [_KeySuggestion], nothing is written
/// before the dialog is confirmed.
class _SequenceSuggestion extends StatelessWidget {
  const _SequenceSuggestion({required this.sequence, required this.onPick});

  final String sequence;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      // Left-aligned like the fields above, not centred in the column.
      width: double.infinity,
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        key: const ValueKey('songDetail-sequenceGuess'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.sequenceGuessHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          SongSequenceView(cp.parseSequence(sequence)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('songDetail-sequenceGuess-use'),
              onPressed: onPick,
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: Text(l10n.sequenceGuessUse),
            ),
          ),
        ],
      ),
    );
  }
}
