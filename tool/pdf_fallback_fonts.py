# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools"]
# ///
"""Builds the fallback fonts of the PDF exports in app/assets/fonts/ for
the signs Noto Sans lacks:

- NotoMusic-Accidentals.ttf (issue #1366): Noto Music (SIL OFL 1.1,
  https://github.com/notofonts/music) cut down to ♭ ♮ ♯ 𝄪 𝄫;
  also the fallback font of chords in the app (issue #2148).
- NotoMusic-Notes.ttf (issue #1961): Noto Music cut down to ♩ ♪, for the
  beat unit of a tempo; also the fallback font of the app's own texts.
- NotoSansMath-Arrows.ttf (issue #1359): Noto Sans Math (SIL OFL 1.1,
  https://github.com/notofonts/math) cut down to simple arrows, e.g. the
  strum arrows of grids ↑ ↓ ⇡ ⇣ and ↺.

The accidentals are drawn for staves: beside letters they are small and hang
below the baseline. They are enlarged and centred on the capitals (issue
#2148).

The line metrics of all are set to those of Noto Sans: their own ascent
and descent are much larger, so every line with such a sign would grow and
songs and set lists would no longer fit their page. The glyphs themselves
stay inside the Noto Sans line, so nothing is clipped.

Run with `uv run tool/pdf_fallback_fonts.py <NotoMusic-Regular.ttf>
<NotoSansMath-Regular.ttf>` (e.g. from /usr/share/fonts/noto/ of the
noto-fonts package, or the files of the Noto releases).
"""
import os
import sys

from fontTools import subset
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, 'app', 'assets', 'fonts')
# ♭ ♮ ♯, double sharp, double flat.
ACCIDENTALS = [0x266D, 0x266E, 0x266F, 0x1D12A, 0x1D12B]

# Quarter and eighth note.
NOTES = [0x2669, 0x266A]

# Simple arrows ← ↑ → ↓ ↔ ↕ ↖ ↗ ↘ ↙, ↺ ↻ and the dashed ⇡ ⇣ of strum
# lines (ADR-0012).
ARROWS = [*range(0x2190, 0x219A), 0x21BA, 0x21BB, 0x21E1, 0x21E3]


# Size of the accidentals beside letters, relative to those on a staff.
ACCIDENTAL_SCALE = 1.15


def fit_to_capitals(font: TTFont, cap_height: int) -> None:
    """Enlarges every glyph and centres it on the capital letters."""
    glyphs, glyf = font.getGlyphSet(), font['glyf']
    scale = ACCIDENTAL_SCALE
    fitted = {}
    for code, glyph_name in font.getBestCmap().items():
        if code not in ACCIDENTALS:
            continue
        glyph = glyf[glyph_name]
        middle = scale * (glyph.yMin + glyph.yMax) / 2
        pen = TTGlyphPen(None)
        glyphs[glyph_name].draw(
            TransformPen(pen, (scale, 0, 0, scale, 0, cap_height / 2 - middle)))
        fitted[glyph_name] = pen.glyph()
    for glyph_name, glyph in fitted.items():
        glyf[glyph_name] = glyph
        glyph.recalcBounds(glyf)
        advance, _ = font['hmtx'][glyph_name]
        font['hmtx'][glyph_name] = (round(advance * scale), glyph.xMin)


def build(source: str, wanted: list[int], name: str) -> None:
    # Keep the source's timestamps, so the output is reproducible.
    font = TTFont(source, recalcTimestamp=False)
    options = subset.Options()
    options.name_IDs = ['*']
    options.notdef_outline = True
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=wanted)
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

    if wanted is ACCIDENTALS:
        fit_to_capitals(font, sans['OS/2'].sCapHeight)

    # Every sign must fit inside the Noto Sans line.
    glyf, cmap = font['glyf'], font.getBestCmap()
    for code in wanted:
        glyph = glyf[cmap[code]]
        assert glyph.yMax <= font['hhea'].ascent, hex(code)
        assert glyph.yMin >= font['hhea'].descent, hex(code)

    out = os.path.join(FONTS, name)
    font.save(out)
    print(f'Wrote {os.path.relpath(out, ROOT)} ({os.path.getsize(out)} bytes)')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    build(sys.argv[1], ACCIDENTALS, 'NotoMusic-Accidentals.ttf')
    build(sys.argv[1], NOTES, 'NotoMusic-Notes.ttf')
    build(sys.argv[2], ARROWS, 'NotoSansMath-Arrows.ttf')
