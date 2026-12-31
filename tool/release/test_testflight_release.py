"""Tests of testflight_release.py (run by make check: python3 -m unittest in tool/release).

App Store Connect is replaced by a fake that holds one build and answers the
calls the script makes.
"""

import json
import pathlib
import subprocess
import unittest

import testflight_release
from appstore_version import AppStoreError
from testflight_release import (
    check, release, renewing, wait_for_build, what_to_test)

HERE = pathlib.Path(__file__).resolve().parent


def text(language):
    return f"text {language}"


class FakeTestFlight:
    """Build 98 of 0.33.0-beta.2, uploaded and processed."""

    def __init__(self, external="READY_FOR_BETA_SUBMISSION", processing="VALID"):
        self.processing = processing
        self.external = external
        self.notify = False
        self.expired = False
        self.locales = ["de-DE", "en-US", "fr-FR"]
        self.texts = {"de-DE": ""}
        self.groups = [("g1", "Band", False), ("g2", "Band", True), ("g3", "Public", False)]
        self.in_groups = []
        self.submitted = 0
        self.changes = []

    def __call__(self, method, path, body=None):
        route, _, params = path.partition("?")
        if method != "GET":
            self.changes.append((method, route))
        match (method, route):
            case ("GET", "/v1/apps"):
                return {"data": [{"id": "app1", "attributes": {"bundleId": "app.setding"}}]}
            case ("GET", "/v1/apps/app1/betaGroups"):
                return {"data": [{"id": i, "attributes": {"name": n, "isInternalGroup": internal}}
                                 for i, n, internal in self.groups]}
            case ("GET", "/v1/apps/app1/betaAppLocalizations"):
                return {"data": [{"id": loc, "attributes": {"locale": loc}} for loc in self.locales]}
            case ("GET", "/v1/builds"):
                found = ("filter%5Bversion%5D=98&" in params
                         and "filter%5BpreReleaseVersion.version%5D=0.33.0&" in params)
                return {"data": [{"id": "b98", "attributes": {
                    "version": "98", "processingState": self.processing,
                    "expired": self.expired}}] if found else []}
            case ("GET", "/v1/builds/b98/buildBetaDetail"):
                return {"data": {"id": "d98", "attributes": {
                    "externalBuildState": self.external, "autoNotifyEnabled": self.notify}}}
            case ("GET", "/v1/builds/b98/betaBuildLocalizations"):
                return {"data": [{"id": f"t-{loc}", "attributes": {"locale": loc, "whatsNew": value}}
                                 for loc, value in self.texts.items()]}
            case ("PATCH", "/v1/betaBuildLocalizations/t-de-DE"):
                assert body["data"]["id"] == "t-de-DE"
                self.texts["de-DE"] = body["data"]["attributes"]["whatsNew"]
                return {}
            case ("POST", "/v1/betaBuildLocalizations"):
                assert body["data"]["relationships"]["build"]["data"]["id"] == "b98"
                attributes = body["data"]["attributes"]
                self.texts[attributes["locale"]] = attributes["whatsNew"]
                return {}
            case ("PATCH", "/v1/buildBetaDetails/d98"):
                self.notify = body["data"]["attributes"]["autoNotifyEnabled"]
                return {}
            case ("POST", "/v1/betaAppReviewSubmissions"):
                assert body["data"]["relationships"]["build"]["data"]["id"] == "b98"
                self.submitted += 1
                self.external = "WAITING_FOR_BETA_REVIEW"
                return {}
            case ("POST", "/v1/builds/b98/relationships/betaGroups"):
                self.in_groups = [g["id"] for g in body["data"]]
                return {}
        raise AssertionError(f"unexpected call: {method} {path}")


class ReleaseTest(unittest.TestCase):
    def run_release(self, store, version="0.33.0-beta.2", number="98", group="Band"):
        return release(store, version, number, group, text)

    def test_the_build_gets_its_texts_the_review_and_the_group(self):
        store = FakeTestFlight()
        self.run_release(store)
        # French has no notes; the internal group of the same name is not used.
        self.assertEqual(store.texts, {"de-DE": "text de", "en-US": "text en"})
        self.assertTrue(store.notify)
        self.assertEqual(store.submitted, 1)
        self.assertEqual(store.in_groups, ["g1"])

    def test_a_second_run_changes_nothing_else(self):
        store = FakeTestFlight()
        self.run_release(store)
        store.changes.clear()
        self.run_release(store)
        self.assertEqual(store.changes, [("POST", "/v1/builds/b98/relationships/betaGroups")])

    def test_a_text_written_by_hand_stays(self):
        store = FakeTestFlight()
        store.texts["de-DE"] = "Von Hand."
        self.run_release(store)
        self.assertEqual(store.texts, {"de-DE": "Von Hand.", "en-US": "text en"})

    def test_a_build_that_needs_no_review_only_joins_the_group(self):
        store = FakeTestFlight(external="BETA_APPROVED")
        self.run_release(store)
        self.assertEqual(store.submitted, 0)
        self.assertEqual(store.in_groups, ["g1"])

    def test_nothing_changes_when_the_build_cannot_go_out(self):
        for state in ("BETA_REJECTED", "MISSING_EXPORT_COMPLIANCE", "EXPIRED"):
            with self.subTest(state=state):
                store = FakeTestFlight(external=state)
                with self.assertRaisesRegex(AppStoreError, state):
                    self.run_release(store)
                self.assertEqual(store.changes, [])

    def test_a_wrong_group_fails_first_and_names_the_groups(self):
        store = FakeTestFlight()
        with self.assertRaisesRegex(AppStoreError, r"'Bands' \(there are: Band, Public\)"):
            self.run_release(store, group="Bands")
        self.assertEqual(store.changes, [])

    def test_a_page_without_our_languages_fails(self):
        store = FakeTestFlight()
        store.locales = ["fr-FR"]
        with self.assertRaisesRegex(AppStoreError, "neither German nor English"):
            self.run_release(store)
        self.assertEqual(store.changes, [])

    def test_check_changes_nothing(self):
        store = FakeTestFlight()
        log = "\n".join(check(store, "0.33.0-beta.2", "98", "Band", text))
        self.assertIn("VALID, external testers: READY_FOR_BETA_SUBMISSION", log)
        self.assertIn("text de", log)
        self.assertEqual(store.changes, [])
        with self.assertRaisesRegex(AppStoreError, "not in App Store Connect"):
            check(store, "0.33.0-beta.2", "99", "Band", text)


