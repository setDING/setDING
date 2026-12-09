"""Tests of appstore_version.py (run by make check: python3 -m unittest in tool/release).

App Store Connect is replaced by a fake that holds the builds and the App
Store versions of the app and answers the calls the script makes.
"""

import base64
import json
import pathlib
import shutil
import subprocess
import tempfile
import unittest

import appstore_version
from appstore_version import AppStoreError, check, der_to_raw, prepare, token, whats_new_text

HERE = pathlib.Path(__file__).resolve().parent
WHATS_NEW = {"0.27.0": {"de": ["Neu eins.", "Neu zwei."], "en": ["New one.", "New two."]},
             "0.27.1": {"de": [], "en": []}}


class FakeAppStore:
    """The builds 65 (pre-release) and 67 (final) of 0.27.0, as on 2026-12-06."""

    def __init__(self):
        self.builds = {
            "b65": {"version": "65", "pre": "0.27.0", "processingState": "VALID", "expired": False},
            "b67": {"version": "67", "pre": "0.27.0", "processingState": "VALID", "expired": False},
        }
        self.versions = {}  # id → {versionString, state, build, localizations}
        self.calls = []

    def add_version(self, version, state="PREPARE_FOR_SUBMISSION", build=None, whats_new="",
                    version_id="v1"):
        prefix = "" if version_id == "v1" else f"{version_id}-"
        self.versions[version_id] = {
            "versionString": version, "state": state, "build": build,
            "localizations": {f"{prefix}l-de": {"locale": "de-DE", "whatsNew": whats_new},
                              f"{prefix}l-en": {"locale": "en-US", "whatsNew": whats_new},
                              f"{prefix}l-fr": {"locale": "fr-FR", "whatsNew": ""}}}

    def _build(self, build_id):
        b = self.builds[build_id]
        return {"type": "builds", "id": build_id, "attributes": {
            "version": b["version"], "processingState": b["processingState"],
            "expired": b["expired"]}}

    def _version(self, version_id):
        v = self.versions[version_id]
        return {"type": "appStoreVersions", "id": version_id, "attributes": {
            "versionString": v["versionString"], "appVersionState": v["state"]}}

    def __call__(self, method, path, body=None):
        self.calls.append((method, path.split("?")[0]))
        route, _, raw = path.partition("?")
        params = dict(p.split("=", 1) for p in raw.split("&")) if raw else {}
        if (method, route) == ("GET", "/v1/apps"):
            return {"data": [
                {"id": "app1", "attributes": {"bundleId": "app.setding"}},
                {"id": "app2", "attributes": {"bundleId": "app.setding.itest"}}]}
        if (method, route) == ("GET", "/v1/builds"):
            return {"data": [self._build(i) for i, b in self.builds.items()
                             if b["version"] == params["filter%5Bversion%5D"]
                             and b["pre"] == params["filter%5BpreReleaseVersion.version%5D"]]}
        if (method, route) == ("GET", "/v1/apps/app1/appStoreVersions"):
            wanted = params.get("filter%5BversionString%5D")
            return {"data": [self._version(i) for i, v in self.versions.items()
                             if wanted is None or v["versionString"] == wanted]}
        if (method, route) == ("POST", "/v1/appStoreVersions"):
            # Like App Store Connect, a new version starts with the What's New
            # texts of the version before it (#1700).
            copied = {}
            if self.versions:
                newest = max(self.versions.values(), key=lambda v: v["versionString"])
                copied = {loc["locale"]: loc["whatsNew"] for loc in newest["localizations"].values()}
            data = body["data"]
            self.add_version(data["attributes"]["versionString"],
                             build=data["relationships"]["build"]["data"]["id"])
            for loc in self.versions["v1"]["localizations"].values():
                loc["whatsNew"] = copied.get(loc["locale"], "")
            return {"data": self._version("v1")}
        parts = route.strip("/").split("/")
        if parts[:2] == ["v1", "appStoreVersions"] and parts[3:] == ["build"]:
            build = self.versions[parts[2]]["build"]
            return {"data": self._build(build) if build else None}
        if method == "PATCH" and parts[3:] == ["relationships", "build"]:
            self.versions[parts[2]]["build"] = body["data"]["id"]
            return {}
        if parts[3:] == ["appStoreVersionLocalizations"]:
            return {"data": [{"id": i, "attributes": dict(loc)}
                             for i, loc in self.versions[parts[2]]["localizations"].items()]}
        if method == "PATCH" and parts[1] == "appStoreVersionLocalizations":
            for version in self.versions.values():
                if parts[2] in version["localizations"]:
                    version["localizations"][parts[2]]["whatsNew"] = \
                        body["data"]["attributes"]["whatsNew"]
            return {}
        raise AssertionError(f"unexpected call: {method} {path}")


