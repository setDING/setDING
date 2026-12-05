import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// [tags] with [text] added (#1550): trimmed, without braces, in the
/// spelling of [known] (the tags of the library) when one matches without
/// case. Unchanged when [text] is empty or the tag is already there.
List<String> addTag(List<String> tags, String text, List<String> known) {
  final typed = text.replaceAll(RegExp(r'[{}\n]'), '').trim();
  if (typed.isEmpty) return tags;
  final lower = typed.toLowerCase();
  if (tags.any((t) => t.toLowerCase() == lower)) return tags;
  final tag = known.firstWhere(
    (t) => t.toLowerCase() == lower,
    orElse: () => typed,
  );
  return [...tags, tag];
}

/// The tags of a song as chips that can be removed, and an input that adds
/// a tag, with suggestions from [known], the tags used in the library
/// (#1550). Enter, a comma or a tap on a suggestion adds the tag; what is
/// still in the input when the form is confirmed is read from [controller].
class TagsField extends StatefulWidget {
  const TagsField({
    super.key,
    required this.tags,
    required this.known,
    required this.onChanged,
    required this.controller,
  });

  final List<String> tags;
  final List<String> known;
  final ValueChanged<List<String>> onChanged;

  /// The input of a tag not added yet.
  final TextEditingController controller;

  @override
  State<TagsField> createState() => _TagsFieldState();
}

class _TagsFieldState extends State<TagsField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _add(String text) {
    widget.controller.clear();
    final tags = addTag(widget.tags, text, widget.known);
    if (!identical(tags, widget.tags)) widget.onChanged(tags);
    _focus.requestFocus();
  }

  /// The library's tags that start with [text], without the song's own.
  Iterable<String> _options(String text) {
    final lower = text.trim().toLowerCase();
    final used = {for (final t in widget.tags) t.toLowerCase()};
    return widget.known.where(
      (t) =>
          !used.contains(t.toLowerCase()) && t.toLowerCase().startsWith(lower),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InputDecorator(
      decoration: InputDecoration(labelText: l10n.tagsFilter),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final t in widget.tags)
            InputChip(
              key: ValueKey('tag-$t'),
              label: Text(t),
              deleteButtonTooltipMessage: l10n.remove,
              onDeleted: () => widget.onChanged([
                for (final s in widget.tags)
                  if (s != t) s,
              ]),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: RawAutocomplete<String>(
              textEditingController: widget.controller,
              focusNode: _focus,
              optionsBuilder: (value) => _options(value.text),
              onSelected: _add,
              fieldViewBuilder: (context, controller, focus, onSubmitted) =>
                  TextField(
                    key: const ValueKey('tags-input'),
                    controller: controller,
                    focusNode: focus,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: l10n.addTag,
                    ),
                    inputFormatters: [
                      // A brace or line break would end the directive.
                      FilteringTextInputFormatter.deny(RegExp(r'[{}\n]')),
                    ],
                    onChanged: (text) {
                      if (text.endsWith(',')) {
                        _add(text.substring(0, text.length - 1));
                      }
                    },
                    // Enter adds the typed tag, or the highlighted
                    // suggestion while the list is open.
                    onSubmitted: (text) {
                      if (_options(text).isEmpty) {
                        _add(text);
                      } else {
                        onSubmitted();
                      }
                    },
                  ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: AlignmentDirectional.topStart,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 260,
                      maxHeight: 216,
                    ),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      children: [
                        for (final (i, t) in options.indexed)
                          Builder(
                            builder: (context) {
                              final highlighted =
                                  AutocompleteHighlightedOption.of(context) ==
                                  i;
                              return ListTile(
                                key: ValueKey('tag-option-$t'),
                                dense: true,
                                selected: highlighted,
                                selectedTileColor: Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                                leading: const Icon(
                                  Icons.sell_outlined,
                                  size: 18,
                                ),
                                title: Text(t),
                                onTap: () => onSelected(t),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
