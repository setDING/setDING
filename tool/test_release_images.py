"""The release build pulls no image from Docker Hub (#1832).

Docker Hub refused the GitHub runners during the release of 0.30.0, so the
images come from other registries, pinned by digest. This test fails for an
image without a registry (Docker means Docker Hub then), for one on Docker
Hub, for one without a digest, and for a QEMU or Buildx step that falls back
to the default image of its action, which is on Docker Hub.
"""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = sorted((ROOT / '.github/workflows').glob('*.yml'))
RELEASE = ROOT / '.github/workflows/release.yml'
DOCKERFILES = (ROOT / 'tool/release/linux.Dockerfile',
               ROOT / 'tool/server-dist/Dockerfile')


def problem(image):
    """What is wrong with an image reference, None if nothing is."""
    registry, slash, _ = image.partition('/')
    if not slash or not re.search(r'[.:]', registry):
        return 'no registry, so Docker Hub'
    if registry == 'docker.io' or registry.endswith('.docker.io'):
        return 'on Docker Hub'
    if not re.search(r'@sha256:[0-9a-f]{64}$', image):
        return 'not pinned by digest'
    return None


def steps(text, action):
    """The text of every step of a workflow that uses an action."""
    return [s for s in re.split(r'\n(?=      - )', text) if f'uses: {action}@' in s]


class ProblemTest(unittest.TestCase):
    def test_references(self):
        digest = '@sha256:' + 'a' * 64
        for image in ('buildpack-deps:bookworm' + digest,
                      'moby/buildkit:buildx-stable-1' + digest,
                      'docker.io/moby/buildkit:buildx-stable-1' + digest,
                      'registry-1.docker.io/moby/buildkit' + digest,
                      'mirror.gcr.io/moby/buildkit:buildx-stable-1'):
            self.assertIsNotNone(problem(image), image)
        self.assertIsNone(problem('mirror.gcr.io/moby/buildkit:v1' + digest))


# Regression tests for #1832.
class ReleaseImagesTest(unittest.TestCase):
    def test_base_images(self):
        for path in DOCKERFILES:
            images = re.findall(r'^FROM (?:--\S+ )*(\S+)', path.read_text(), re.M)
            self.assertTrue(images, path.name)
            for image in images:
                self.assertIsNone(problem(image), f'{path.name}: {image}')

    def test_images_of_the_workflow(self):
        env = dict(re.findall(r'^  ([A-Z]+_IMAGE): (\S+)$', RELEASE.read_text(), re.M))
        self.assertEqual(set(env), {'BINFMT_IMAGE', 'BUILDKIT_IMAGE'})
        for name, image in env.items():
            self.assertIsNone(problem(image), f'{name}: {image}')

    def test_steps_name_the_image(self):
        for action, line in (
                ('docker/setup-qemu-action', 'image: ${{ env.BINFMT_IMAGE }}'),
                ('docker/setup-buildx-action',
                 'driver-opts: image=${{ env.BUILDKIT_IMAGE }}')):
            self.assertTrue(steps(RELEASE.read_text(), action), action)
            for workflow in WORKFLOWS:
                for step in steps(workflow.read_text(), action):
                    self.assertIn(line, step, f'{workflow.name}: {action}')


if __name__ == '__main__':
    unittest.main()
