#!/usr/bin/env python3
"""Prepares or checks the App Store version of a final release (#1641, ADR-0073).

A pre-release and its final release share the iOS version (Apple takes only
X.Y.Z), so App Store Connect offers the builds of both for the App Store
version, told apart only by the build number. Version 0.27.0 went out with the
build of 0.27.0-beta.1 that way. This script attaches the build by its number,
the run number of the final tag's Release workflow run, so nobody picks one.

    appstore_version.py prepare <X.Y.Z> <build number>
    appstore_version.py check   <X.Y.Z> <build number>

prepare  creates the App Store version if it does not exist, attaches the
         build and fills the "What's New" texts (de, en) from
         app/assets/whats_new.json that are empty or still the text App Store
         Connect copied from the previous version (#1700); a text written by
         hand stays. It never submits for review: that stays the owner's click.
check    prints the build the App Store version has and fails unless it is
         the given one.

Environment: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (the .p8 file of the App
Store Connect API key). Needs openssl.
"""

from __future__ import annotations

import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from play_notes import FALLBACK  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
WHATS_NEW = ROOT / "app" / "assets" / "whats_new.json"
API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "app.setding"
# Apple's limit of the "What's New" text.
LIMIT = 4000
# States in which the build of an App Store version can still be changed.
EDITABLE = {
    "PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED",
    "METADATA_REJECTED", "INVALID_BINARY",
}


class AppStoreError(Exception):
    pass


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_to_raw(der: bytes) -> bytes:
    """An ECDSA signature as openssl writes it (DER: SEQUENCE of two
    INTEGERs) as the 64 bytes r || s that a JWT carries."""
    def integer(at: int) -> tuple[int, int]:
        if der[at] != 0x02:
            raise AppStoreError("unexpected signature format")
        length = der[at + 1]
        value = int.from_bytes(der[at + 2:at + 2 + length], "big")
        return value, at + 2 + length

    if len(der) < 8 or der[0] != 0x30:
        raise AppStoreError("unexpected signature format")
    start = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    r, at = integer(start)
    s, _ = integer(at)
    return r.to_bytes(32, "big") + s.to_bytes(32, "big")


def token(key_id: str, issuer: str, key_path: str, now: int | None = None) -> str:
    """A JWT for the App Store Connect API (ES256, valid for 10 minutes)."""
    now = int(time.time()) if now is None else now
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    payload = {"iss": issuer, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    signed = ".".join(b64url(json.dumps(part, separators=(",", ":")).encode())
                      for part in (header, payload))
    result = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path],
                            input=signed.encode(), capture_output=True)
    if result.returncode != 0:
        raise AppStoreError("openssl could not sign with the API key")
    return f"{signed}.{b64url(der_to_raw(result.stdout))}"