class WaitTest(unittest.TestCase):
    def wait(self, store, on_sleep=lambda n: None):
        self.now = 0

        def sleep(seconds):
            self.now += seconds
            on_sleep(self.now // testflight_release.POLL_SECONDS)

        return wait_for_build(store, "app1", "0.33.0-beta.2", "98",
                              sleep=sleep, clock=lambda: self.now)

    def test_it_waits_for_apple(self):
        store = FakeTestFlight(external="PROCESSING", processing="PROCESSING")

        def progress(polls):
            if polls == 2:
                store.processing = "VALID"
            if polls == 3:
                store.external = "READY_FOR_BETA_SUBMISSION"

        build, detail = self.wait(store, progress)
        self.assertEqual((build["id"], detail["id"]), ("b98", "d98"))
        self.assertEqual(self.now, 3 * testflight_release.POLL_SECONDS)

    def test_it_gives_up(self):
        with self.assertRaisesRegex(AppStoreError, "not processed after 90 minutes: PROCESSING"):
            self.wait(FakeTestFlight(processing="PROCESSING"))

    def test_a_refused_or_expired_build_ends_the_wait(self):
        with self.assertRaisesRegex(AppStoreError, "refused build .*INVALID"):
            self.wait(FakeTestFlight(processing="INVALID"))
        store = FakeTestFlight()
        store.expired = True
        with self.assertRaisesRegex(AppStoreError, "expired"):
            self.wait(store)
        self.assertEqual(self.now, 0)

    def test_a_passing_failure_does_not_end_the_wait(self):
        store = FakeTestFlight()
        errors = [OSError("timed out"), AppStoreError("GET /v1/builds: HTTP 503 busy")]

        def flaky(*args):
            if errors:
                raise errors.pop()
            return store(*args)

        self.assertEqual(self.wait(flaky)[0]["id"], "b98")

    def test_a_refused_request_ends_the_wait(self):
        def refused(*args):
            raise AppStoreError("GET /v1/builds: HTTP 401 no")

        with self.assertRaisesRegex(AppStoreError, "401"):
            self.wait(refused)
        self.assertEqual(self.now, 0)

    def test_the_token_is_renewed(self):
        connections = []
        now = [0]

        def connect():
            connections.append(now[0])
            return lambda *args: {}

        request = renewing(connect, clock=lambda: now[0])
        for now[0] in (0, 60, 299, 301, 400, 700):
            request("GET", "/v1/apps")
        self.assertEqual(connections, [0, 301, 700])


class TextTest(unittest.TestCase):
    WHATS_NEW = {"1.0.0": {"de": ["Für alle."], "en": ["For all."]}, "1.0.1": {"de": [], "en": []}}

    def test_the_own_text_comes_first(self):
        notes = {"1.0.0": {"de": ["Für <iPads."]}}
        self.assertEqual(what_to_test(notes, self.WHATS_NEW, "1.0.0", "de"), "• Für ‹iPads.")
        self.assertEqual(what_to_test(notes, self.WHATS_NEW, "1.0.0", "en"), "• For all.")
        self.assertEqual(what_to_test({}, self.WHATS_NEW, "1.0.1", "de"),
                         "Fehlerbehebungen und kleine Verbesserungen.")

    def test_the_notes_file(self):
        whats_new = json.loads(testflight_release.WHATS_NEW.read_text(encoding="utf-8"))
        for version, entry in json.loads(testflight_release.NOTES.read_text(encoding="utf-8")).items():
            with self.subTest(version=version):
                self.assertIn(version, whats_new)
                self.assertEqual(set(entry), {"de", "en"})
                self.assertTrue(entry["de"])
                self.assertEqual(len(entry["de"]), len(entry["en"]))
                self.assertNotIn("ß", "".join(entry["de"]))


class WorkflowTest(unittest.TestCase):
    def test_both_workflows_name_the_group_in_app_store_connect(self):
        # Regression test for #2170: they named a group that does not exist.
        for name in ("release.yml", "testflight.yml"):
            with self.subTest(workflow=name):
                self.assertIn("TESTFLIGHT_GROUP: ${{ vars.TESTFLIGHT_GROUP || 'setDING testers' }}\n",
                              (HERE.parents[1] / ".github/workflows" / name).read_text())


class CommandLineTest(unittest.TestCase):
    def run_script(self, *args):
        return subprocess.run([str(HERE / "testflight_release.py"), *args],
                              capture_output=True, text=True, env={"PATH": "/usr/bin:/bin"})

    def test_bad_arguments_and_missing_credentials(self):
        self.assertEqual(self.run_script("release", "0.33.0", "98").returncode, 2)
        self.assertIn("not a version", self.run_script("release", "v0.33", "98", "Band").stderr)
        self.assertIn("not a build number", self.run_script("release", "0.33.0", "x", "Band").stderr)
        result = self.run_script("release", "0.33.0-beta.2", "98", "Band")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not set: ASC_KEY_ID", result.stderr)


if __name__ == "__main__":
    unittest.main()
