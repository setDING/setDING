# ADR-0014: Server hosting and operations

- **Status:** Accepted
- **Date:** 2026-11-15

## Context

ADR-0004 chose a self-hosted PocketBase on an "existing server" and left open the
server details (OS, Docker, domain/HTTPS) and the backup concept. They are now known:

- The owner runs a **Proxmox** server and has a domain managed at **Cloudflare**.
- PocketBase is a single Go binary with SQLite; the load is small (a few bands with
  3–10 members each, PDFs up to 20 MB, ADR-0009).
- The server must be reachable from the internet over HTTPS: the apps sync from
  anywhere, and invitation links need a public landing page and deep-link
  verification files (ADR-0005).
- The server should be set up and maintained by agents from the repository, in a
  reproducible way. The tablets work offline (ADR-0001), so a short server outage
  only delays syncing.

## Decision

1. **Runtime:** **production** runs on a rented **VPS** (Infomaniak VPS Lite,
   Debian 13), the **test server** in an unprivileged Debian LXC container on the
   owner's Proxmox. Both run the published server bundle (ADR-0063) as a **native
   systemd service** in the layout of the self-hosting documentation (own system
   user, bundle in `/opt/setding/current`, data in `/var/lib/setding/pb_data`),
   bound to `127.0.0.1:8090`. No Docker.
