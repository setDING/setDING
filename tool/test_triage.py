"""Tests of the list of issues without triage (tool/triage.py)."""

import contextlib
import io
import subprocess
import unittest

import triage


def item(number, association='NONE', labels=(), user_type='User', **more):
    return {
        'number': number, 'title': f'Title {number}',
        'author_association': association,
        'labels': [{'name': name} for name in labels],
        'user': {'login': 'somebody', 'type': user_type},
        'created_at': '2026-12-25T11:51:24Z',
        'html_url': f'https://example.org/{number}', **more,
    }


def run(items, *args):
    def fetch():
        if isinstance(items, Exception):
            raise items
        return items
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        code = triage.main(list(args), fetch)
    return code, out.getvalue()


class TriageTest(unittest.TestCase):
    def test_an_issue_without_a_label_is_listed(self):
        code, out = run([item(1958)], '--warn')
        self.assertEqual(code, 0)
        self.assertIn('issue #1958 "Title 1958" (from outside, somebody, '
                      '2026-12-25) https://example.org/1958', out)

    def test_labelled_issues_and_bots_are_not_listed(self):
        items = [item(1, labels=['type:fix']), item(2, user_type='Bot')]
        self.assertEqual(triage.untriaged(items), [])

    def test_those_from_outside_come_first(self):
        items = [item(1, 'MEMBER'), item(3), item(2)]
        self.assertEqual([i['number'] for i in triage.untriaged(items)], [2, 3, 1])

    def test_pull_requests_and_deleted_accounts(self):
        text = triage.describe(item(5, pull_request={}) | {'user': None})
        self.assertIn('issue #5', text)
        self.assertIn('ghost', text)
        self.assertTrue(triage.describe(
            item(6, pull_request={'url': 'x'})).startswith('PR #6'))

    def test_a_title_cannot_control_the_terminal(self):
        text = triage.describe(item(7) | {'title': 'a\x1b[2J\nb'})
        self.assertNotIn('\x1b', text)
        self.assertNotIn('\n', text)

    def test_nothing_to_triage(self):
        self.assertEqual(run([], '--warn'), (0, ''))
        self.assertIn('every open issue', run([])[1])

    def test_unreachable_github_never_fails(self):
        for error in (FileNotFoundError(), ValueError(),
                      subprocess.CalledProcessError(1, 'gh'),
                      subprocess.TimeoutExpired('gh', 20)):
            code, out = run(error, '--warn')
            self.assertEqual(code, 0)
            self.assertIn('not checked', out)


if __name__ == '__main__':
    unittest.main()
