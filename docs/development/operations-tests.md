# Tests of the operations files

The scripts and configuration that install, deploy and back up the server run
only on the server, so a mistake in them would otherwise show up there first.
`make check` tests them (issue #644).

## Static checks (`tool/check-ops.sh`, job `ops`)

- **ShellCheck** on every shell script of the repository: `*.sh` and files with
  a `sh`/`bash` shebang. Turn a check off only for a line and with a reason
  (`# shellcheck disable=SCxxxx # why`).
- **Caddyfile** of the website (`tool/site/Caddyfile`): `caddy validate` and `caddy fmt`; it
  must be formatted as Caddy writes it (`caddy fmt --overwrite`).
- **Examples of the self-hosting docs** (`website/src/content/docs/self-hosting/`,
  ADR-0063): `tool/server-dist/doc-example.py` takes a titled code block from the
  German and the English page and fails if they differ. The `Caddyfile` of
  *Reverse proxy* gets `caddy validate` and `caddy fmt`, the unit of *Without
  Docker* `systemd-analyze verify`; the compose file of *Docker* is run by the
  image test. `tool/server-dist/test_doc_example.py` (job `tools`) tests the script.
- **GitHub Actions** of the workflows (`tool/check_actions.py`, #1623, #1311):
  every `uses: owner/repo@ref` must be a full commit SHA with its version as a
  comment (`@<sha> # v1.2.3`). A tag can be moved, and the release jobs hold the
  signing keys and store accounts; a commit also always resolves, unlike the
  missing moving tag that broke the release of 0.24.0-beta.2. Renovate raises
  the pins (ADR-0071). Needs no network; `tool/test_check_actions.py` (job
  `tools`) tests the script.
- **systemd units** of `tool/server/` and the example unit of the self-hosting
  docs: `systemd-analyze verify` (unknown keys,
  bad values). Skipped on machines without systemd. The binaries the units
  start exist only on the server and are ignored.

## Behaviour tests (`server/test/`, job `server`)

- **Update from the previous release** (`upgrade_test.dart`, ADR-0063): runs
  only in the [server release test](releases.md#server-release-test), which
  passes the previous release's bundle and image; skipped in `make check`.
- **Free ports of the Docker tests** (`start_on_free_port_test.dart`, #1321):
  the image and upgrade tests start `docker compose up` through
  `startOnFreePort` (`test/support/dist.dart`), which starts again on a new
  port when Docker reports the chosen one taken meanwhile.
- **Server image** (`image_test.dart`, ADR-0063): builds the image from a bundle
  (stub web build, fixed version) and starts it with the compose file of the
  self-hosting docs (*Docker*, `docker.mdx`; only the image and the host port
  replaced): runs as user 65532, labels and `HEALTHCHECK`, the container becomes
  healthy, API, `serverVersion` and web client, sign-up and delta sync, data kept
  over a restart, `founder-invite` and `healthcheck` with `docker compose exec`,
  backups configured and written into the volume. Needs Docker with Compose:
  `make check` skips it without, `make check-full` and `make release-gate` fail
  (`SETDING_REQUIRE_DOCKER=1`).
- **Server bundle** (`bundle_test.dart`, ADR-0063): builds the bundle with
  `tool/server-dist/build-bundle.sh` (a stub web build, a fixed version) and
  checks its content, licences and `SHA256SUMS`. Then it unpacks it and starts
  it as it is (`./pocketbase serve` in the bundle directory) and with the
  `ExecStart` of the unit of the self-hosting docs (*Without Docker*, `native.mdx`; paths
  moved into a temporary directory, the port replaced): health, `serverVersion`,
  the web client and the landing page's link to it, sign-up and delta sync,
  `founder-invite`, `healthcheck`, and a built-in backup restored into the
  unit's data directory.

- **Backup and restore** (`backup_test.dart`): runs `tool/server/backup-now.sh`
  (`setding-backup-now` on the owner's servers) against a running PocketBase with a
  band, a song and a PDF attachment, checks that PocketBase lists the ZIP like its
  own backups, changes data, restores the archive exactly as
  [the server guide](../operations/server.md#restore) describes and checks that
  the records, the users' passwords and the file are back as they were. Also: the
  default name of a manual backup, and no backup without a database. The script
  takes `PB_DATA` and `OWNER` from the environment for this. Needs `sqlite3`, `zip`
  and `unzip`.
- **Going back after a failed update** (`rollback_test.dart`, #2039): runs
  `tool/server/rollback.sh` with a new bundle that does not start: with data the new
  version has migrated and with data it left alone, with a damaged backup and with a
  previous version that does not answer either. `systemctl` and `setding` are stubs;
  the backup is one of `backup-now.sh`.
- **Off-site copy** (`watch_test.dart`, #2038): `setding-watch fetch` with the real
  `setding-remote` behind a stub `ssh`: the copy can be decrypted and restored, old
  copies go, a damaged, an old and a missing backup are reported, and the key of the
  watch host can ask for nothing else. `setding-watch check` (#2037) with a stub
  `sendmail`: one mail per change, a reminder after a day, each kind of problem. It also checks that the server keeps only the
  newest three backups before updates. Needs `gpg`.
- **Server targets** (`tool/test_server_targets.py`, job `tools`): which server
  `make server-*` works on (`TARGET`, `SERVER_PROD`, `SERVER_STAGING`,
  `SERVER_SITE`), that `server-install` needs `FORCE=1` for production, that remote
  commands run as root or with `sudo -n`, and that the old `SERVER`/`SITE_SERVER`
  are refused; the deploy scripts and `ssh` are stubs.
- **SSH connection of a deploy** (`tool/test_ssh_wait.py`, job `tools`, #1774):
  with a stub `ssh` that fails like a reset connection, `ssh-wait.sh` tries
  again, gives up after its attempts and does not repeat a failure on the
  server; `deploy.sh` gets past a reset first connection.
- **Server install** (`tool/test_server_install.py`, job `tools`, #1643): reads
  `tool/server/install.sh`, which cannot run without root: every `apt-get` call
  goes through the helper that waits for the dpkg lock, and all package work
  comes before the bundle is switched and the service restarted.
- **Website server** (`site_server_test.dart`): runs Caddy with the real
  Caddyfile (only the port and site directory replaced) and checks the
  `www` redirect, the 404 page, compression and the cache headers.

## Check tools

ShellCheck (GPL-3.0), Caddy (Apache-2.0) and geckodriver (MPL-2.0, for
`make web-test BROWSER=firefox`, [web-tests.md](web-tests.md)) are pinned in
[`tool/fetch-tool.sh`](../../tool/fetch-tool.sh), like cyclonedx-cli (Apache-2.0, which
validates the SBOMs of a release, ADR-0037), downloaded into the cache
(`~/.cache/setding`) and verified (ShellCheck, geckodriver and cyclonedx-cli against SHA-256
sums pinned in the script, Caddy against the release's `checksums.txt`). They only run on the
development machine and in CI; nothing of them is copied into the repository or
shipped (owner decision 2026-11-20). `CADDY_BIN` overrides the Caddy binary, as
`POCKETBASE_BIN` does for PocketBase.

`tool/check-deps.sh` checks that the pinned versions are the latest GitHub
releases. To raise ShellCheck, update `SHELLCHECK_VERSION` and the four
SHA-256 sums (`sha256sum` of the release's `.tar.xz` archives). To raise
geckodriver, update `GECKODRIVER_VERSION` and its four sums (the digests
GitHub shows for the release's `.tar.gz` archives); the same for cyclonedx-cli with
`CYCLONEDX_VERSION` and the digests of its binaries.

## Not tested

`install.sh`, `deploy.sh` and the release scripts need root, SSH to a server or
Docker; they are only linted (`install.sh` also has the structure test above). The restore on a Debian container was tested by
hand (see the server guide).
