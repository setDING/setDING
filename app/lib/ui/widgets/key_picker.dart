import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' as cp;
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'dialogs.dart';

/// Normalizes a transposition to the shortest way: −5 … +6 semitones.
int normalizeSemitones(int value) {
  final n = ((value % 12) + 12) % 12;
  return n > 6 ? n - 12 : n;
}

/// One entry of the key picker.
class KeyOption {
  const KeyOption(this.semitones, this.label);

  /// Transposition relative to the base key (−5 … +6).
  final int semitones;
  final String label;

  bool get isOriginal => semitones == 0;
}

/// The twelve target keys for [base], in chromatic order starting at C.
/// Without a key, the options are plain semitone offsets (−5 … +6).
List<KeyOption> keyOptions(cp.Key? base, cp.ChordNotation notation) {
  final options = [
    for (var s = -5; s <= 6; s++)
      KeyOption(
        s,
        base == null ? formatSemitones(s) : base.transpose(s).format(notation),
      ),
  ];
  if (base != null) {
    int pitch(KeyOption o) => (base.tonic.pitch + o.semitones) % 12;
    options.sort((a, b) => pitch(a).compareTo(pitch(b)));
  }
  return options;
}

/// Dropdown to choose the key a song is played in.
///
/// [baseKey] is the key before this transposition (null if the song has no
/// key – then semitone offsets are offered). [onChanged] receives the
/// transposition in semitones (−5 … +6).
class KeyPicker extends StatelessWidget {
  const KeyPicker({
    super.key,
    required this.baseKey,
    required this.transpose,
    required this.notation,
    required this.onChanged,
    required this.tooltip,
    this.dense = false,
    this.hint,
    this.onUseForBand,
    this.songOffset,
    this.setOffset,
    this.menuKey,
  });

  final cp.Key? baseKey;
  final int transpose;
  final cp.ChordNotation notation;
  final ValueChanged<int> onChanged;

  /// Says whose key this is (personal, set or band), e.g. "My key – just
  /// for me", so the scope of the choice is clear.
  final String tooltip;

  /// Compact variant for list rows.
  final bool dense;

  /// Shown above the keys, e.g. how the band played the song before
  /// (ADR-0046).
  final String? hint;

  /// Makes the chosen key of a set the band's key (#1592); offered below
  /// the keys while the set's key differs from the band's. Null where the
  /// key is not a set's or the user may not change the band's key.
  final VoidCallback? onUseForBand;

  /// Set where [baseKey] is the band's key, in a set (ADR-0025, #1594):
  /// the transposition from it to the key the song is written in, 0 when
  /// the band plays the song as written. The entry of the band's key is
  /// then named as such and the song's own key as the original. Null where
  /// [baseKey] is the song's key.
  final int? songOffset;

  /// Set where the choice is a key for now in place of a set's (#1602):
  /// the set's transposition from [baseKey], whose entry is named as the
  /// set's key, so one tap leads back to it. Needs [songOffset].
  final int? setOffset;

  /// Opens the menu from elsewhere, with its `showButtonMenu` (#2097).
  final GlobalKey<PopupMenuButtonState<int>>? menuKey;

  /// Menu value of [onUseForBand], outside the semitones.
  static const _useForBand = 100;

  /// Height of the menu at most.
  static const _maxHeight = 640.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final options = keyOptions(baseKey, notation);
    final selected = normalizeSemitones(transpose);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final current = options.firstWhere(
      (o) => o.semitones == selected,
      orElse: () => options.first,
    );
    final original = switch (songOffset) {
      null => null,
      final offset => normalizeSemitones(offset),
    };
    // What an entry is, next to its key. Relative to the song: "Original"
    // or the distance. In a set: the distance to the band's key in a
    // column of its own, then the name of the band's and of the song's
    // own key, so the names line up (#1594).
    List<Widget> describe(KeyOption o) {
      if (original == null) {
        return [
          Text(
            o.isOriginal ? l10n.keyOriginal : formatSemitones(o.semitones),
            style: secondary,
          ),
        ];
      }
      final names = [
        if (setOffset case final set?
            when o.semitones == normalizeSemitones(set))
          l10n.keyOfSet,
        if (o.isOriginal) l10n.keyOfBand,
        if (o.semitones == original) l10n.keyOriginal,
      ];
      return [
        SizedBox(
          width: 32,
          child: Text(
            o.isOriginal ? '' : formatSemitones(o.semitones),
            style: secondary,
          ),
        ),
        if (names.isNotEmpty)
          Text(
            names.join(' · '),
            key: ValueKey('key-picker-name-${o.semitones}'),
            style: secondary,
          ),
      ];
    }