class PrepareTest(unittest.TestCase):
    def setUp(self):
        self.store = FakeAppStore()

    def test_creates_the_version_with_the_build_of_the_final_release(self):
        # #1641: version 0.27.0 went out with build 65, the pre-release.
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["build"], "b67")
        self.assertIn("created version 0.27.0 with build 67", log)
        self.assertEqual(log[-1], "not submitted: submit the version for review in App Store Connect")

    def test_replaces_a_pre_release_build_picked_by_hand(self):
        self.store.add_version("0.27.0", build="b65")
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["build"], "b67")
        self.assertIn("attached build 67 to version 0.27.0 (was: 65)", log)

    def test_attaches_the_build_to_a_version_without_one(self):
        self.store.add_version("0.27.0")
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["build"], "b67")
        self.assertIn("attached build 67 to version 0.27.0 (was: none)", log)

    def test_leaves_the_right_build_alone(self):
        self.store.add_version("0.27.0", build="b67")
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertIn("version 0.27.0 already has build 67", log)
        self.assertNotIn(("PATCH", "/v1/appStoreVersions/v1/relationships/build"), self.store.calls)

    def test_refuses_to_change_a_released_version(self):
        self.store.add_version("0.27.0", state="READY_FOR_SALE", build="b65")
        with self.assertRaisesRegex(AppStoreError, "READY_FOR_SALE with build 65"):
            prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["build"], "b65")

    def test_never_submits_for_review(self):
        prepare(self.store, "0.27.0", "67", WHATS_NEW)
        for _, route in self.store.calls:
            self.assertNotIn("Submission", route)

    def test_a_missing_build_fails(self):
        with self.assertRaisesRegex(AppStoreError, r"build 0\.27\.0 \(68\) is not in App Store Connect"):
            prepare(self.store, "0.27.0", "68", WHATS_NEW)
        self.assertEqual(self.store.versions, {})

    def test_a_build_of_another_version_fails(self):
        with self.assertRaisesRegex(AppStoreError, "not in App Store Connect"):
            prepare(self.store, "0.27.1", "67", WHATS_NEW)

    def test_a_build_still_processing_fails(self):
        self.store.builds["b67"]["processingState"] = "PROCESSING"
        with self.assertRaisesRegex(AppStoreError, "processing state PROCESSING"):
            prepare(self.store, "0.27.0", "67", WHATS_NEW)

    def test_an_expired_build_fails(self):
        self.store.builds["b67"]["expired"] = True
        with self.assertRaisesRegex(AppStoreError, "expired"):
            prepare(self.store, "0.27.0", "67", WHATS_NEW)

    def test_fills_empty_whats_new_texts_in_german_and_english(self):
        prepare(self.store, "0.27.0", "67", WHATS_NEW)
        texts = self.store.versions["v1"]["localizations"]
        self.assertEqual(texts["l-de"]["whatsNew"], "• Neu eins.\n• Neu zwei.")
        self.assertEqual(texts["l-en"]["whatsNew"], "• New one.\n• New two.")
        self.assertEqual(texts["l-fr"]["whatsNew"], "")

    def test_keeps_a_whats_new_text_the_owner_wrote(self):
        self.store.add_version("0.26.0", state="READY_FOR_SALE", whats_new="Old.", version_id="v0")
        self.store.add_version("0.27.0", whats_new="By hand.")
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["localizations"]["l-de"]["whatsNew"], "By hand.")
        self.assertIn("What's New kept for de-DE: written by hand", log)

    def test_replaces_the_whats_new_text_copied_from_the_previous_version(self):
        # #1700: App Store Connect copies the text of 0.27.1 into a new 0.28.0;
        # the script took it for one the owner wrote and kept it.
        self.store.add_version("0.26.0", state="READY_FOR_SALE", whats_new="Old.", version_id="v0")
        log = prepare(self.store, "0.27.0", "67", WHATS_NEW)
        texts = self.store.versions["v1"]["localizations"]
        self.assertEqual(texts["l-de"]["whatsNew"], "• Neu eins.\n• Neu zwei.")
        self.assertEqual(texts["l-en"]["whatsNew"], "• New one.\n• New two.")
        self.assertEqual(texts["l-fr"]["whatsNew"], "")
        self.assertIn("What's New set for de-DE", log)
        self.assertEqual(self.store.versions["v0"]["localizations"]["v0-l-de"]["whatsNew"], "Old.")

    def test_a_second_run_replaces_the_copied_text_too(self):
        self.store.add_version("0.26.0", state="READY_FOR_SALE", whats_new="Old.", version_id="v0")
        self.store.add_version("0.27.0", build="b67", whats_new="Old.")
        prepare(self.store, "0.27.0", "67", WHATS_NEW)
        self.assertEqual(self.store.versions["v1"]["localizations"]["l-en"]["whatsNew"],
                         "• New one.\n• New two.")


