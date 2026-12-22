"""Google Play tracks of the release workflow (ADR-0067, ADR-0069).

A final release goes to the internal track, a pre-release to the open testing
track (`beta` in the Play API). The Google Play bundle never takes the version
job's defines, so a pre-release on Play defaults to the production server and
not to staging like its GitHub builds.
"""

import pathlib
import re
import unittest

WORKFLOW = pathlib.Path(__file__).resolve().parent.parent / '.github/workflows/release.yml'


def job(text, name):
    """The lines of a top-level job of the workflow."""
    m = re.search(rf'^  {name}:\n(.*?)(?=^  \S|\Z)', text, re.M | re.S)
    assert m, f'job {name} not found'
    return m.group(1)


class ReleasePlayTracksTest(unittest.TestCase):
    def setUp(self):
        self.text = WORKFLOW.read_text()

    def test_play_job_runs_for_every_tag(self):
        play = job(self.text, 'play')
        condition = re.search(r'^    if: (.*)$', play, re.M).group(1)
        self.assertIn("github.ref_type == 'tag'", condition)
        self.assertNotIn('prerelease', condition)

    def test_track_by_kind_of_release(self):
        play = job(self.text, 'play')
        tracks = re.findall(r'^\s+tracks: (.*)$', play, re.M)
        self.assertEqual(
            tracks,
            ["${{ needs.version.outputs.prerelease == 'true' && 'beta' || 'internal' }}"],
        )

    def test_bundle_takes_no_staging_server(self):
        android = job(self.text, 'android').replace('\\\n', ' ')
        builds = [l for l in android.splitlines()
                  if 'flutter build appbundle' in l and not l.lstrip().startswith('#')]
        self.assertEqual(len(builds), 1)
        self.assertNotIn('outputs.defines', builds[0])
        self.assertNotIn('SETDING_SERVER_URL', builds[0])

    def test_staging_server_stays_in_the_github_apk(self):
        android = job(self.text, 'android').replace('\\\n', ' ')
        apk = [l for l in android.splitlines() if 'flutter build apk' in l]
        self.assertEqual(len(apk), 1)
        self.assertIn('needs.version.outputs.defines', apk[0])


if __name__ == '__main__':
    unittest.main()
