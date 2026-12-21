/// Reading and changing metadata directives in the ChordPro source text,
/// for forms that edit e.g. the title or key without the user searching for
/// the directive (the text stays the source of truth, ADR-0003).
library;

import 'directive_names.dart';
import 'links.dart';

/// A metadata directive found in the source: [start]/[end] cover the value.
class _Found {
  const _Found(this.lineStart, this.lineEnd, this.start, this.end);

  /// The line including its line break.
  final int lineStart;
  final int lineEnd;
  final int start;
  final int end;
}

final _directiveLine = RegExp(
  r'^([ \t]*\{[ \t]*([A-Za-z_][\w-]*)(?:[ \t]*:[ \t]*|[ \t]+|(?=\})))'
  r'([^}\n]*)\}[ \t]*$',
);
final _metaValue = RegExp(r'^([A-Za-z_][\w-]*)(?:[ \t]+|$)');
final _newSong = RegExp(r'^[ \t]*\{[ \t]*(new_song|ns)[ \t]*\}');

/// Walks the lines of the first song in [source] (up to `{new_song}`).
Iterable<(int, int, String)> _lines(String source) sync* {
  var pos = 0;
  while (pos < source.length) {
    final lineEnd = source.indexOf('\n', pos);
    final end = lineEnd < 0 ? source.length : lineEnd;
    final line = source.substring(pos, end);
    if (pos > 0 && _newSong.hasMatch(line)) return;
    yield (pos, end, line);
    pos = lineEnd < 0 ? source.length : lineEnd + 1;
  }
}

String _canonical(String name) =>
    metaDirectiveAliases[name.toLowerCase()] ?? name.toLowerCase();

_Found? _find(String source, String name) {
  for (final (start, end, line) in _lines(source)) {
    final m = _directiveLine.firstMatch(line);
    if (m == null) continue;
    final directive = m.group(2)!.toLowerCase();
    var value = m.group(3)!;
    var valueStart = start + m.group(1)!.length;
    if (directive == 'meta') {
      final meta = _metaValue.firstMatch(value);
      if (meta == null || _canonical(meta.group(1)!) != name) continue;
      valueStart += meta.end;
      value = value.substring(meta.end);
    } else if (_canonical(directive) != name) {
      continue;
    }
    final trimmed = value.trimRight();
    final lineEnd = end < source.length ? end + 1 : end;
    return _Found(start, lineEnd, valueStart, valueStart + trimmed.length);
  }
  return null;
}

/// Value of the first directive for metadata [name] (e.g. `title`, also
/// written as `{t: …}` or `{meta: title …}`) in the first song of
/// [source]; null when there is none.
String? sourceMetadata(String source, String name) {
  final found = _find(source, _canonical(name));
  if (found == null) return null;
  return source.substring(found.start, found.end).trim();
}

/// The `{tag}` values of the first song of [source] in document order
/// (also written as `{meta: tag …}`), without empty ones.
List<String> sourceTags(String source) => [
  for (final (_, value) in _tagLines(source))
    if (value.isNotEmpty) value,
];

/// The lines of the `{tag}` directives of the first song of [source] (start
/// and end of the line without its line break) with their trimmed values.
Iterable<((int, int), String)> _tagLines(String source) sync* {
  for (final (start, end, line) in _lines(source)) {
    final m = _directiveLine.firstMatch(line);
    if (m == null) continue;
    var value = m.group(3)!;
    if (m.group(2)!.toLowerCase() == 'meta') {
      final meta = _metaValue.firstMatch(value);
      if (meta == null || _canonical(meta.group(1)!) != 'tag') continue;
      value = value.substring(meta.end);
    } else if (_canonical(m.group(2)!) != 'tag') {
      continue;
    }
    yield ((start, end), value.trim());
  }
}

