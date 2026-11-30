# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools"]
# ///
"""Builds app/assets/fonts/NotoMusic-Accidentals.ttf, the fallback font of
the PDF exports for the accidentals Noto Sans lacks (issue #1366).

Noto Music (SIL OFL 1.1, https://github.com/notofonts/music) is cut down to
♭ ♮ ♯ 𝄪 𝄫 and its line metrics are set to those of Noto Sans: its own
ascent and descent are much larger, so every line with a ♭ would grow and
set lists would no longer fit their page. The glyphs themselves stay inside
the Noto Sans line, so nothing is clipped.

Run with `uv run tool/pdf_accidentals_font.py <NotoMusic-Regular.ttf>`
(e.g. /usr/share/fonts/noto/NotoMusic-Regular.ttf from the noto-fonts
package, or the file of a Noto Music release).
"""
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, 'app', 'assets', 'fonts')
OUT = os.path.join(FONTS, 'NotoMusic-Accidentals.ttf')

# ♭ ♮ ♯, double sharp, double flat.
ACCIDENTALS = [0x266D, 0x266E, 0x266F, 0x1D12A, 0x1D12B]


def main(source: str) -> None:
    font = TTFont(source)
    options = subset.Options()
    options.name_IDs = ['*']
    options.notdef_outline = True
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=ACCIDENTALS)
    subsetter.subset(font)

    sans = TTFont(os.path.join(FONTS, 'NotoSans-Regular.ttf'))
    assert font['head'].unitsPerEm == sans['head'].unitsPerEm
    for table, fields in [
        ('hhea', ['ascent', 'descent', 'lineGap']),
        ('OS/2', [
            'sTypoAscender', 'sTypoDescender', 'sTypoLineGap',
            'usWinAscent', 'usWinDescent',
        ]),
    ]:
        for field in fields:
            setattr(font[table], field, getattr(sans[table], field))

    # Every accidental must fit inside the Noto Sans line.
    glyf, cmap = font['glyf'], font.getBestCmap()
    for code in ACCIDENTALS:
        glyph = glyf[cmap[code]]
        assert glyph.yMax <= font['hhea'].ascent, hex(code)
        assert glyph.yMin >= font['hhea'].descent, hex(code)

    font.save(OUT)
    print(f'Wrote {os.path.relpath(OUT, ROOT)} ({os.path.getsize(OUT)} bytes)')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
