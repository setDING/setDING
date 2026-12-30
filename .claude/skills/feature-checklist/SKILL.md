---
name: feature-checklist
description: Definition of done for a new or visibly changed setDING feature - UI rules and shared widgets, texts in all six ARB files plus `make l10n`, website page in de and en, screenshot test and rendered images, tests, ADR and ARCHITECTURE.md upkeep. Use before opening a PR for any change a user can see (screens, dialogs, hints, import reports, settings), and when planning such a feature.
---

# Feature checklist

Go through every item; mark what does not apply with a reason in the PR body.

## UI (ADR-0051, [`ui-design.md`](../../../docs/development/ui-design.md) §11)

- [ ] Shared widgets from `app/lib/ui/widgets/`: `SectionHeader`, `confirm()` /
      `destructiveButtonStyle()`, `showMessage…` / `showUndo()`, `AsyncBody`,
      `EmptyState`, `SidePanel`, `PageWidth`, `MenuAction`, `AppBarActions`.
- [ ] Colours only from the colour scheme or `StatusColors`; spacing in steps of 4.
- [ ] Tooltips on icon buttons; shortcuts and Esc behave (ADR-0049).
- [ ] New action in live mode: **ask the owner** whether it can also be chosen as a
      quick action (`LiveQuickAction`), and record the answer (ui-design.md §5).
- [ ] New screen: path in `routes.dart`, opened with `context.push`.
- [ ] Data only through `app/lib/data/`, no own database queries.
- [ ] Song list / song picker changes go into `app/lib/ui/songs/song_list.dart`
      (+ `song_list_filters.dart`, `song_tile.dart`) so both get them.
- [ ] A concept that needs more than a hint has a `DocsHelpButton`.
- [ ] `app/test/ui_rules_test.dart` passes; a deliberate exception changes
      `ui-design.md` first.

## Texts (ADR-0008)

- [ ] No hard-coded UI text. Every new key in **all six** ARB files:
      `app/lib/l10n/app_{de,en,fr,it,es,pt}.arb`. German (`de-CH`, no "ß") is
      the reference.
- [ ] `make l10n` run and `app/lib/l10n/generated/` committed (builds do not
      regenerate it).

## Permissions

- [ ] Does the feature let a role do something new? Then follow the
      `server-permission` skill in the same PR.

## Website ([`website.md`](../../../docs/development/website.md), ADR-0030)

- [ ] Page in `website/src/content/docs/<path>` (de, "du", same terms and
      **bold** button labels as `app_de.arb`) **and** `en/<path>`.
- [ ] Links absolute without domain (`/foo/bar/`, `/en/foo/bar/`).
- [ ] A page the app's help button opens (`DocsPage` in
      `app/lib/ui/widgets/docs_link.dart`) is never renamed without the enum.

## Screenshot ([`docs/screenshots/README.md`](../../../docs/screenshots/README.md))

- [ ] Screenshot test in `app/test_screenshots/` (de and en) - also for hints,
      dialogs and import reports, not only whole screens.
- [ ] A line in `tool/copy-screenshots.sh`.
- [ ] `make screenshots ONLY="<test name regex>"` - **only** this PR's
      screenshots; commit `docs/screenshots/<name>.png` and `<name>_de.png`.
- [ ] Image imported in the MDX page of both languages, with a useful alt text
      (it is the zoom caption).

## Tests and docs

- [ ] Tests for the new behaviour (unit/widget; server tests for server parts).
- [ ] An architectural decision? -> `adr` skill. A new/renamed folder in
      `app/lib/` or a changed invariant? -> update `ARCHITECTURE.md`
      (`app/test/architecture_test.dart` checks the codemap).
- [ ] Do **not** touch `CHANGELOG.md` or `whats_new.json`; the release PR writes them.
