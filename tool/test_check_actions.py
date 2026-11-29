"""Tests of tool/check_actions.py (#1311)."""

import pathlib
import tempfile
import unittest

import check_actions

WORKFLOW = '''
jobs:
  a:
    steps:
      - uses: actions/checkout@v7
      - name: Install cosign
        uses: sigstore/cosign-installer@v4
      - uses: gradle/actions/setup-gradle@v6
      - uses: r0adkll/upload-google-play@e738b9dd8f2476ea806d921b64aacd24f34515a5 # v1.1.5
      - uses: ./.github/actions/local
      - uses: docker://alpine:3
'''

REMOTE = {
    'actions/checkout': {'v7', 'v7.0.1', 'main'},
    'sigstore/cosign-installer': {'v4.1.3', 'v4.1.4', 'main'},
    'gradle/actions': {'v6', 'v6.1.0'},
}


class CheckActionsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.workflow = pathlib.Path(self.tmp.name) / 'release.yml'
        self.workflow.write_text(WORKFLOW)
        self.asked = []

    def tearDown(self):
        self.tmp.cleanup()

    def lookup(self, repo):
        self.asked.append(repo)
        return REMOTE.get(repo)

    def test_references_of_remote_actions(self):
        self.assertEqual(check_actions.references(WORKFLOW), [
            ('actions/checkout', 'v7'),
            ('sigstore/cosign-installer', 'v4'),
            ('gradle/actions', 'v6'),
            ('r0adkll/upload-google-play', 'e738b9dd8f2476ea806d921b64aacd24f34515a5'),
        ])

    def test_a_missing_major_tag_fails(self):
        # The release of 0.24.0-beta.2 failed on exactly this kind of reference.
        problems, skipped = check_actions.check([self.workflow], self.lookup)
        self.assertEqual(problems, ['sigstore/cosign-installer@v4'])
        self.assertEqual(skipped, [])

    def test_existing_tags_pass(self):
        self.workflow.write_text(WORKFLOW.replace('cosign-installer@v4', 'cosign-installer@v4.1.4'))
        self.assertEqual(check_actions.check([self.workflow], self.lookup), ([], []))

    def test_commit_pins_are_not_looked_up(self):
        check_actions.check([self.workflow], self.lookup)
        self.assertNotIn('r0adkll/upload-google-play', self.asked)

    def test_unreachable_repository_is_skipped(self):
        self.workflow.write_text('steps:\n  - uses: someone/unknown@v1\n')
        self.assertEqual(check_actions.check([self.workflow], self.lookup),
                         ([], ['someone/unknown']))

    def test_the_real_workflows_parse(self):
        workflows = sorted((check_actions.ROOT / '.github' / 'workflows').glob('*.yml'))
        self.assertTrue(workflows)
        refs = [r for w in workflows for r in check_actions.references(w.read_text())]
        self.assertIn('actions/checkout', {repo for repo, _ in refs})


if __name__ == '__main__':
    unittest.main()