def http(jwt: str):
    """The transport of prepare() and check(): (method, path, body) → JSON."""
    def request(method: str, path: str, body: dict | None = None) -> dict:
        req = urllib.request.Request(
            API + path, method=method,
            data=None if body is None else json.dumps(body).encode(),
            headers={"Authorization": f"Bearer {jwt}", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as response:
                text = response.read().decode()
        except urllib.error.HTTPError as error:
            detail = error.read().decode(errors="replace")[:500]
            raise AppStoreError(f"{method} {path.split('?')[0]}: HTTP {error.code} {detail}") from None
        return json.loads(text) if text else {}
    return request


def query(path: str, **filters: str) -> str:
    return path + "?" + urllib.parse.urlencode(filters)


def find_app(request) -> str:
    apps = request("GET", query("/v1/apps", **{"filter[bundleId]": BUNDLE_ID}))["data"]
    ids = [a["id"] for a in apps if a["attributes"].get("bundleId") == BUNDLE_ID]
    if len(ids) != 1:
        raise AppStoreError(f"the app {BUNDLE_ID} was not found in App Store Connect")
    return ids[0]


def find_build(request, app: str, version: str, number: str) -> dict:
    builds = request("GET", query(
        "/v1/builds", **{
            "filter[app]": app, "filter[version]": number,
            "filter[preReleaseVersion.version]": version,
            "filter[preReleaseVersion.platform]": "IOS"}))["data"]
    builds = [b for b in builds if b["attributes"].get("version") == number]
    if len(builds) != 1:
        raise AppStoreError(
            f"build {version} ({number}) is not in App Store Connect "
            f"(found {len(builds)}); was the release build uploaded to TestFlight?")
    state = builds[0]["attributes"].get("processingState")
    if state != "VALID":
        raise AppStoreError(f"build {version} ({number}) is not ready: processing state {state}")
    if builds[0]["attributes"].get("expired"):
        raise AppStoreError(f"build {version} ({number}) is expired")
    return builds[0]


def find_version(request, app: str, version: str) -> dict | None:
    versions = request("GET", query(
        f"/v1/apps/{app}/appStoreVersions",
        **{"filter[versionString]": version, "filter[platform]": "IOS"}))["data"]
    versions = [v for v in versions if v["attributes"].get("versionString") == version]
    if len(versions) > 1:
        raise AppStoreError(f"App Store Connect has {len(versions)} iOS versions {version}")
    return versions[0] if versions else None


def state_of(version: dict) -> str:
    attributes = version["attributes"]
    return attributes.get("appVersionState") or attributes.get("appStoreState") or "unknown"


def version_key(version: str) -> tuple[int, ...]:
    return tuple(int(part) for part in re.findall(r"\d+", version))


def localizations_of(request, version_id: str) -> list[dict]:
    return request("GET", f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations")["data"]


def previous_texts(request, app: str, version: str) -> dict[str, str]:
    """The "What's New" texts of the iOS App Store version before `version`, by
    locale. App Store Connect copies them into a new version (#1700), so such a
    text is not one the owner wrote for this version."""
    versions = request("GET", query(
        f"/v1/apps/{app}/appStoreVersions", **{"filter[platform]": "IOS"}))["data"]
    older = [v for v in versions
             if version_key(v["attributes"].get("versionString", "")) < version_key(version)]
    if not older:
        return {}
    previous = max(older, key=lambda v: version_key(v["attributes"]["versionString"]))
    return {loc["attributes"].get("locale", ""): (loc["attributes"].get("whatsNew") or "").strip()
            for loc in localizations_of(request, previous["id"])}


def attached_build(request, version_id: str) -> dict | None:
    return request("GET", f"/v1/appStoreVersions/{version_id}/build").get("data")


def whats_new_text(whats_new: dict, version: str, language: str) -> str:
    lines = (whats_new.get(version) or {}).get(language) or []
    if not lines:
        return FALLBACK[language]
    text = "\n".join(f"• {line.strip()}" for line in lines)
    return text if len(text) <= LIMIT else text[:LIMIT - 1] + "…"


def check(request, version: str, number: str) -> str:
    app = find_app(request)
    store = find_version(request, app, version)
    if store is None:
        raise AppStoreError(f"App Store Connect has no iOS version {version}")
    build = attached_build(request, store["id"])
    if build is None:
        raise AppStoreError(f"version {version} ({state_of(store)}) has no build attached")
    found = build["attributes"].get("version")
    if found != number:
        raise AppStoreError(
            f"version {version} ({state_of(store)}) has build {found}, "
            f"not build {number} of the final release")
    return f"version {version} ({state_of(store)}) has build {number} of the final release"


def prepare(request, version: str, number: str, whats_new: dict) -> list[str]:
    log: list[str] = []
    app = find_app(request)
    build = find_build(request, app, version, number)
    link = {"data": {"type": "builds", "id": build["id"]}}
    store = find_version(request, app, version)
    if store is None:
        store = request("POST", "/v1/appStoreVersions", {"data": {
            "type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": version},
            "relationships": {"app": {"data": {"type": "apps", "id": app}}, "build": link},
        }})["data"]
        log.append(f"created version {version} with build {number}")
    else:
        current = attached_build(request, store["id"])
        found = current["attributes"].get("version") if current else None
        if found == number:
            log.append(f"version {version} already has build {number}")
        elif state_of(store) not in EDITABLE:
            raise AppStoreError(
                f"version {version} is {state_of(store)} with build {found}; "
                f"its build can no longer be changed (release the next patch version)")
        else:
            request("PATCH", f"/v1/appStoreVersions/{store['id']}/relationships/build", link)
            log.append(f"attached build {number} to version {version} (was: {found or 'none'})")
    if state_of(store) in EDITABLE:
        copied = previous_texts(request, app, version)
        for localization in localizations_of(request, store["id"]):
            locale = localization["attributes"].get("locale", "")
            language = locale.split("-")[0]
            text = (localization["attributes"].get("whatsNew") or "").strip()
            if language not in FALLBACK:
                continue
            if text and text != copied.get(locale):
                log.append(f"What's New kept for {locale}: written by hand")
                continue
            request("PATCH", f"/v1/appStoreVersionLocalizations/{localization['id']}", {"data": {
                "type": "appStoreVersionLocalizations", "id": localization["id"],
                "attributes": {"whatsNew": whats_new_text(whats_new, version, language)},
            }})
            log.append(f"What's New set for {locale}")
    log.append("not submitted: submit the version for review in App Store Connect")
    return log


def main(argv: list[str]) -> int:
    if len(argv) != 4 or argv[1] not in ("prepare", "check"):
        print(__doc__.strip(), file=sys.stderr)
        return 2
    _, command, version, number = argv
    try:
        if not re.fullmatch(r"\d+\.\d+\.\d+", version):
            raise AppStoreError(
                f"{version} is not a final version X.Y.Z: a pre-release never goes to the App Store")
        if not re.fullmatch(r"[1-9]\d*", number):
            raise AppStoreError(f"{number} is not a build number")
        missing = [n for n in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_PATH") if not os.environ.get(n)]
        if missing:
            raise AppStoreError(f"not set: {', '.join(missing)}")
        request = http(token(os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"],
                             os.environ["ASC_KEY_PATH"]))
        if command == "check":
            print(check(request, version, number))
        else:
            for line in prepare(request, version, number, json.loads(WHATS_NEW.read_text())):
                print(line)
    except AppStoreError as error:
        print(f"appstore_version: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