/// Sets the tags of the first song of [source] to [tags] (#1550): `{tag}`
/// lines of tags no longer wanted are removed, missing ones are added after
/// the last `{tag}` line (at the end of the header without one). Tags match
/// without case; a kept tag is rewritten only when its spelling differs, so
/// unchanged tags leave [source] as it is.
String setSourceTags(String source, List<String> tags) {
  final wanted = <String, String>{};
  for (final t in tags) {
    final tag = t.replaceAll(RegExp(r'[{}\n]'), '').trim();
    if (tag.isNotEmpty) wanted.putIfAbsent(tag.toLowerCase(), () => tag);
  }
  final lines = _tagLines(source).toList();
  final kept = <String>{};
  int? after;
  // Back to front, so that earlier offsets stay valid.
  var out = source;
  for (final ((start, end), value) in lines.reversed) {
    final key = value.toLowerCase();
    // Repeated tags are dropped; the first line of a tag stays.
    final first = lines.firstWhere((l) => l.$2.toLowerCase() == key).$1;
    final tag = first == (start, end) ? wanted[key] : null;
    if (tag == null) {
      final lineEnd = end < out.length ? end + 1 : end;
      // The last line goes with the line break before it.
      final lineStart = lineEnd == end && start > 0 ? start - 1 : start;
      out = out.replaceRange(lineStart, lineEnd, '');
      if (after != null) after -= lineEnd - lineStart;
      continue;
    }
    kept.add(key);
    var lineEnd = end;
    if (tag != value) {
      final indent = RegExp(r'^[ \t]*').firstMatch(out.substring(start))!;
      final line = '${indent.group(0)}{tag: $tag}';
      out = out.replaceRange(start, end, line);
      if (after != null) after += line.length - (end - start);
      lineEnd = start + line.length;
    }
    after ??= lineEnd;
  }
  final added = [
    for (final MapEntry(:key, :value) in wanted.entries)
      if (!kept.contains(key)) '{tag: $value}',
  ];
  if (added.isEmpty) return out;
  if (after != null) {
    return out.replaceRange(after, after, '\n${added.join('\n')}');
  }
  final pos = metadataHeaderEnd(out);
  final prefix = pos > 0 && out[pos - 1] != '\n' ? '\n' : '';
  return out.replaceRange(pos, pos, '$prefix${added.join('\n')}\n');
}

/// [source] with every tag of its first song replaced by [map] of it, in
/// place (#1552): a tag mapped to null or an empty text loses its line, and
/// so does a tag that then repeats an earlier one (without case). Lines
/// whose tag stays the same are not touched.
String mapSourceTags(String source, String? Function(String tag) map) {
  final seen = <String>{};
  final edits = <((int, int), String?)>[];
  for (final (range, value) in _tagLines(source)) {
    if (value.isEmpty) continue;
    final mapped = map(value)?.replaceAll(RegExp(r'[{}\n]'), '').trim() ?? '';
    if (mapped.isEmpty || !seen.add(mapped.toLowerCase())) {
      edits.add((range, null));
    } else if (mapped != value) {
      edits.add((range, mapped));
    }
  }
  var out = source;
  for (final ((start, end), tag) in edits.reversed) {
    if (tag == null) {
      final lineEnd = end < out.length ? end + 1 : end;
      // The last line goes with the line break before it.
      final lineStart = lineEnd == end && start > 0 ? start - 1 : start;
      out = out.replaceRange(lineStart, lineEnd, '');
    } else {
      final indent = RegExp(r'^[ \t]*').firstMatch(out.substring(start))!;
      out = out.replaceRange(start, end, '${indent.group(0)}{tag: $tag}');
    }
  }
  return out;
}

/// The tags of [source] that [known] (the tags of the library, one spelling
/// per tag) writes differently, e.g. `rock` for `Rock` (#1551): each with
/// the spelling of the song and that of the library, without duplicates.
List<({String tag, String known})> differingTagSpellings(
  String source,
  List<String> known,
) {
  if (known.isEmpty) return const [];
  final byKey = {for (final t in known) t.toLowerCase(): t};
  final seen = <String>{};
  return [
    for (final tag in sourceTags(source))
      if (byKey[tag.toLowerCase()] case final k? when k != tag && seen.add(tag))
        (tag: tag, known: k),
  ];
}

/// [source] with the tags [differingTagSpellings] finds written as in
/// [known]; other tags and lines stay as they are.
String adoptTagSpellings(String source, List<String> known) {
  final fixes = {
    for (final f in differingTagSpellings(source, known)) f.tag: f.known,
  };
  if (fixes.isEmpty) return source;
  var out = source;
  for (final ((start, end), value) in _tagLines(source).toList().reversed) {
    final tag = fixes[value];
    if (tag == null) continue;
    final indent = RegExp(r'^[ \t]*').firstMatch(out.substring(start))!;
    out = out.replaceRange(start, end, '${indent.group(0)}{tag: $tag}');
  }
  return out;
}

/// Offset after the header of [source]: the directive lines at the top,
/// before the first empty line, other text or section.
int metadataHeaderEnd(String source) {
  final header = RegExp(
    r'^[ \t]*\{(?!start_of|so[a-z]\b|new_song)[^}]*\}[ \t]*$',
  );
  var next = 0;
  for (final (start, end, line) in _lines(source)) {
    if (line.trim().isEmpty || !header.hasMatch(line)) return start;
    next = end + 1;
  }
  // A first song of only directives ends at its `{new_song}`, not at the
  // end of the last song (#1244).
  return next < source.length ? next : source.length;
}

