import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/text_diff.dart';

/// The rows as `left | right`, differing words in `<…>`, after a sign for
/// the kind: `=`, `~` changed, `<` only left, `>` only right.
List<String> rows(String left, String right) => [
  for (final r in diffLines(left, right))
    '${switch (r.kind) {
          LineDiffKind.same => '=',
          LineDiffKind.changed => '~',
          LineDiffKind.onlyLeft => '<',
          LineDiffKind.onlyRight => '>',
        }} ${r.left?.map((s) => s.text).join() ?? ''}'
        '|${r.right?.map((s) => s.text).join() ?? ''}',
];

void main() {
  test('equal texts have no differences', () {
    expect(rows('a\nb', 'a\nb'), ['= a|a', '= b|b']);
    expect(rows('', ''), isEmpty);
  });

  test('line breaks at the end and their kind are no difference', () {
    expect(rows('a\r\nb\r\n', 'a\nb'), ['= a|a', '= b|b']);
  });

  test('a changed line stands next to its other version', () {
    final diff = diffLines(
      '{title: Song}\n{key: G}\n[G]Morning light',
      '{title: Song}\n{key: A}\n[A]Morning light',
    );
    expect(diff.map((r) => r.kind), [
      LineDiffKind.same,
      LineDiffKind.changed,
      LineDiffKind.changed,
    ]);
    expect(diff[1].left, const [
      DiffSpan('{key: '),
      DiffSpan('G', differs: true),
      DiffSpan('}'),
    ]);
    expect(diff[2].right, const [
      DiffSpan('['),
      DiffSpan('A', differs: true),
      DiffSpan(']Morning light'),
    ]);
  });

  test('added and removed lines stand alone, the lines below stay aligned', () {
    expect(rows('a\nc\nd', 'a\nb\nc'), ['= a|a', '> |b', '= c|c', '< d|']);
    expect(rows('', 'a\nb'), ['> |a', '> |b']);
  });

  test('in a block of changes similar lines are paired, others are not', () {
    expect(
      rows(
        'x\n[G]Morning light on the hill\ny',
        'x\n{comment: Solo}\n[A]Morning light on the hills\ny',
      ),
      [
        '= x|x',
        '> |{comment: Solo}',
        '~ [G]Morning light on the hill|[A]Morning light on the hills',
        '= y|y',
      ],
    );
  });

  test('a moved chord is marked, umlauts and accidentals are one word', () {
    final moved = diffLines('A[G]mazing', '[G]Amazing').single;
    expect(moved.kind, LineDiffKind.changed);
    expect(moved.left!.map((s) => s.text).join(), 'A[G]mazing');
    expect(moved.right!.map((s) => s.text).join(), '[G]Amazing');
    expect(diffLines('[F#m]schön', '[Gm]schöner').single.left, const [
      DiffSpan('['),
      DiffSpan('F#m', differs: true),
      DiffSpan(']'),
      DiffSpan('schön', differs: true),
    ]);
  });

  test('both texts can be read back from the rows, also of large texts', () {
    String text(int seed, int lines) =>
        [for (var i = 0; i < lines; i++) 'line ${i * seed % 97} $seed']
            .join('\n');
    for (final (a, b) in [
      (text(3, 120), text(5, 90)),
      (text(3, 3000), text(7, 2500)),
      ('a\n\nb\n\nc', '\na\nb\n\n\nd'),
    ]) {
      final diff = diffLines(a, b);
      String join(Iterable<List<DiffSpan>?> side) => [
        for (final spans in side)
          if (spans != null) spans.map((s) => s.text).join(),
      ].join('\n');
      expect(join(diff.map((r) => r.left)), a);
      expect(join(diff.map((r) => r.right)), b);
    }
  });
}