    final labelStyle =
        (dense ? theme.textTheme.titleSmall : theme.textTheme.titleMedium)
            ?.copyWith(
              color: current.isOriginal ? null : theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            );

    final picker = PopupMenuButton<int>(
      key: menuKey,
      tooltip: tooltip,
      initialValue: selected,
      onSelected: (value) {
        if (value == _useForBand) {
          onUseForBand?.call();
        } else if (value != selected) {
          onChanged(value);
        }
      },
      // Tall enough for all twelve keys without scrolling on tablets.
      constraints: const BoxConstraints(minWidth: 160, maxHeight: _maxHeight),
      // The hint has its own padding above the keys that scroll.
      menuPadding: hint == null ? null : EdgeInsets.zero,
      itemBuilder: (context) {
        final entries = <PopupMenuEntry<int>>[
          for (final o in options)
            CheckedPopupMenuItem<int>(
              value: o.semitones,
              checked: o.semitones == selected,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      o.label,
                      style: TextStyle(
                        fontWeight: o.isOriginal
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  ...describe(o),
                ],
              ),
            ),
          if (onUseForBand != null && selected != 0) ...[
            const PopupMenuDivider(),
            PopupMenuItem<int>(
              key: const Key('key-picker-use-for-band'),
              value: _useForBand,
              child: Row(
                children: [
                  Icon(
                    Icons.groups_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(l10n.keyUseForBand)),
                ],
              ),
            ),
          ],
        ];
        final hint = this.hint;
        if (hint == null) return entries;
        // The hint stays in place while the keys scroll (#1934). The
        // menu keeps a screen padding of 8 on each side.
        final screen =
            MediaQuery.sizeOf(context).height -
            MediaQuery.paddingOf(context).vertical -
            16;
        return [
          _PinnedHeaderMenu(
            header: PopupMenuItem<int>(
              key: const Key('key-picker-hint'),
              enabled: false,
              child: Row(
                children: [
                  Icon(
                    Icons.history,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(hint, style: secondary)),
                ],
              ),
            ),
            items: entries,
            selected: selected,
            maxHeight: math.min(_maxHeight, screen),
          ),
        ];
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: dense ? 4 : 0, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(current.label, style: labelStyle),
            Icon(
              Icons.arrow_drop_down,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
    if (dense) return picker;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.music_note,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          picker,
        ],
      ),
    );
  }
}

/// The entries of a key menu below a [header] that stays in place while
/// they scroll (#1934). The popup menu scrolls all its entries together, so
/// they go into this one entry of at most [maxHeight].
class _PinnedHeaderMenu extends PopupMenuEntry<int> {
  const _PinnedHeaderMenu({
    required this.header,
    required this.items,
    required this.selected,
    required this.maxHeight,
  });

  final Widget header;
  final List<PopupMenuEntry<int>> items;
  final int selected;
  final double maxHeight;

  @override
  double get height => kMinInteractiveDimension;

  @override
  bool represents(int? value) => false;

  @override
  State<_PinnedHeaderMenu> createState() => _PinnedHeaderMenuState();
}

class _PinnedHeaderMenuState extends State<_PinnedHeaderMenu> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Like the popup menu: the chosen key is in view when it opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_selectedKey.currentContext case final selected?) {
        Scrollable.ensureVisible(selected);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final highlight = Theme.of(context).highlightColor;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.header,
            const PopupMenuDivider(),
            Flexible(
              child: SingleChildScrollView(
                child: ListBody(
                  children: [
                    for (final item in widget.items)
                      if (item.represents(widget.selected))
                        ColoredBox(
                          key: _selectedKey,
                          color: highlight,
                          child: item,
                        )
                      else
                        item,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
