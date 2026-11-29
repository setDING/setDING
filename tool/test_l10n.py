"""Tests that Flutter builds never write the committed translations (#1329).

While app/l10n.yaml existed, every flutter build, flutter test and flutter
pub get rewrote app/lib/l10n/generated/ in place; builds running at the same
time in make release-gate compiled a file another one was rewriting
("Method not found: 'AppLocalizationsPt'"). tool/l10n.sh generates them
instead, and deletes the build records with which Flutter would otherwise
delete them as stale outputs in a checkout built before.
"""

import json
import os
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SCRIPT = os.path.join(HERE, 'l10n.sh')

RECORDS = ['gen_localizations.stamp', 'gen_localizations.d']


class L10nConfigTest(unittest.TestCase):
    def test_flutter_does_not_generate_the_translations(self):
        # Flutter runs its gen_localizations step whenever this file exists.
        self.assertFalse(
            os.path.exists(os.path.join(ROOT, 'app', 'l10n.yaml')),
            'app/l10n.yaml makes every Flutter build rewrite '
            'app/lib/l10n/generated/; the options belong in tool/l10n.sh')

    def test_generate_flag_stays_on(self):
        # flutter gen-l10n refuses to run without it.
        with open(os.path.join(ROOT, 'app', 'pubspec.yaml'), encoding='utf-8') as f:
            self.assertIn('\n  generate: true\n', f.read())


class ForgetBuildRecordsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.app = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, *parts):
        path = os.path.join(self.app, *parts)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('{}')
        return path

    def run_script(self, *args):
        env = dict(os.environ, L10N_APP=self.app)
        return subprocess.run([SCRIPT, *args], env=env, capture_output=True,
                              text=True, check=False)

    def test_deletes_the_records_of_every_configuration(self):
        records = [self.write(base, config, name)
                   for base in ('.dart_tool/flutter_build', 'build')
                   for config in ('0a1b', '2c3d')
                   for name in RECORDS]
        result = self.run_script('--forget-build-records')
        self.assertEqual(result.returncode, 0, result.stderr)
        for path in records:
            self.assertFalse(os.path.exists(path), path)

    # Regression test for #1341: Flutter deletes every file of a
    # configuration's outputs.json that its next build does not produce, so
    # a build of a configuration last built before #1329 deleted the
    # committed translations in the middle of make release-gate.
    def test_forgets_the_translations_in_the_outputs_of_every_configuration(self):
        generated = os.path.join(self.app, 'lib/l10n/generated')
        other = os.path.join(self.app, 'build/app/intermediates/flutter/debug/app.so')
        files = {}
        for base in ('.dart_tool/flutter_build', 'build'):
            for config in ('0a1b', '2c3d'):
                path = self.write(base, config, 'outputs.json')
                with open(path, 'w', encoding='utf-8') as f:
                    json.dump([os.path.join(generated, 'app_localizations.dart'),
                               os.path.join(generated, 'app_localizations_de.dart'),
                               other], f)
                files[path] = [other]
        only = self.write('.dart_tool/flutter_build/4e5f/outputs.json')
        with open(only, 'w', encoding='utf-8') as f:
            json.dump([os.path.join(generated, 'app_localizations.dart')], f)
        files[only] = []
        result = self.run_script('--forget-build-records')
        self.assertEqual(result.returncode, 0, result.stderr)
        for path, expected in files.items():
            with open(path, encoding='utf-8') as f:
                self.assertEqual(json.load(f), expected, path)

    def test_keeps_everything_else(self):
        kept = [
            self.write('.dart_tool/flutter_build/0a1b/dart2js.d'),
            self.write('.dart_tool/flutter_build/0a1b/outputs.json'),
            self.write('build/web/gen_localizations.d.txt'),
            # Deeper than a build configuration: not a record of Flutter's.
            self.write('build/web/assets/x/gen_localizations.d'),
            self.write('lib/l10n/generated/app_localizations.dart'),
        ]
        result = self.run_script('--forget-build-records')
        self.assertEqual(result.returncode, 0, result.stderr)
        for path in kept:
            self.assertTrue(os.path.exists(path), path)

    def test_without_build_directories(self):
        result = self.run_script('--forget-build-records')
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unknown_argument(self):
        result = self.run_script('--nope')
        self.assertEqual(result.returncode, 2)
        self.assertIn('usage', result.stderr)


if __name__ == '__main__':
    unittest.main()
