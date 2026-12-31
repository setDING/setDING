"""Tests of the job selection of make check (tool/check_select.py, #684)."""

import pathlib
import unittest

from check_select import JOBS, select


def jobs(*files, **kw):
    return select(list(files), **kw)[0]


class SelectTest(unittest.TestCase):
    def test_empty_change_runs_everything_with_grace(self):
        self.assertEqual(select([]), (JOBS, 'grace', 'no changes against main'))

    def test_app_code_runs_the_app_jobs(self):
        self.assertEqual(jobs('app/lib/ui/song_screen.dart'),
                         ['app-static', 'app-tests', 'app-web'])

    def test_app_tests_skip_the_web_build(self):
        self.assertEqual(jobs('app/test/song_screen_test.dart'),
                         ['app-static', 'app-tests'])

    def test_chordpro_runs_the_app_too(self):
        self.assertEqual(jobs('packages/chordpro/lib/src/parser.dart'),
                         ['chordpro', 'app-static', 'app-tests', 'app-web'])

    def test_server_runs_the_app_sync_tests(self):
        self.assertEqual(jobs('server/pb_migrations/1_x.js'),
                         ['server', 'app-static', 'app-tests'])

    def test_website_and_screenshots(self):
        self.assertEqual(jobs('website/src/content/docs/en/sets.md',
                              'docs/screenshots/en/sets.png'), ['website'])

    def test_whats_new_reaches_the_website(self):
        self.assertIn('website', jobs('app/assets/whats_new.json'))

    def test_a_tool_not_named_in_the_rules_is_checked(self):
        # Regression test for #2041.
        self.assertEqual(jobs('tool/copy-screenshots.sh'), ['ops'])
        self.assertEqual(jobs('tool/some-new-tool.sh'), ['ops'])
        self.assertEqual(jobs('tool/some_new_tool.py'), ['tools'])
        self.assertEqual(jobs('tool/perf/some_new_tool.py'), ['tools'])
        self.assertEqual(jobs('tool/release/some_new_tool.py'), ['changelog', 'tools'])

    def test_every_test_of_a_tool_runs(self):
        # check.sh names them one by one; a new one is easily forgotten.
        root = pathlib.Path(__file__).resolve().parents[1]
        check = (root / 'tool' / 'check.sh').read_text()
        missing = [p.name for p in (root / 'tool').rglob('test_*.py')
                   if p.stem not in check]
        self.assertEqual(missing, [])

    def test_upgrade_guard_runs_its_tests(self):
        self.assertEqual(jobs('tool/upgrade_guard.py'), ['tools'])
        self.assertEqual(jobs('tool/triage.py'), ['tools'])

    def test_renovate_config_runs_its_tests(self):
        # renovate.json's ignoreDeps must equal the pins (ADR-0071).
        self.assertEqual(jobs('renovate.json'), ['tools'])
        self.assertEqual(jobs('tool/test_renovate_config.py'), ['tools'])
        self.assertIn('tools', jobs('app/pubspec.yaml'))
        self.assertEqual(jobs('server/pubspec.yaml'),
                         ['server', 'tools', 'app-static', 'app-tests'])

    def test_coverage_ratchet_runs_its_tests(self):
        # test_ratchet checks the checked-in minimums' paths (#1247).
        self.assertEqual(jobs('tool/coverage/ratchet.json'), ['tools'])
        self.assertEqual(jobs('tool/coverage/ratchet.py'), ['tools'])

    def test_nightly_test_summary_runs_its_tests(self):
        self.assertEqual(jobs('tool/ci/test_report.py'), ['tools'])

    def test_systemd_filter_runs_ops_and_its_tests(self):
        self.assertEqual(jobs('tool/systemd_verify_filter.py'), ['ops', 'tools'])

    def test_release_gate_runs_ops_and_its_tests(self):
        self.assertEqual(jobs('tool/release-gate.sh'), ['ops', 'tools'])
        self.assertEqual(jobs('tool/test_release_gate.py'), ['tools'])

    def test_help_links_reach_the_website(self):
        # The website tests that the app's help pages exist (#993).
        self.assertEqual(jobs('app/lib/ui/widgets/docs_link.dart'),
                         ['website', 'app-static', 'app-tests', 'app-web'])

    def test_version_bump_checks_the_changelog(self):
        self.assertIn('changelog', jobs('app/pubspec.yaml'))

    def test_docs_only_runs_nothing(self):
        self.assertEqual(jobs('docs/architecture/adr/0010-git-workflow.md',
                              'AGENTS.md', 'README.md'), [])

    def test_architecture_md_runs_its_codemap_test(self):
        self.assertEqual(jobs('ARCHITECTURE.md'), ['app-tests'])

    def test_shell_scripts_run_shellcheck(self):
        self.assertEqual(jobs('tool/e2e-test.sh'), ['ops'])
        # Also its own test: it never removes an installed release.
        self.assertEqual(jobs('tool/android-test.sh'), ['ops', 'tools'])
        self.assertEqual(jobs('tool/site/Caddyfile'), ['server', 'ops'])

    def test_server_bundle_runs_its_tests(self):
        self.assertEqual(
            jobs('tool/server-dist/build-bundle.sh'), ['server', 'ops'])
        self.assertEqual(
            jobs('tool/server-dist/doc-example.py'), ['server', 'ops', 'tools'])

    def test_self_hosting_docs_run_their_examples(self):
        self.assertEqual(
            jobs('website/src/content/docs/self-hosting/docker.mdx'),
            ['server', 'ops', 'website'])
        self.assertEqual(
            jobs('website/src/content/docs/en/self-hosting/native.mdx'),
            ['server', 'ops', 'website'])

    def test_server_image_pins_its_base_image(self):
        self.assertEqual(select(['tool/server-dist/Dockerfile'])[1], 'strict')

    def test_prefix_needs_a_separator(self):
        # tool/sbom matches tool/sbom/… and tool/sbom.sh, not tool/sbomx.
        self.assertEqual(jobs('tool/sbom/lib/main.dart'), ['sbom'])
        self.assertEqual(jobs('tool/sbom.sh'), ['ops', 'sbom'])

    def test_l10n_generator(self):
        # The script generates and checks the committed translations (#1329).
        self.assertEqual(jobs('tool/l10n.sh'), ['ops', 'tools', 'app-static'])
        self.assertEqual(jobs('tool/test_l10n.py'), ['tools'])

    def test_check_files_run_everything(self):
        for f in ('Makefile', 'tool/check.sh', 'tool/check_select.py',
                  '.github/workflows/ci.yml'):
            selected, deps, reason = select([f])
            self.assertEqual(selected, JOBS, f)
            self.assertEqual(deps, 'grace')
            self.assertIn(f, reason)

    def test_unknown_files_run_everything(self):
        selected, _, reason = select(['something/new.txt'])
        self.assertEqual(selected, JOBS)
        self.assertIn('matches no rule', reason)

    def test_large_changes_run_everything(self):
        files = [f'app/lib/f{i}.dart' for i in range(41)]
        self.assertEqual(select(files)[0], JOBS)
        self.assertEqual(jobs(*files[:40]), ['app-static', 'app-tests', 'app-web'])
        self.assertEqual(select(files[:5], threshold=4)[0], JOBS)

    def test_deps_strict_only_when_pins_change(self):
        self.assertEqual(select(['app/lib/main.dart'])[1], 'warn')
        self.assertEqual(select(['app/pubspec.lock'])[1], 'strict')
        self.assertEqual(select(['website/package.json'])[1], 'strict')
        self.assertEqual(select(['server/pubspec.yaml'])[1], 'strict')
        self.assertEqual(select(['Makefile', 'tool/server/pocketbase.sha256'])[1], 'strict')

    def test_full_runs_use_the_grace_period(self):
        # The nightly check of main and make check-full on main (ADR-0071).
        self.assertEqual(select([])[1], 'grace')
        self.assertEqual(select(['Makefile'])[1], 'grace')
        self.assertEqual(select(['something/new.txt'])[1], 'grace')
        self.assertEqual(select([f'app/lib/f{i}.dart' for i in range(41)])[1], 'grace')

    def test_full_runs_that_change_pins_stay_strict(self):
        self.assertEqual(select(['Makefile', 'app/pubspec.lock'])[1], 'strict')
        self.assertEqual(select(['something/new.txt', 'website/package.json'])[1], 'strict')
        files = [f'app/lib/f{i}.dart' for i in range(41)] + ['server/pubspec.yaml']
        self.assertEqual(select(files)[1], 'strict')

    def test_jobs_keep_the_order_of_check_sh(self):
        selected = jobs('app/lib/a.dart', 'website/x.md', 'packages/chordpro/a.dart')
        self.assertEqual(selected, [j for j in JOBS if j in selected])


if __name__ == '__main__':
    unittest.main()
