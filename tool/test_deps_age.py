"""Tests of the grace period of the dependency check (tool/deps_age.py, ADR-0071)."""

import datetime as dt
import io
import json
import os
import tempfile
import unittest
from unittest import mock

from deps_age import first_newer, flutter_dates, go_dates, read_problems, report

UTC = dt.timezone.utc
NOW = dt.datetime(2026, 11, 28, 12, tzinfo=UTC)


def day(d):
    return dt.datetime(2026, 11, d, tzinfo=UTC)


class FirstNewerTest(unittest.TestCase):
    DATES = {
        '1.0.0': day(1), '1.1.0': day(5), '1.2.0-dev.1': day(3), '1.2.0': day(20),
        '2.0.0': day(25), '1.1.1': day(26),  # a backport after 2.0.0
    }

    def test_the_first_release_after_current_counts(self):
        # 1.1.0 came out on the 5th: the library is behind since then.
        self.assertEqual(first_newer(self.DATES, '1.0.0', '2.0.0'), day(5))

    def test_only_releases_up_to_the_target_count(self):
        self.assertEqual(first_newer(self.DATES, '1.2.0', '2.0.0'), day(25))
        self.assertIsNone(first_newer(self.DATES, '2.0.0', '2.0.0'))

    def test_a_backport_counts_by_its_own_date(self):
        self.assertEqual(first_newer(self.DATES, '1.1.0', '1.1.1'), day(26))

    def test_pre_releases_count_only_for_a_pre_release_target(self):
        self.assertEqual(first_newer(self.DATES, '1.1.1', '1.2.0'), day(20))
        dates = {'1.0.0': day(1), '1.1.0-beta.1': day(2), '1.1.0-beta.2': day(9)}
        self.assertEqual(first_newer(dates, '1.0.0', '1.1.0-beta.2'), day(2))

    def test_build_metadata_and_a_v_prefix_free_version(self):
        dates = {'1.0.0+1': day(1), '1.0.1+4': day(10)}
        self.assertEqual(first_newer(dates, '1.0.0+1', '1.0.1+4'), day(10))

    # Regression test for #1954: a release that raises only the build number
    # had no date, so it counted as outdated from its first day.
    def test_a_release_that_raises_only_the_build_number_counts(self):
        dates = {'0.8.13': day(1), '0.8.13+9': day(2), '0.8.13+10': day(5), '0.8.13+11': day(8)}
        self.assertEqual(first_newer(dates, '0.8.13+9', '0.8.13+11'), day(5))
        self.assertEqual(first_newer(dates, '0.8.13+10', '0.8.13+11'), day(8))
        self.assertEqual(first_newer(dates, '0.8.13', '0.8.13+9'), day(2))
        self.assertIsNone(first_newer(dates, '0.8.13+11', '0.8.13+11'))


class GoDatesTest(unittest.TestCase):
    """PocketBase's releases on the Go module proxy (#2053)."""

    def test_dates_only_the_releases_after_current_up_to_the_target(self):
        base = 'https://proxy.golang.org/example.org/pb/@v'
        answers = {
            f'{base}/list': 'v0.44.0\nv0.43.0-rc.1\nv0.42.3\nv0.43.0\nv0.45.0\n',
            f'{base}/v0.43.0.info': '{"Version":"v0.43.0","Time":"2026-11-05T00:00:00Z"}',
            f'{base}/v0.44.0.info': '{"Version":"v0.44.0","Time":"2026-11-20T00:00:00Z"}',
        }
        with mock.patch('deps_age._get', lambda url: io.BytesIO(answers[url].encode())):
            dates = go_dates('example.org/pb', '0.42.3', '0.44.0')
        self.assertEqual(dates, {'0.43.0': day(5), '0.44.0': day(20)})
        self.assertEqual(first_newer(dates, '0.42.3', '0.44.0'), day(5))


class FlutterDatesTest(unittest.TestCase):
    """Flutter's own release list (#2142)."""

    def test_only_stable_releases_count(self):
        answer = json.dumps({'releases': [
            {'channel': 'beta', 'version': '3.51.0-0.1.pre', 'release_date': '2026-11-25T00:00:00.000Z'},
            {'channel': 'stable', 'version': '3.50.4', 'release_date': '2026-11-20T00:00:00.000Z'},
            {'channel': 'stable', 'version': 'v3.50.3', 'release_date': '2026-11-05T00:00:00.000Z'},
        ]})
        with mock.patch('deps_age._get', lambda url: io.BytesIO(answer.encode())):
            dates = flutter_dates()
        self.assertEqual(dates, {'3.50.4': day(20), '3.50.3': day(5)})
        self.assertEqual(first_newer(dates, '3.50.3', '3.50.4'), day(20))


class ReportTest(unittest.TestCase):
    def sort(self, entries, grace):
        outdated, pending = report(entries, grace, NOW)
        return [t.split(' ')[0] for _, t in outdated], [t.split(' ')[0] for _, t in pending]

    def test_no_grace_period_fails_on_every_update(self):
        # A branch that changes a dependency file (strict mode).
        entries = [('app', 'young', day(27), 'fail'), ('ops', 'digest', None, 'grace')]
        self.assertEqual(self.sort(entries, 0), (['young', 'digest'], []))

    def test_updates_younger_than_the_grace_period_are_pending(self):
        entries = [
            ('app', 'old', day(17), 'fail'),      # 11 days and 12 hours
            ('app', 'edge', NOW - dt.timedelta(days=10), 'fail'),
            ('app', 'young', day(27), 'fail'),
        ]
        self.assertEqual(self.sort(entries, 10), (['old'], ['edge', 'young']))

    def test_an_unknown_date_follows_its_rule(self):
        entries = [('ops', 'digest', None, 'grace'), ('ops', 'series', None, 'fail')]
        self.assertEqual(self.sort(entries, 10), (['series'], ['digest']))

    def test_the_text_names_the_date_and_the_deadline(self):
        outdated, pending = report([('app', 'a 1 -> 2', day(10), 'fail'),
                                    ('app', 'b 1 -> 2', day(25), 'fail')], 10, NOW)
        self.assertEqual(outdated, [('app', 'a 1 -> 2 [first newer release 2026-11-10, 18 days ago]')])
        self.assertEqual(pending, [('app', 'b 1 -> 2 [first newer release 2026-11-25, 3 days ago; due 2026-12-05]')])


class ProblemsFileTest(unittest.TestCase):
    def test_reads_the_lines_of_check_deps(self):
        with tempfile.NamedTemporaryFile('w', delete=False, encoding='utf-8') as file:
            file.write('app\tfoo 1 -> 2 (direct)\t2026-11-20T08:00:00.5Z\tfail\n')
            file.write('tool/server-dist/Dockerfile\tdigest a -> b\t\tgrace\n\n')
        self.addCleanup(os.unlink, file.name)
        self.assertEqual(read_problems(file.name), [
            ('app', 'foo 1 -> 2 (direct)', dt.datetime(2026, 11, 20, 8, 0, 0, 500000, tzinfo=UTC), 'fail'),
            ('tool/server-dist/Dockerfile', 'digest a -> b', None, 'grace'),
        ])


if __name__ == '__main__':
    unittest.main()