2. **Publication:** a **Cloudflare Tunnel** (`cloudflared` in the same container)
   publishes PocketBase under a hostname of the owner's domain. No open ports, no port
   forwarding, TLS handled by Cloudflare. This replaces the reverse proxy (Caddy)
   mentioned in ADR-0004.
   - Cloudflare Access protects **only the admin UI** (`/_/*`) and the sign-in of the
     superusers (`/api/collections/_superusers/*`), on **every** hostname
     of the tunnel (API and web client); the API stays open to the apps, which cannot
     complete an Access login. Nothing people need may be below `/_/` (ADR-0016).
   - Bot protection/challenges are disabled for this hostname, so they do not block
     API calls.
   - PocketBase trusts the `CF-Connecting-IP` header to see client IPs
     (`SETDING_TRUSTED_PROXY_HEADER`, written by `install.sh`; #1195).
3. **Provisioning as code:** the idempotent script [`tool/server/install.sh`](../../../tool/server/install.sh)
   installs and updates a server: the bundle (PocketBase, hooks, migrations and web
   client, checked against the release's `SHA256SUMS`), the systemd unit,
   `cloudflared` from Cloudflare's apt repository, unattended security updates and SSH
   with keys only. It is run from the development machine over SSH: `make
   server-release` installs a published release, `make server-install` the working tree
   on the test server; further `make server-*` targets cover status, logs and backups.
   A version that does not answer after the switch is replaced by the previous one
   (`rollback.sh`).
4. **Secrets stay with the owner:** the tunnel token, the Cloudflare account, the
   Access policy and the PocketBase superuser password are set up by the owner, never
   by agents and never stored in the repository.
5. **Backups:** PocketBase's own backup function, configured from `SETDING_BACKUP_CRON`
   and `SETDING_BACKUP_KEEP` at every start (default: daily at 03:00, the newest 14), and
   a backup before every version change. A host of the owner fetches the newest backup
   and the settings every night and keeps them encrypted (`tool/server/watch/`); `make
   server-fetch-backup` copies one to the development machine.
6. **Monitoring:** the host that fetches the copy checks the health address, the disk
   and the age of the backups every ten minutes and mails when that changes.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Native systemd service** on a VPS or in an LXC (chosen) | Smallest footprint, simple updates (one bundle) | Tied to Debian/systemd; less isolation than a VM |
| VM with Docker (Compose) | Strong isolation, common deployment format | More resources and moving parts for a single binary |
| Docker inside the LXC | Container image as deployment unit | Nesting in unprivileged LXC is fiddly; no benefit for one binary |
| Port forwarding + Caddy (Let's Encrypt) | No dependency on Cloudflare, no upload limits | Open port, public home IP, certificate and router setup |
| Cloudflare Tunnel (chosen) | No open port, IP hidden, TLS and DDoS protection included | Dependency on Cloudflare; 100 MB upload limit per request (free plan) and ~100 s idle timeout for realtime (SSE) connections |
| **PocketBase's built-in backups** (chosen, ADR-0063) | Same for every self-hosted server, restored in the admin UI; a hook sets the schedule from the environment | On the same host only, so a second host fetches a copy |
| Own systemd timer with SQLite's online backup | Independent of PocketBase | A second backup format, only on the owner's servers; it was used until 2026-11-26 |

## Consequences

- The server can be rebuilt from scratch with `make server-install`; changes to the
  setup go through PRs like code.
- PDF uploads (max. 20 MB, by default 5 MB, ADR-0070) stay well below Cloudflare's upload limit.
- The client must tolerate dropped realtime connections (the PocketBase SDK
  reconnects; the delta sync of ADR-0004 catches up anyway).
- PocketBase updates are deliberate: change `PB_VERSION`, read the release notes,
  run `make server-install` on the test server first; production gets it with a release.
- Operations guide: [`docs/operations/server.md`](../../operations/server.md).

## Decision log

- 2026-11-15: Proposed after the owner chose Proxmox LXC + Cloudflare and asked for
  provisioning from the repository via `make`.
- 2026-11-15: Accepted by the owner.
- 2026-11-15: Production instance installed on an LXC container, public hostname `api.realchord.app`.
- 2026-11-15: The web client (ADR-0018, accepted) is served by the same PocketBase from `pb_public`, deployed with the server targets and published as a second tunnel hostname `app.realchord.app` (tunnel and DNS entry by the owner).
- 2026-11-15: The container time zone is set to `Europe/Zurich` by `install.sh` (it was `Etc/UTC`, so logs, backup names and the backup timer were an hour off). The clock comes from the Proxmox host; PocketBase keeps storing UTC.
- 2026-11-16: Web client hosting implemented (#27): `make server-install` builds it from the same commit and installs it to `/opt/pocketbase/pb_public` (`--publicDir`); `REALCHORD_WEB_URL` goes into `pocketbase.env` once the hostname exists (docs/operations/server.md step 6).
- 2026-11-17: **ADR-0024** (accepted): `pocketbase.env` gains `REALCHORD_REGISTRATION` (`invite_only` default / `open`) and `REALCHORD_EMAIL_VERIFICATION` (`off` default / `required`, needs SMTP); a `make` target creates founder invitations; rate limits for sign-up and invitation routes.
- 2026-11-17: App renamed to **setDING** (#318): public hostnames `api.setding.app` and `app.setding.app`, settings in `/etc/setding/pocketbase.env` with `SETDING_*` variables, backup units `setding-backup.*`. The RealChord installation on the production container is replaced by a fresh one (#320).
- 2026-11-17: Production is updated with `make server-release` after a release (#345): it waits for the tag's green release build and the GitHub Release, deploys from a clean checkout of the tag and stamps the version (`pb_hooks/setding-version.txt`, reported as `serverVersion` by `/api/setding/config`). `make server-install` deploys the working tree, stamped `X.Y.Z-dev+<commit>`, for the first install, test instances and emergencies.
- 2026-11-19: `make server-install` generates `SETDING_INVITE_KEY` in `pocketbase.env` once if it is missing (#579, ADR-0005); it encrypts the stored invitation tokens and is not part of the `pb_data` backups. The rest of the file stays the owner's.
- 2026-11-22: Host-specific details of the owner's installation (LAN address, container number and size) removed from the repository (#947). `SERVER` has no default any more; each machine sets it in the git-ignored `local.mk`.
- 2026-11-24: **ADR-0063** (accepted, #1048) changes runtime, provisioning and backups: production on a rented VPS and this LXC as staging, both running the published server bundle natively with systemd; `make server-release` installs the published bundle; `install.sh` becomes internal operations tooling; backups through PocketBase's own backup function in a hook cron job; the website deployed independently of the backend.
- 2026-11-26: Operations tooling for ADR-0063 §7 (#1055): `tool/server/install.sh` installs a **server bundle** (`/opt/setding/current`, `/var/lib/setding/pb_data`, `/etc/setding/setding.env`, the systemd unit of the self-hosting docs, `/usr/local/bin/setding` and `setding-backup-now`), with cloudflared, unattended updates, SSH hardening and a backup before every version change; `pocketbase.service` and the `setding-backup` timer are gone, the built-in backups replace them. `make server-release` installs the bundle published with the release (checked against `SHA256SUMS`); `make server-install` builds one from the working tree for the test server. The targets use `SERVER_PROD`, `SERVER_STAGING` and `SERVER_SITE` (`TARGET=prod|staging`; `server-install` on production only with `FORCE=1`) and run as root or with `sudo -n`. Production moves to an Infomaniak VPS Lite (Debian 13, amd64, own Cloudflare Tunnel, also serving the website), the LXC becomes the test server under `setding.dev` (owner, 2026-11-26); this resolves the open point of a staging server.
- 2026-11-27: The trusted proxy header is no longer a manual step in the admin UI (#1195): `install.sh` adds `SETDING_TRUSTED_PROXY_HEADER=CF-Connecting-IP` to `setding.env` when it is missing, and the server applies it at every start (ADR-0063).
- 2026-12-06: Security review (#1621): `install.sh` generates
  `SETDING_SETTINGS_KEY` next to `SETDING_INVITE_KEY`; the stored PocketBase
  settings are encrypted with it (ADR-0063). The key is kept with the off-host
  backups' other secret; a backup is restored only with the same key. This resolves
  the open point of encrypting the settings.
- 2026-12-07: `tool/server/install.sh` does all package work (system packages, cloudflared) before it switches the bundle and restarts the service, and every `apt-get` call waits up to five minutes for the dpkg lock (#1643). The deploy of 0.27.1 on production had stopped in the cloudflared step, after the switch, because another `apt-get` held the lock; a second run completed it.
- 2026-12-16: The Access application has to cover `/_/*` on the web client's hostname, too (#1801): the same PocketBase serves the admin UI there, reachable without Access until the owner adds the path (docs/operations/server.md, section 3). The links in account mails no longer lead below `/_/` (ADR-0016).
- 2026-12-30: **A failed deploy goes back by itself** (#2039): when the new version does not answer after the switch, `install.sh` runs `rollback.sh`, which links the previous bundle again, restores the `pre-update` backup if the data was migrated, restarts and checks. Until then the server stayed down until someone did these steps by hand.
- 2026-12-30: **Encrypted off-site copy of the backups** (#2038, owner decision): a host of the owner (the Proxmox at home) fetches the newest backup and `setding.env` every night through a key that can run only `setding-remote`, checks the database, encrypts both for a GPG key whose private part is elsewhere, and keeps the copies for 14 days (`tool/server/watch/`). Pull, so production needs no access to that network. The server keeps only the newest three `pre-update` backups, none longer than the automatic ones.
- 2026-12-30: **Monitoring by mail** (#2037, owner decision; resolves the open point here and in ADR-0063): the host that fetches the off-site copy also checks the public health address, the disk, the age of the backups and copies and the nightly purge every ten minutes, and mails when that changes. Accepted gap: no alert while that host is offline.
- 2026-12-30: Body brought up to date with the decisions of the log (#2042): production on the VPS, server bundle, built-in backups. The guard in `install.sh` against the installation from before the bundles and the runbook of the finished move are removed.
- 2026-12-30: The sign-in of the superusers (`/api/collections/_superusers/*`) belongs behind Access, too: it was reachable without it. The server answers it at this address only (`pb_hooks/superusers.pb.js`; PocketBase also takes the ID of the collection), so a rule in the proxy covers it. The owner adds the path in Cloudflare.

## Open points

- None.
