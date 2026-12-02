import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

String grid(String rows, {String start = '{start_of_grid}'}) =>
    '{title: T}\n$start\n$rows\n{end_of_grid}\n';

String bars(int n, [String chord = 'Bb5']) => '|${' $chord . . . |' * n}';

void main() {
  group('gridPartSizes', () {
    test('equal parts, the longer ones first', () {
      expect(gridPartSizes(8, 2), [4, 4]);
      expect(gridPartSizes(7, 2), [4, 3]);
      expect(gridPartSizes(5, 2), [3, 2]);
      expect(gridPartSizes(10, 3), [4, 3, 3]);
    });
  });

  group('findLongGridRows', () {
    test('rows of up to four bars are fine', () {
      expect(findLongGridRows(grid(bars(4))), isEmpty);
      expect(countChordProConversions(grid(bars(4))), 0);
    });

    test('bar lines outside grid sections are not rows', () {
      expect(findLongGridRows('{title: T}\n${bars(8)}\n'), isEmpty);
    });

    test('splits 8 bars into 4 + 4 (#1426)', () {
      final source = grid(bars(8));
      final rows = findLongGridRows(source);
      expect(rows.single.line, 3);
      expect(rows.single.measures, 8);
      expect(splitLongGridRows(source), grid('${bars(4)}\n${bars(4)}'));
    });

    test('7 into 4 + 3, 5 into 3 + 2, 12 into 4 + 4 + 4', () {
      expect(splitLongGridRows(grid(bars(7))), grid('${bars(4)}\n${bars(3)}'));
      expect(splitLongGridRows(grid(bars(5))), grid('${bars(3)}\n${bars(2)}'));
      expect(
        splitLongGridRows(grid(bars(12))),
        grid('${bars(4)}\n${bars(4)}\n${bars(4)}'),
      );
    });

    test('the left margin stays on the first part, the right on the last', () {
      expect(
        splitLongGridRows(
          grid('A |: C . | D . | E . | F . | G . | A . | B . :| x2'),
        ),
        grid('A |: C . | D . | E . | F . |\n| G . | A . | B . :| x2'),
      );
    });

    test('a repeat or volta sign at the split is divided', () {
      expect(
        splitLongGridRows(grid('| C | D | E | F :|: G | A | B | C |')),
        grid('| C | D | E | F :|\n|: G | A | B | C |'),
      );
      expect(
        splitLongGridRows(grid('| C | D | E | F |: G | A | B | C :|')),
        grid('| C | D | E | F |\n|: G | A | B | C :|'),
      );
      expect(
        splitLongGridRows(grid('|: C | D | E | F :|2 G | A | B | C |.')),
        grid('|: C | D | E | F :|\n|2 G | A | B | C |.'),
      );
      expect(
        splitLongGridRows(grid('| C | D | E | F || G | A | B | C |')),
        grid('| C | D | E | F ||\n| G | A | B | C |'),
      );
    });

    test('a strum row splits with its chord row, interleaved', () {
      expect(
        splitLongGridRows(
          grid(
            '${bars(6, 'G')}\n'
            '| s dn . up . | dn . up . | dn . up . | dn . up . '
            '| dn . up . | dn . up . |',
          ),
        ),
        grid(
          '${bars(3, 'G')}\n'
          '| s dn . up . | dn . up . | dn . up . |\n'
          '${bars(3, 'G')}\n'
          '| s dn . up . | dn . up . | dn . up . |',
        ),
      );
    });

    test('a strum row of another length leaves its chord row alone', () {
      final source = grid('${bars(8)}\n| S dn . | up . |');
      expect(findLongGridRows(source), isEmpty);
    });

    test('keeps indentation, CRLF and finds every grid section', () {
      final source = grid(
        '  ${bars(6)}',
        start: '{sog: label="Intro"}',
      ).replaceAll('\n', '\r\n');
      final split = splitLongGridRows('$source$source');
      final once = grid(
        '  ${bars(3)}\n  ${bars(3)}',
        start: '{sog: label="Intro"}',
      ).replaceAll('\n', '\r\n');
      expect(split, '$once$once');
      expect(findLongGridRows(split), isEmpty);
    });

    test('is one of the conversions', () {
      final source = grid('${bars(8)}\n\n${bars(6)}');
      expect(countChordProConversions(source), 2);
      final converted = applyChordProConversions(source);
      expect(converted, splitLongGridRows(source));
      expect(countChordProConversions(converted), 0);
    });

    test('the split source parses to rows of at most four measures', () {
      final song = parseChordPro(splitLongGridRows(grid(bars(8))));
      final rows = song.sections
          .expand((s) => s.lines)
          .whereType<GridLine>()
          .map((l) => l.row.tokens.whereType<GridBar>().length - 1);
      expect(rows, [4, 4]);
    });
  });

  group('splitGridRow', () {
    test('splits a parsed row like the source', () {
      final rows = splitGridRow(
        parseGridRow('A |: C . | D . | E . | F . :|: G . | A . | B . :| x2'),
        2,
      );
      expect(rows.map((r) => r.leftMargin), ['A', null]);
      expect(rows.map((r) => r.rightMargin), [null, 'x2']);
      expect(
        rows.map(
          (r) => [
            for (final t in r.tokens)
              if (t is GridBar) t.symbol,
          ],
        ),
        [
          ['|:', '|', '|', '|', ':|'],
          ['|:', '|', '|', ':|'],
        ],
      );
    });

    test('one part or too few measures keep the row', () {
      final row = parseGridRow('| C | D |');
      expect(splitGridRow(row, 1), [row]);
      expect(splitGridRow(parseGridRow('| C |'), 2), hasLength(1));
    });
  });

  group('splitLongGridRowsIn', () {
    final source = grid('${bars(8)}\n${bars(6)}');

    test('splits all rows without a selection', () {
      final edit = splitLongGridRowsIn(source, 0, 0)!;
      expect(edit.text, splitLongGridRows(source));
      expect(edit.base, source.indexOf('|'));
    });

    test('splits only the selected rows, which stay selected', () {
      final start = source.indexOf('\n|', source.indexOf('|')) + 1;
      final edit = splitLongGridRowsIn(source, start, start + 3)!;
      expect(edit.text, grid('${bars(8)}\n${bars(3)}\n${bars(3)}'));
      expect(
        edit.text.substring(edit.base, edit.extent),
        '${bars(3)}\n${bars(3)}',
      );
    });

    test('returns null when there is nothing to split', () {
      expect(splitLongGridRowsIn(grid(bars(4)), 0, 0), isNull);
    });
  });
}