/// Sets metadata [name] to [value] in [source]: the value of an existing
/// directive is replaced in place, a missing one is added at the end of the
/// header as `{name: value}`, and an empty [value] removes the directive.
String setSourceMetadata(String source, String name, String? value) {
  final canonical = _canonical(name);
  final text = value?.trim() ?? '';
  final found = _find(source, canonical);
  if (found == null) {
    if (text.isEmpty) return source;
    final pos = metadataHeaderEnd(source);
    final prefix = pos > 0 && source[pos - 1] != '\n' ? '\n' : '';
    return source.replaceRange(pos, pos, '$prefix{$canonical: $text}\n');
  }
  if (text.isEmpty) {
    return source.replaceRange(found.lineStart, found.lineEnd, '');
  }
  // `{key}` without a separator needs one before the new value.
  final needsSeparator =
      found.start == found.end &&
      source[found.start - 1] != ':' &&
      source[found.start - 1] != ' ';
  return source.replaceRange(
    found.start,
    found.end,
    needsSeparator ? ': $text' : text,
  );
}

final _linkLine = RegExp(r'^[ \t]*\{[ \t]*x_link\b');

/// Adds `{x_link: url | label}` to [source]: after the last `{x_link}` of
/// the first song, otherwise at the end of the header (song sources).
String addSourceLink(String source, String url, {String? label}) {
  final directive = songLinkDirective(url, label: label);
  int? after;
  for (final (_, end, line) in _lines(source)) {
    if (_linkLine.hasMatch(line)) after = end;
  }
  if (after != null) {
    return source.replaceRange(after, after, '\n$directive');
  }
  final pos = metadataHeaderEnd(source);
  final prefix = pos > 0 && source[pos - 1] != '\n' ? '\n' : '';
  return source.replaceRange(pos, pos, '$prefix$directive\n');
}

/// Replaces the source at [index] of `Song.links` (the `{x_link}`
/// directives of the first song with a usable URL, in document order) in
/// [source] with `{x_link: url | label}`; a null [url] removes its line.
/// Returns [source] unchanged when there is no such link.
String replaceSourceLink(
  String source,
  int index,
  String? url, {
  String? label,
}) {
  var i = 0;
  for (final (start, end, line) in _lines(source)) {
    final m = _directiveLine.firstMatch(line);
    if (m == null || m.group(2)!.toLowerCase() != 'x_link') continue;
    if (parseSongLink(m.group(3)!) == null) continue;
    if (i++ != index) continue;
    if (url == null) {
      final lineEnd = end < source.length ? end + 1 : end;
      // The last line goes with the line break before it.
      final lineStart = lineEnd == end && start > 0 ? start - 1 : start;
      return source.replaceRange(lineStart, lineEnd, '');
    }
    final indent = RegExp(r'^[ \t]*').firstMatch(line)!.group(0)!;
    return source.replaceRange(
      start,
      end,
      '$indent${songLinkDirective(url, label: label)}',
    );
  }
  return source;
}

/// The sources of the first song of [source]: its `{x_link}` directives with
/// a usable URL, in document order (the indices of [replaceSourceLink]).
List<SongLink> sourceLinks(String source) => [
  for (final (_, _, line) in _lines(source))
    if (_directiveLine.firstMatch(line) case final m?
        when m.group(2)!.toLowerCase() == 'x_link')
      ?parseSongLink(m.group(3)!),
];

/// Sets the sources of the first song of [source] to [links] (#1928): the
/// link at each index is rewritten only when it changed, links no longer
/// wanted lose their line and new ones follow the last `{x_link}`. Lines
/// whose value is no usable URL stay as they are, and unchanged links leave
/// [source] as it is.
String setSourceLinks(String source, List<SongLink> links) {
  final current = sourceLinks(source);
  var out = source;
  for (var i = 0; i < links.length && i < current.length; i++) {
    if (links[i] == current[i]) continue;
    out = replaceSourceLink(
      out,
      i,
      links[i].uri.toString(),
      label: links[i].label,
    );
  }
  // Back to front, so that the indices of the earlier links stay valid.
  for (var i = current.length - 1; i >= links.length; i--) {
    out = replaceSourceLink(out, i, null);
  }
  for (final link in links.skip(current.length)) {
    out = addSourceLink(out, link.uri.toString(), label: link.label);
  }
  return out;
}
