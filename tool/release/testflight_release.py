#!/usr/bin/env python3
"""Hands a TestFlight build to the external testers (#2168, ADR-0073).

    testflight_release.py release <version> <build number> <group>
    testflight_release.py check   <version> <build number> <group>

<version> is the full version of the release (X.Y.Z or X.Y.Z-beta.N), <group>
the name of the group of external testers.

release  waits until Apple has processed the uploaded build, fills "What to
         Test" in the languages of the app's TestFlight page (a text that is
         there already stays), has the testers notified, submits the build for
         Beta App Review when it needs one and adds it to the group. Running
         it again is harmless.
check    changes nothing and does not wait: prints the state of the build and
         the text it would get.

"What to Test" is the version's entry in testflight_notes.json, for a version
whose general notes tell little to people on an iPad, otherwise its notes in
app/assets/whats_new.json.

Environment: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, as in
appstore_version.py. This never submits anything to the App Store.
"""

from __future__ import annotations

import json
import os
import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from appstore_version import (  # noqa: E402
    WHATS_NEW, AppStoreError, find_app, http, query, token, whats_new_text)
from play_notes import FALLBACK  # noqa: E402

NOTES = Path(__file__).resolve().parent / "testflight_notes.json"
# Apple processes a build within a few minutes up to an hour.
WAIT_SECONDS = 90 * 60
POLL_SECONDS = 60
# The token is valid for 10 minutes, the wait is longer.
TOKEN_SECONDS = 5 * 60

SUBMIT = "READY_FOR_BETA_SUBMISSION"
# External states of a build that needs no submission (any more).
SUBMITTED = {"WAITING_FOR_BETA_REVIEW", "IN_BETA_REVIEW", "BETA_APPROVED",
             "READY_FOR_BETA_TESTING", "IN_BETA_TESTING"}


def renewing(connect, clock=time.monotonic):
    """A transport that gets a new one from connect() before its token expires."""
    current, since = None, 0.0

    def request(method: str, path: str, body: dict | None = None) -> dict:
        nonlocal current, since
        if current is None or clock() - since > TOKEN_SECONDS:
            current, since = connect(), clock()
        return current(method, path, body)
    return request


def what_to_test(notes: dict, whats_new: dict, version: str, language: str) -> str:
    source = notes if (notes.get(version) or {}).get(language) else whats_new
    # App Store Connect refuses "<" in this text.
    return whats_new_text(source, version, language).replace("<", "‹")


def find_group(request, app: str, name: str) -> str:
    groups = request("GET", f"/v1/apps/{app}/betaGroups?limit=200")["data"]
    external = [g for g in groups if not g["attributes"].get("isInternalGroup")]
    ids = [g["id"] for g in external if g["attributes"].get("name") == name]
    if len(ids) != 1:
        names = ", ".join(sorted(g["attributes"].get("name") or "?" for g in external)) or "none"
        raise AppStoreError(f"{len(ids)} external tester groups are named {name!r} (there are: {names})")
    return ids[0]


def locales_of(request, app: str) -> list[tuple[str, str]]:
    """(locale, language) of the app's TestFlight page that we have texts for."""
    found = request("GET", f"/v1/apps/{app}/betaAppLocalizations")["data"]
    locales = [loc["attributes"].get("locale", "") for loc in found]
    result = [(loc, loc.split("-")[0]) for loc in locales if loc.split("-")[0] in FALLBACK]
    if not result:
        raise AppStoreError("the TestFlight page of the app has neither German nor English")
    return result


def uploaded_build(request, app: str, version: str, number: str) -> dict | None:
    builds = request("GET", query("/v1/builds", **{
        "filter[app]": app, "filter[version]": number,
        "filter[preReleaseVersion.version]": version.split("-")[0],
        "filter[preReleaseVersion.platform]": "IOS"}))["data"]
    builds = [b for b in builds if b["attributes"].get("version") == number]
    return builds[0] if builds else None


def beta_detail(request, build: dict) -> dict:
    return request("GET", f"/v1/builds/{build['id']}/buildBetaDetail")["data"]


def wait_for_build(request, app: str, version: str, number: str,
                   sleep=time.sleep, clock=time.monotonic) -> tuple[dict, dict]:
    """The processed build and its beta detail."""
    end = clock() + WAIT_SECONDS
    while True:
        try:
            build = uploaded_build(request, app, version, number)
            state = build["attributes"].get("processingState") if build else "not there yet"
            if build and state == "VALID":
                if build["attributes"].get("expired"):
                    raise AppStoreError(f"build {version} ({number}) is expired")
                detail = beta_detail(request, build)
                state = detail["attributes"].get("externalBuildState")
                if state != "PROCESSING":
                    return build, detail
            elif build and state != "PROCESSING":
                raise AppStoreError(f"Apple refused build {version} ({number}): {state}")
        except (OSError, AppStoreError) as error:
            # One failing request does not end a wait of an hour.
            if isinstance(error, AppStoreError) and not re.search(r"HTTP (429|5\d\d)", str(error)):
                raise
            state = str(error)
        if clock() >= end:
            raise AppStoreError(
                f"build {version} ({number}) is not processed after {WAIT_SECONDS // 60} minutes: {state}")
        sleep(POLL_SECONDS)


