---
name: adr
description: Create, change or supersede a setDING Architecture Decision Record and keep docs/architecture/README.md and ARCHITECTURE.md in sync. Use when a change makes or changes an architectural decision (technology, library, data model, sync, security, platform, structural UX principle), resolves an ADR open point, or when code would deviate from an accepted ADR.
---

# ADR upkeep

Rules: root `AGENTS.md`, "Keeping the ADRs up to date". ADRs live in
`docs/architecture/adr/`, the index in `docs/architecture/README.md` §10.

## Code deviates from an accepted ADR

Stop and ask the owner first (AskUserQuestion): adapt the code, or change the
ADR? Never leave the two out of sync.

## New decision

1. Next free number: `ls docs/architecture/adr | grep -E '^[0-9]{4}' | tail -1`, +1.
   Check open PRs for a number already taken
   (`gh pr list --search "adr in:title" --state open`).
2. Copy `adr/template.md` to `NNNN-short-title.md` (English, kebab-case).
3. **Status: `Proposed`** - only the owner accepts or rejects. Date = today.
4. Fill Context, Decision, Alternatives (table), Consequences, a first
   Decision log entry, Open points.

## Changed decision

- Edit the ADR and add a dated line to its *Decision log*.
- A resolved open point moves from *Open points* to the *Decision log*.
- Replaced: set the old one to `Superseded by ADR-XXXX` (never delete it) and
  link back from the new one.

## Always, in the same PR

In `docs/architecture/README.md`:

- [ ] §3 Solution strategy table
- [ ] §5 Domain model (if entities/fields changed)
- [ ] §8 Roadmap (if scope/phase changed)
- [ ] §9 Open questions (add / remove)
- [ ] §10 ADR index row: number, title, status

`ARCHITECTURE.md`: update when a top-level folder or a folder of `app/lib/` is
added, removed or renamed, or an invariant or boundary changes. It holds only
rarely changing facts - no feature details, issue numbers or code links.
`app/test/architecture_test.dart` fails on a stale codemap.

Accepting an ADR is a "human must decide" case: if the PR needs acceptance,
label it `needs-human`.
