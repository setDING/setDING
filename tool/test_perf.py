#!/usr/bin/env python3
"""tool/perf.sh and tool/android-test.sh must never remove the user's own
setDING from the device: `flutter drive` and `flutter test` uninstall the
application of the APK they find, or app.setding when there is none."""
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


class PerfTest(unittest.TestCase):
    def test_drives_the_finished_test_app(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            (tmp / 'tool').mkdir()
            (tmp / 'app').mkdir()
            shutil.copy(ROOT / 'tool/perf.sh', tmp / 'tool/perf.sh')
            (tmp / 'tool/perf-summary.py').write_text('')
            calls = tmp / 'calls'
            for name in ('flutter', 'adb'):
                tool = tmp / name
                tool.write_text(
                    f'#!/bin/sh\necho "{name} itest=$SETDING_ANDROID_ITEST $*" >>"{calls}"\n'
                )
                tool.chmod(0o755)
            env = {
                **os.environ,
                'PATH': f'{tmp}:{os.environ["PATH"]}',
                'ADB': str(tmp / 'adb'),
                'ONLY': 'beat_chords',
            }
            subprocess.run(['bash', tmp / 'tool/perf.sh'], check=True, env=env)
            build, drive = [
                line for line in calls.read_text().splitlines()
                if line.startswith('flutter')
            ]
            self.assertIn('itest=1 build apk --profile', build)
            self.assertIn('PERF_ONLY=beat_chords', build)
            self.assertIn('itest=1 drive', drive)
            self.assertIn('--use-application-binary=', drive)

    def test_android_test_builds_the_test_app_first(self):
        script = (ROOT / 'tool/android-test.sh').read_text()
        itest = script.index('export SETDING_ANDROID_ITEST=1')
        build = script.index('\nflutter build apk --debug')
        run = script.index('\nflutter test ')
        self.assertLess(itest, build)
        self.assertLess(build, run)


if __name__ == '__main__':
    unittest.main()