def set_texts(request, build: dict, locales: list[tuple[str, str]], text) -> list[str]:
    log = []
    existing = {loc["attributes"].get("locale"): loc for loc in request(
        "GET", f"/v1/builds/{build['id']}/betaBuildLocalizations")["data"]}
    for locale, language in locales:
        found = existing.get(locale)
        if found and (found["attributes"].get("whatsNew") or "").strip():
            log.append(f"What to Test kept for {locale}")
            continue
        data = {"type": "betaBuildLocalizations", "attributes": {"whatsNew": text(language)}}
        if found:
            request("PATCH", f"/v1/betaBuildLocalizations/{found['id']}",
                    {"data": {**data, "id": found["id"]}})
        else:
            data["attributes"]["locale"] = locale
            data["relationships"] = {"build": {"data": {"type": "builds", "id": build["id"]}}}
            request("POST", "/v1/betaBuildLocalizations", {"data": data})
        log.append(f"What to Test set for {locale}")
    return log


def release(request, version: str, number: str, group: str, text, wait=wait_for_build) -> list[str]:
    app = find_app(request)
    # First, so a wrong name fails at once and before anything is changed.
    group_id = find_group(request, app, group)
    locales = locales_of(request, app)
    build, detail = wait(request, app, version, number)
    state = detail["attributes"].get("externalBuildState")
    if state != SUBMIT and state not in SUBMITTED:
        raise AppStoreError(f"build {version} ({number}) cannot go to the testers: {state}")
    log = set_texts(request, build, locales, text)
    if not detail["attributes"].get("autoNotifyEnabled"):
        request("PATCH", f"/v1/buildBetaDetails/{detail['id']}", {"data": {
            "type": "buildBetaDetails", "id": detail["id"],
            "attributes": {"autoNotifyEnabled": True}}})
        log.append("the testers are notified")
    if state == SUBMIT:
        request("POST", "/v1/betaAppReviewSubmissions", {"data": {
            "type": "betaAppReviewSubmissions",
            "relationships": {"build": {"data": {"type": "builds", "id": build["id"]}}}}})
        log.append("submitted for Beta App Review")
    else:
        log.append(f"not submitted again: {state}")
    request("POST", f"/v1/builds/{build['id']}/relationships/betaGroups",
            {"data": [{"type": "betaGroups", "id": group_id}]})
    log.append(f"build {version} ({number}) is in the group {group}")
    return log


def check(request, version: str, number: str, group: str, text) -> list[str]:
    app = find_app(request)
    find_group(request, app, group)
    build = uploaded_build(request, app, version, number)
    if build is None:
        raise AppStoreError(f"build {version} ({number}) is not in App Store Connect")
    detail = beta_detail(request, build)["attributes"]
    log = [f"build {version} ({number}): {build['attributes'].get('processingState')}, "
           f"external testers: {detail.get('externalBuildState')}",
           f"the group {group} exists"]
    for locale, language in locales_of(request, app):
        log.append(f"--- What to Test, {locale}\n{text(language)}")
    return log


def main(argv: list[str]) -> int:
    if len(argv) != 5 or argv[1] not in ("release", "check"):
        print(__doc__.strip(), file=sys.stderr)
        return 2
    _, command, version, number, group = argv
    try:
        if not re.fullmatch(r"\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?", version):
            raise AppStoreError(f"{version} is not a version X.Y.Z or X.Y.Z-beta.N")
        if not re.fullmatch(r"[1-9]\d*", number):
            raise AppStoreError(f"{number} is not a build number")
        names = ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_PATH")
        missing = [n for n in names if not os.environ.get(n)]
        if missing:
            raise AppStoreError(f"not set: {', '.join(missing)}")
        notes = json.loads(NOTES.read_text(encoding="utf-8"))
        whats_new = json.loads(WHATS_NEW.read_text(encoding="utf-8"))
        request = renewing(lambda: http(token(*(os.environ[n] for n in names))))
        run = release if command == "release" else check
        for line in run(request, version, number, group,
                        lambda language: what_to_test(notes, whats_new, version, language)):
            print(line)
    except (AppStoreError, OSError) as error:
        print(f"testflight_release: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
