"""Tests of tool/check_actions.py (#1623, #1311)."""

import pathlib
import tempfile
import unittest

import check_actions

SHA = 'e738b9dd8f2476ea806d921b64aacd24f34515a5'

WORKFLOW = f'''
jobs:
  a:
    steps:
      - uses: actions/checkout@{SHA} # v7.0.1
      - name: Install cosign
        uses: sigstore/cosign-installer@{SHA} # v4.1.4
      - uses: gradle/actions/setup-gradle@{SHA} # v6.4.1
      - uses: ./.github/actions/local
      - uses: docker://alpine:3
'''


class CheckActionsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.workflow = pathlib.Path(self.tmp.name) / 'release.yml'
        self.workflow.write_text(WORKFLOW)

    def tearDown(self):
        self.tmp.cleanup()

    def problems(self, text=None):
        if text is not None:
            self.workflow.write_text(text)
        return check_actions.check([self.workflow])

    def test_references_of_remote_actions(self):
        self.assertEqual(check_actions.references(WORKFLOW), [
            ('actions/checkout', SHA),
            ('sigstore/cosign-installer', SHA),
            ('gradle/actions', SHA),
        ])

    def test_commit_pins_with_their_version_pass(self):
        self.assertEqual(self.problems(), [])

    def test_a_moving_tag_fails(self):
        # Regression test for #1623.
        self.assertEqual(
            self.problems(WORKFLOW.replace(f'checkout@{SHA} # v7.0.1', 'checkout@v7')),
            ['release.yml: actions/checkout@v7 is not pinned to a commit'])

    def test_a_full_version_tag_fails_too(self):
        self.assertEqual(
            self.problems('steps:\n  - uses: sigstore/cosign-installer@v4.1.4\n'),
            ['release.yml: sigstore/cosign-installer@v4.1.4 is not pinned to a commit'])

    def test_a_short_commit_and_a_branch_fail(self):
        problems = self.problems(
            'steps:\n  - uses: a/b@e738b9d # v1.0.0\n  - uses: a/c@main\n  - uses: a/d\n')
        self.assertEqual(len(problems), 3)

    def test_a_pin_without_its_version_fails(self):
        self.assertEqual(
            self.problems(f'steps:\n  - uses: a/b@{SHA}\n  - uses: a/c@{SHA} # latest\n'),
            [f'release.yml: a/b@{SHA} lacks its version as a comment',
             f'release.yml: a/c@{SHA} lacks its version as a comment'])

    def test_the_real_workflows_are_pinned(self):
        workflows = sorted((check_actions.ROOT / '.github' / 'workflows').glob('*.yml'))
        self.assertTrue(workflows)
        refs = [r for w in workflows for r in check_actions.references(w.read_text())]
        self.assertIn('actions/checkout', {repo for repo, _ in refs})
        self.assertEqual(check_actions.check(workflows), [])


if __name__ == '__main__':
    unittest.main()