class CheckTest(unittest.TestCase):
    def setUp(self):
        self.store = FakeAppStore()

    def test_the_build_of_the_final_release_passes(self):
        self.store.add_version("0.27.0", state="WAITING_FOR_REVIEW", build="b67")
        self.assertEqual(check(self.store, "0.27.0", "67"),
                         "version 0.27.0 (WAITING_FOR_REVIEW) has build 67 of the final release")

    def test_the_pre_release_build_fails(self):
        # #1641: what happened with 0.27.0.
        self.store.add_version("0.27.0", state="READY_FOR_SALE", build="b65")
        with self.assertRaisesRegex(AppStoreError, "has build 65, not build 67"):
            check(self.store, "0.27.0", "67")

    def test_no_version_and_no_build_fail(self):
        with self.assertRaisesRegex(AppStoreError, "no iOS version 0.27.0"):
            check(self.store, "0.27.0", "67")
        self.store.add_version("0.27.0")
        with self.assertRaisesRegex(AppStoreError, "no build attached"):
            check(self.store, "0.27.0", "67")

    def test_check_changes_nothing(self):
        self.store.add_version("0.27.0", build="b67")
        check(self.store, "0.27.0", "67")
        self.assertEqual({method for method, _ in self.store.calls}, {"GET"})


class TextTest(unittest.TestCase):
    def test_a_version_without_notes_gets_the_generic_text(self):
        self.assertEqual(whats_new_text(WHATS_NEW, "0.27.1", "en"), "Bug fixes and small improvements.")
        self.assertEqual(whats_new_text(WHATS_NEW, "9.9.9", "de"),
                         "Fehlerbehebungen und kleine Verbesserungen.")

    def test_a_long_text_is_cut_to_the_limit(self):
        text = whats_new_text({"1.0.0": {"en": ["x" * 5000]}}, "1.0.0", "en")
        self.assertEqual(len(text), appstore_version.LIMIT)


class CommandLineTest(unittest.TestCase):
    def run_script(self, *args):
        return subprocess.run([str(HERE / "appstore_version.py"), *args],
                              capture_output=True, text=True, env={"PATH": "/usr/bin:/bin"})

    def test_a_pre_release_is_refused_before_any_request(self):
        result = self.run_script("prepare", "0.28.0-beta.1", "70")
        self.assertEqual(result.returncode, 1)
        self.assertIn("a pre-release never goes to the App Store", result.stderr)

    def test_missing_credentials_and_bad_arguments(self):
        result = self.run_script("prepare", "0.27.0", "67")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not set: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH", result.stderr)
        self.assertEqual(self.run_script("prepare", "0.27.0", "0").returncode, 1)
        self.assertEqual(self.run_script("submit", "0.27.0", "67").returncode, 2)


@unittest.skipUnless(shutil.which("openssl"), "needs openssl")
class TokenTest(unittest.TestCase):
    def test_the_token_is_a_jwt_signed_with_the_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            key, pub = f"{tmp}/key.p8", f"{tmp}/pub.pem"
            subprocess.run(["openssl", "genpkey", "-algorithm", "EC", "-pkeyopt",
                            "ec_paramgen_curve:P-256", "-out", key], check=True, capture_output=True)
            subprocess.run(["openssl", "pkey", "-in", key, "-pubout", "-out", pub],
                           check=True, capture_output=True)
            jwt = token("KEYID", "ISSUER", key, now=1_800_000_000)
            header, payload, signature = jwt.split(".")

            def decode(part):
                return base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))

            self.assertEqual(json.loads(decode(header)),
                             {"alg": "ES256", "kid": "KEYID", "typ": "JWT"})
            self.assertEqual(json.loads(decode(payload)), {
                "iss": "ISSUER", "iat": 1_800_000_000, "exp": 1_800_000_600,
                "aud": "appstoreconnect-v1"})
            raw = decode(signature)
            self.assertEqual(len(raw), 64)
            # Back to DER, so openssl can verify it against the public key.
            def der_int(value):
                data = value.lstrip(b"\0") or b"\0"
                if data[0] & 0x80:
                    data = b"\0" + data
                return b"\x02" + bytes([len(data)]) + data
            body = der_int(raw[:32]) + der_int(raw[32:])
            der = b"\x30" + bytes([len(body)]) + body
            self.assertEqual(der_to_raw(der), raw)
            sig = pathlib.Path(tmp) / "sig.der"
            sig.write_bytes(der)
            verified = subprocess.run(
                ["openssl", "dgst", "-sha256", "-verify", pub, "-signature", str(sig)],
                input=f"{header}.{payload}".encode(), capture_output=True)
            self.assertEqual(verified.returncode, 0, verified.stdout + verified.stderr)


if __name__ == "__main__":
    unittest.main()
