#!/usr/bin/env python3
"""CHANGELOG.md tool: the changelog is the source of the GitHub Release notes.

  changelog.py check [--version X.Y.Z]   validate the format (make check); with
                                         --version, that version needs a section
  changelog.py notes [--downloads [--macos-pending]] X.Y.Z print the release notes of a version
                                         (release.yml publishes them, with the
                                         download table of the release's files)
  changelog.py draft [--since vX.Y.Z]    group the commits since the last tag by
                                         Keep a Changelog category, as a starting
                                         point for the section in a release PR

Format: Keep a Changelog 1.1.0 (https://keepachangelog.com/en/1.1.0/), see
docs/development/releases.md#changelog. Standard library only.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_FILE = ROOT / "CHANGELOG.md"
REPO_URL = "https://github.com/setDING/setDING"
INSTALL_URL = "https://setding.app/en/start/install/"

# The download table of a GitHub Release (#1688): the file a user of each
# platform takes, by the suffix release.yml gives it after `setding-X.Y.Z`.
APP_DOWNLOADS = (
    ("Android", "-android.apk"),
    ("Windows", "-windows-x64-setup.exe"),
    ("macOS", "-macos.dmg"),
    ("Linux", "-linux-x64.AppImage"),
)
# What the line below the table names, for people who know what they look for.
OTHER_DOWNLOADS = (
    ("Windows without setup", "setding-{v}-windows-x64.zip"),
    ("macOS as zip", "setding-{v}-macos.zip"),
    ("Linux bundle", "setding-{v}-linux-x64.tar.gz"),
    ("server for amd64", "setding-server-{v}-linux-amd64.tar.gz"),
    ("server for arm64", "setding-server-{v}-linux-arm64.tar.gz"),
    ("checksums", "SHA256SUMS"),
    ("signed checksums of the app updates", "UPDATES"),
    ("their signature", "UPDATES.sig"),
    ("SBOMs", "setding-{v}-sbom.zip"),
)

# "Update required" comes first when devices must be updated (releases.md);
# the others are the Keep a Changelog categories in their recommended order.
CATEGORIES = [
    "Update required",
    "Added",
    "Changed",
    "Deprecated",
    "Removed",
    "Fixed",
    "Security",
]

VERSION = r"(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:-[0-9A-Za-z.-]+)?"
RELEASE_HEADING = re.compile(rf"^## \[({VERSION})\] - (\d{{4}}-\d{{2}}-\d{{2}})$")
UNRELEASED_HEADING = re.compile(r"^## \[Unreleased\]$")
LINK = re.compile(r"^\[([^\]]+)\]: (\S+)$")


class ChangelogError(Exception):
    pass


@dataclass
class Section:
    name: str  # version or "Unreleased"
    date: str | None
    line: int
    body: list[str] = field(default_factory=list)


@dataclass
class Changelog:
    sections: list[Section]
    links: dict[str, str]

    def section(self, version: str) -> Section | None:
        return next((s for s in self.sections if s.name == version), None)


def version_key(version: str) -> tuple:
    core, _, pre = version.partition("-")
    # A pre-release sorts before its release (1.0.0-beta.1 < 1.0.0).
    return tuple(int(p) for p in core.split(".")) + ((0, pre) if pre else (1, ""))


def parse(text: str) -> Changelog:
    """Parses and validates a changelog; raises ChangelogError on the first problem."""
    lines = text.splitlines()
    if not lines or lines[0] != "# Changelog":
        raise ChangelogError("line 1: must be '# Changelog'")

    sections: list[Section] = []
    links: dict[str, str] = {}
    current: Section | None = None
    for number, line in enumerate(lines, start=1):
        if line.startswith("## "):
            if links:
                raise ChangelogError(f"line {number}: section after the link definitions")
            match = RELEASE_HEADING.match(line)
            if match:
                current = Section(match.group(1), match.group(2), number)
            elif UNRELEASED_HEADING.match(line):
                if sections:
                    raise ChangelogError(f"line {number}: [Unreleased] must be the first section")
                current = Section("Unreleased", None, number)
            else:
                raise ChangelogError(
                    f"line {number}: expected '## [X.Y.Z] - YYYY-MM-DD' or '## [Unreleased]'"
                )
            sections.append(current)
            continue
        match = LINK.match(line)
        if match and current is not None:
            links[match.group(1)] = match.group(2)
            continue
        if links and line.strip():
            raise ChangelogError(f"line {number}: only link definitions may follow them")
        if current is not None:
            current.body.append(line)

    if not sections:
        raise ChangelogError("no version sections")
    for section in sections:
        _check_section(section)
    _check_order(sections)
    for section in sections:
        if section.name not in links:
            raise ChangelogError(f"[{section.name}]: missing link definition at the end")
    unused = set(links) - {s.name for s in sections}
    if unused:
        raise ChangelogError(f"link definitions without a section: {sorted(unused)}")
    return Changelog(sections, links)


def _check_section(section: Section) -> None:
    seen: list[str] = []
    entries = 0
    for offset, line in enumerate(section.body, start=section.line + 1):
        if line.startswith("### "):
            category = line[4:]
            if category not in CATEGORIES:
                raise ChangelogError(
                    f"line {offset}: unknown category '{category}' (allowed: {', '.join(CATEGORIES)})"
                )
            if category in seen:
                raise ChangelogError(f"line {offset}: category '{category}' appears twice")
            if seen and CATEGORIES.index(category) < CATEGORIES.index(seen[-1]):
                raise ChangelogError(
                    f"line {offset}: category '{category}' must come before '{seen[-1]}'"
                )
            seen.append(category)
        elif line.startswith("#"):
            raise ChangelogError(f"line {offset}: only '### <category>' headings inside a version")
        elif line.startswith("- "):
            if not seen:
                raise ChangelogError(f"line {offset}: entry outside a '### <category>'")
            entries += 1
    if section.name != "Unreleased" and entries == 0:
        raise ChangelogError(f"[{section.name}]: no entries")


def _check_order(sections: list[Section]) -> None:
    releases = [s for s in sections if s.name != "Unreleased"]
    for newer, older in zip(releases, releases[1:]):
        if version_key(newer.name) <= version_key(older.name):
            raise ChangelogError(
                f"line {older.line}: [{older.name}] must come after a lower version than "
                f"[{newer.name}] (newest first, each version once)"
            )
        # A patch release from a maintenance branch may follow a pre-release of
        # the next version (docs/development/releases.md, #1532).
        maintenance = "-" in newer.name and "-" not in older.name
        if newer.date < older.date and not maintenance:
            raise ChangelogError(f"line {older.line}: [{older.name}] is dated after [{newer.name}]")


def downloads(version: str, *, macos_pending: bool = False) -> str:
    """The download table of a release: one file per platform with a direct
    link, so nobody has to read the list of assets (#1688). With
    [macos_pending] the macOS build is not in the release yet (#2001)."""
    base = f"{REPO_URL}/releases/download/v{version}"
    rows = [
        f"| {platform} | Follows as soon as its build is done |"
        if macos_pending and platform == "macOS"
        else f"| {platform} | [setding-{version}{suffix}]({base}/setding-{version}{suffix}) |"
        for platform, suffix in APP_DOWNLOADS
    ]
    rows.append(f"| iPhone, iPad | TestFlight or the App Store, see [Installation]({INSTALL_URL}#ios) |")
    others = ", ".join(
        f"[{label}]({base}/{name.format(v=version)})" for label, name in OTHER_DOWNLOADS
        if not (macos_pending and "macos" in name)
    )
    return (
        "### Downloads\n\n"
        "| Device | File |\n|---|---|\n" + "\n".join(rows) + "\n\n"
        f"How to install and update: [Installation]({INSTALL_URL}).\n\n"
        f"Other files: {others}.\n"
    )


def release_notes(
    changelog: Changelog, version: str, *, with_downloads: bool = False, macos_pending: bool = False
) -> str:
    """The section of a version as GitHub Release notes, with the compare link
    and, for a published release, the download table last: the text starts
    with what is new (#1690)."""
    section = changelog.section(version)
    if section is None:
        raise ChangelogError(f"CHANGELOG.md has no section [{version}]")
    body = "\n".join(section.body).strip()
    link = changelog.links[version]
    label = "Full Changelog" if "/compare/" in link else "Source"
    tail = "\n" + downloads(version, macos_pending=macos_pending) if with_downloads else ""
    return f"{body}\n\n**{label}**: {link}\n{tail}"


def pubspec_version(root: Path = ROOT) -> str:
    text = (root / "app" / "pubspec.yaml").read_text(encoding="utf-8")
    match = re.search(r"^version: *([^+\s]+)", text, re.MULTILINE)
    if not match:
        raise ChangelogError("app/pubspec.yaml: no version")
    return match.group(1)


# --- draft ------------------------------------------------------------------

COMMIT = re.compile(r"^(?P<type>[a-z]+)(?:\((?P<scope>[^)]*)\))?(?P<breaking>!)?: (?P<subject>.+)$")


def draft(subjects: list[str]) -> str:
    """Groups Conventional Commit subjects by Keep a Changelog category.

    Only a starting point: the release PR rewrites the entries for users and
    drops what is not relevant to them (see releases.md#changelog).
    """
    groups: dict[str, list[str]] = {c: [] for c in CATEGORIES}
    skipped: list[str] = []
    for subject in subjects:
        match = COMMIT.match(subject)
        if not match:
            skipped.append(subject)
            continue
        kind, scope = match.group("type"), match.group("scope") or ""
        text = match.group("subject")
        text = text[0].upper() + text[1:]
        if match.group("breaking"):
            text = f"**Breaking:** {text}"
        if kind == "feat":
            groups["Added"].append(text)
        elif kind == "fix" and scope not in ("ci", "test"):
            groups["Fixed"].append(text)
        elif kind in ("perf", "refactor") or scope == "deps" or match.group("breaking"):
            groups["Changed"].append(text)
        elif kind == "chore" and scope == "release":
            continue
        else:
            skipped.append(subject)
    out = []
    for category, entries in groups.items():
        if entries:
            out.append(f"### {category}\n")
            out.extend(f"- {e}" for e in entries)
            out.append("")
    if skipped:
        out.append("<!-- Probably not relevant to users, check:")
        out.extend(f"  {s}" for s in skipped)
        out.append("-->")
    text = "\n".join(out).rstrip() + "\n"
    return re.sub(r"#(\d+)\b", rf"[#\1]({REPO_URL}/pull/\1)", text)


def _git(*args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(ROOT), *args], check=True, capture_output=True, text=True
    ).stdout


# --- CLI --------------------------------------------------------------------


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--file", type=Path, default=DEFAULT_FILE)
    commands = parser.add_subparsers(dest="command", required=True)
    check = commands.add_parser("check", help="validate CHANGELOG.md")
    check.add_argument("--version", help="require a section for this version ('pubspec': app/pubspec.yaml)")
    notes = commands.add_parser("notes", help="print the release notes of a version")
    notes.add_argument("version")
    notes.add_argument("--downloads", action="store_true", help="end with the download table of the release")
    notes.add_argument(
        "--macos-pending", action="store_true", help="the macOS files are not in the release yet (#2001)"
    )
    draft_cmd = commands.add_parser("draft", help="draft a section from the commits since the last tag")
    draft_cmd.add_argument("--since", help="tag to start from (default: the newest tag)")
    args = parser.parse_args(argv)

    try:
        if args.command == "draft":
            since = args.since or _git("describe", "--tags", "--abbrev=0").strip()
            subjects = _git("log", "--reverse", "--format=%s", f"{since}..HEAD").splitlines()
            print(draft(subjects), end="")
            print(
                "Also add the version's user notes in de-CH and en to "
                "app/assets/whats_new.json (docs/development/releases.md, ADR-0041).",
                file=sys.stderr,
            )
            return 0
        changelog = parse(args.file.read_text(encoding="utf-8"))
        if args.command == "check":
            version = pubspec_version() if args.version == "pubspec" else args.version
            if version and changelog.section(version) is None:
                raise ChangelogError(
                    f"no section [{version}]: a release PR adds it together with the version"
                )
            print(f"changelog: OK ({len(changelog.sections)} sections)")
        else:
            notes_text = release_notes(
                changelog,
                args.version.removeprefix("v"),
                with_downloads=args.downloads,
                macos_pending=args.macos_pending,
            )
            print(notes_text, end="")
        return 0
    except ChangelogError as error:
        print(f"{args.file.name}: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
