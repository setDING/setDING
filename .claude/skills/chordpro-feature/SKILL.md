---
name: chordpro-feature
description: Add or change a ChordPro directive or rendering feature in setDING (parser in packages/chordpro, app renderer, song PDF). Covers the x_ prefix rule for custom directives, the feature showcase regression file, both renderers, example songs and `make examples`. Use for any change to what setDING reads from or shows of a .cho file.
---

# ChordPro feature

Rules: root `AGENTS.md`, "ChordPro features"; parsing in the client (ADR-0003),
song PDF (ADR-0074).

## Steps

1. **Directive name.** A directive the ChordPro specification does not define
   is a setDING custom directive and **must start with `x_`** (e.g.
   `{x_sequence}`). Never add an unprefixed non-standard directive.
2. **Parser / model** in `packages/chordpro/` with package tests
   (`dart test` there). Validation warnings go through the existing validation
   (`packages/chordpro/test/validation_test.dart`).
3. **App renderer** (`app/lib/ui/…`) with widget tests.
4. **Song PDF** (`app/lib/ui/pdf/song_pdf.dart`) - the second renderer: the
   feature must print there too.
5. **Showcase.** Extend `docs/examples/feature-showcase.cho` so it uses the
   feature. It is a regression test in:
   - `packages/chordpro/test/showcase_test.dart`
   - `app/test/showcase_test.dart`
   - `app/test/song_pdf_test.dart`
   - and is also read by `layout_consistency_test.dart`, `highlight_test.dart`,
     `lyric_slides_test.dart`, `key_guess_test.dart`, `fuzz_test.dart`
   Extend the assertions for the new feature, not only the input.
6. **Example song** (if users should try it): `docs/examples/<name>-de.cho` and
   `<name>-en.cho`, shown on the website with `<ExampleSong name="<name>-de" />`.
7. **`make examples`** rebuilds `feature-showcase.zip` and the song archives;
   commit them.
8. A visible feature also follows the `feature-checklist` skill (website page,
   screenshot, l10n).

## Gate

A change in `packages/chordpro/` runs the package and the app jobs of
`make check`. `make fuzz` is worth running when the parser changed.
