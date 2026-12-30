# setDING – local development helpers (Linux).
#
# Test instances use their own data directory (DATA_DIR, default .dev-data/),
# so they never touch the data of a normally started app.
#
#   make            show this help
#   make dev        start a test instance with hot reload
#   make start      build and start a test instance (without Flutter tooling)
#   make reset      delete the test instance's data (fresh start with demo song)
#   make backend    start a local PocketBase with the repository's schema and hooks
#   make perf       measure performance on a USB-connected Android device
#   make android-test  run the Android integration tests (emulator, or DEVICE=<id>)
#   make web-test      run the web integration tests in headless Chrome (BROWSER=firefox)
#   make e2e           run the end-to-end tests: Linux desktop + web client against one backend
#   make coverage   measure the test coverage (report only, no threshold)
#   make coverage-ratchet  measure it and check the minimums of the critical areas
#   make apk        build an Android APK for manual installation (sideloading)
#   make android-install  install the local build as "setDING Beta" next to a release
#   make android-keystore  create the Android release key (owner, once)
#   make android-upload-keystore  create the Google Play upload key (owner, once)
#   make update-keygen  create the key that signs the app updates (owner, once)
#   make release    build the Linux release package (runs on any x86-64 Linux)
#   make sbom       build the Linux release with its CycloneDX SBOM and validate it
#   make changelog  draft the CHANGELOG.md section of the next release from the commits
#   make site       build the website and user documentation (website/, ADR-0030)
#   make server-*   install and operate the PocketBase server (SERVER=root@host or local.mk)

SHELL := /bin/bash
.DEFAULT_GOAL := help

ROOT     := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
APP      := $(ROOT)/app
PACKAGE  := $(ROOT)/packages/chordpro
DATA_DIR ?= $(ROOT)/.dev-data

# Flutter from PATH, otherwise from ~/development/flutter.
FLUTTER  ?= $(shell command -v flutter 2>/dev/null || echo $(HOME)/development/flutter/bin/flutter)
DART     := $(dir $(FLUTTER))dart

BUNDLE_DIR := $(APP)/build/linux/x64/debug/bundle
BUNDLE   := $(BUNDLE_DIR)/setding

# Android APK for sideloading (make apk). The release build is signed with the
# release key from app/android/key.properties if it exists, otherwise with the
# machine's debug key (app/android/app/build.gradle.kts, ADR-0021).
export ANDROID_HOME ?= $(HOME)/Android/Sdk
ADB         ?= $(ANDROID_HOME)/platform-tools/adb
APK_VERSION := $(shell sed -n 's/^version: *\([^+]*\).*/\1/p' $(APP)/pubspec.yaml)
APK_COMMIT  := $(shell git -C $(ROOT) rev-parse --short HEAD 2>/dev/null || echo unknown)
# Full commit of the Linux release build: archived and recorded in its SBOM.
RELEASE_COMMIT := $(shell git -C $(ROOT) rev-parse HEAD 2>/dev/null || echo unknown)
APK         := $(APP)/build/setding-$(APK_VERSION)-$(APK_COMMIT).apk
# Beta build (make android-install): own application ID app.setding.beta, so it is
# installed next to a release installation with its own data. DEVICE=<id> picks a
# device when several are connected; BETA_MODE=debug|profile|release.
BETA_MODE   ?= release
BETA_APK    := $(APP)/build/app/outputs/flutter-apk/app-$(BETA_MODE).apk
# Commit shown in the beta's version (Settings -> About), "-dirty" when the working
# tree has uncommitted changes, since the beta is built from the working tree.
BETA_COMMIT  = $(APK_COMMIT)$(shell git -C $(ROOT) diff --quiet HEAD 2>/dev/null || echo -dirty)

# Flutter version used for development; CI reads it from here
# (.github/workflows/ci.yml), the Linux release image installs it.
FLUTTER_VERSION ?= 3.50.4
DOCKER          ?= docker

# Linux release package (make release, ADR-0019), named after version and commit.
# Built in a Debian container (tool/release/linux.Dockerfile) so the result runs on
# every x86-64 CPU and distribution, not only on the machine that runs make.
# CI (ADR-0021) sets RELEASE_NAME without the commit and BUILD_NUMBER to its run number.
RELEASE_NAME  ?= setding-$(APK_VERSION)-$(APK_COMMIT)
RELEASE_IMAGE ?= setding-release-linux:$(FLUTTER_VERSION)
BUILD_NUMBER  ?=
# Extra flutter build arguments of the release build; CI passes the staging
# server of pre-releases (ADR-0069).
DART_DEFINES  ?=

# Android release key (make android-keystore, ADR-0021); never inside the repository.
ANDROID_KEYSTORE ?= $(HOME)/.local/share/setding/android-release.jks
# Google Play upload key (make android-upload-keystore, ADR-0067).
ANDROID_UPLOAD_KEYSTORE ?= $(HOME)/.local/share/setding/play-upload.jks

# Key that signs the updates of the Windows app and the AppImage (ADR-0090).
UPDATE_SIGNING_KEY_FILE ?= $(HOME)/.local/share/setding/update-signing-key.pem

# The owner's servers (ADR-0014, ADR-0063 §7, docs/operations/server.md), SSH
# targets without defaults, set in the git-ignored local.mk:
#   SERVER_PROD     production (api.setding.app)
#   SERVER_STAGING  test server (setding.dev)
#   SERVER_SITE     the website (setding.app)
# The make server-* targets pick one with TARGET=prod|staging (server-install
# defaults to staging, the others to prod). Non-root users need sudo without a
# password there. PB_VERSION is the pinned PocketBase version; updates are
# deliberate (ADR-0004).
-include $(ROOT)/local.mk
SERVER_PROD     ?=
SERVER_STAGING  ?=
SERVER_SITE     ?=
PB_VERSION      ?= 0.44.0
# One SSH connection per server, reused for 60 s: deploys and targets open
# several sessions, and the VPS's provider throttles many new connections in
# a row (#1055).
SSH             ?= ssh -o ControlMaster=auto -o ControlPath=$(HOME)/.ssh/setding-%C -o ControlPersist=60
SERVER_BACKUPS  := /var/lib/setding/pb_data/backups
BACKUP_DIR      ?= $(ROOT)/.server-backups
# Where the setup files stay on the watch host (make server-watch-setup).
WATCH_DIR       := /usr/local/lib/setding-watch
# Overridable for the tests of these targets (tool/test_server_targets.py).
SERVER_DEPLOY   ?= $(ROOT)/tool/server/deploy.sh
SERVER_RELEASE_DEPLOY ?= $(ROOT)/tool/release/deploy-server.sh
SITE_DEPLOY     ?= $(ROOT)/tool/site/deploy-site.sh
# The server a server-* target works on, and a remote prefix that runs a
# command as root: directly as root, else with sudo -n (`$$s command`).
T   = $(or $(TARGET),prod)
SRV = $(if $(filter staging,$(T)),$(SERVER_STAGING),$(if $(filter prod,$(T)),$(SERVER_PROD)))
AS_ROOT := s=$$([ "$$(id -u)" -eq 0 ] || echo "sudo -n");
# Local PocketBase (make backend); its data lives in DATA_DIR like the test instance.
BACKEND_PORT    ?= 8090
# Sign-up mode of the local backend (ADR-0024); open, so the app can create accounts.
BACKEND_REGISTRATION ?= open

# Redirects the app's private data to DATA_DIR: SETDING_DATA_DIR for the
# database and PDFs, XDG_DATA_HOME for the settings (shared_preferences).
TEST_ENV := SETDING_DATA_DIR=$(DATA_DIR)/app XDG_DATA_HOME=$(DATA_DIR)/xdg

.PHONY: help setup dev start build web web-serve site site-dev deps triage upgrade upgrade-guard apk android-install android-keystore android-upload-keystore update-keygen release release-linux release-check sbom changelog reset data-dir backend check check-full release-gate rules-golden test codegen l10n coverage coverage-ratchet fuzz android-test web-test e2e perf screenshots branding examples doctor clean \
	server-target server-bundle server-image server-install server-release server-site server-status server-logs server-backup server-watch-setup server-fetch-backup server-founder-invite server-ssh

help: ## Show this help
	@echo "setDING – make targets"
	@echo
	@grep -E '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'
	@echo
	@echo "Test data: $(DATA_DIR)   (override with DATA_DIR=...)"
	@echo "Flutter:   $(FLUTTER)"

setup: ## Install dependencies, generate code and translations
	@test -x "$(FLUTTER)" || { echo "Flutter not found. Install it or set FLUTTER=/path/to/flutter"; exit 1; }
	cd $(PACKAGE) && $(DART) pub get
	cd $(ROOT)/server && $(DART) pub get
	$(ROOT)/tool/l10n.sh --forget-build-records
	cd $(APP) && $(FLUTTER) pub get
	$(MAKE) codegen l10n

dev: data-dir ## Start a test instance with hot reload (r = reload, q = quit)
	@! [ -x $(BUNDLE_DIR)/install-desktop-entry.sh ] || $(BUNDLE_DIR)/install-desktop-entry.sh --hidden --if-missing
	cd $(APP) && $(TEST_ENV) $(FLUTTER) run -d linux

start: build data-dir ## Build and start a test instance (debug build, no hot reload)
	@$(BUNDLE_DIR)/install-desktop-entry.sh --hidden --if-missing
	$(TEST_ENV) $(BUNDLE)

build: ## Build the Linux debug app
	cd $(APP) && $(FLUTTER) build linux --debug

apk: ## Build an Android release APK for manual installation (app/build/setding-<version>-<commit>.apk)
	@test -d "$(ANDROID_HOME)" || { echo "Android SDK not found. Install it or set ANDROID_HOME=/path/to/sdk"; exit 1; }
	cd $(APP) && $(FLUTTER) build apk --release
	cp $(APP)/build/app/outputs/flutter-apk/app-release.apk $(APK)
	@echo "APK: $(APK)"

android-install: ## Install the local build as "setDING Beta" (app.setding.beta) next to a release on a USB device (DEVICE=<id>)
	@test -d "$(ANDROID_HOME)" || { echo "Android SDK not found. Install it or set ANDROID_HOME=/path/to/sdk"; exit 1; }
	@$(ADB) $(if $(DEVICE),-s $(DEVICE)) get-state >/dev/null 2>&1 || { echo "No Android device connected (USB debugging on; DEVICE=<id> for several)"; exit 1; }
	cd $(APP) && SETDING_ANDROID_BETA=1 $(FLUTTER) build apk --$(BETA_MODE) --dart-define=SETDING_BUILD_COMMIT=$(BETA_COMMIT)
	$(ADB) $(if $(DEVICE),-s $(DEVICE)) install -r $(BETA_APK)
	$(ADB) $(if $(DEVICE),-s $(DEVICE)) shell monkey -p app.setding.beta -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1

android-keystore: ## Create the Android release key and store it as GitHub secrets (owner only, once)
	$(ROOT)/tool/release/android-keystore.sh $(ANDROID_KEYSTORE)

android-upload-keystore: ## Create the Google Play upload key and store it as GitHub secrets (owner only, once)
	$(ROOT)/tool/release/android-keystore.sh $(ANDROID_UPLOAD_KEYSTORE) upload

update-keygen: ## Create the key that signs the app updates and store it as a GitHub secret (owner only, once)
	$(ROOT)/tool/release/update-keygen.sh $(UPDATE_SIGNING_KEY_FILE)

release: release-linux ## Build the release packages locally (Linux; a vX.Y.Z tag builds all platforms in CI)

release-check:
	@git -C $(ROOT) diff --quiet HEAD || echo "warning: uncommitted changes are not part of the release (built from commit $(APK_COMMIT))"

release-linux: release-check ## Build the Linux release and its SBOMs in a container (app/build/setding-<version>-<commit>-linux-x64.tar.gz and .AppImage, each with .cdx.json)
	$(DOCKER) build -q --build-arg FLUTTER_VERSION=$(FLUTTER_VERSION) -t $(RELEASE_IMAGE) -f $(ROOT)/tool/release/linux.Dockerfile $(ROOT)/tool/release
	@mkdir -p $(APP)/build
	git -C $(ROOT) archive $(RELEASE_COMMIT) | $(DOCKER) run --rm -i \
		-v $(ROOT)/tool/release:/release:ro -v $(APP)/build:/out -v setding-release-pub-cache:/root/.pub-cache \
		-e HOST_UID=$$(id -u) -e HOST_GID=$$(id -g) -e BUILD_NUMBER=$(BUILD_NUMBER) -e DART_DEFINES="$(DART_DEFINES)" \
		-e COMMIT=$(RELEASE_COMMIT) \
		$(RELEASE_IMAGE) /release/build-linux.sh $(RELEASE_NAME)-linux-x64
	@echo "Linux release: $(APP)/build/$(RELEASE_NAME)-linux-x64.tar.gz and .AppImage"
	@echo "SBOMs:         $(APP)/build/$(RELEASE_NAME)-linux-x64.{tar.gz,AppImage}.cdx.json"

sbom: release-linux ## Build the Linux release with its CycloneDX SBOMs and validate them (ADR-0037)
	$(ROOT)/tool/sbom/validate.sh $(APP)/build/$(RELEASE_NAME)-linux-x64.tar.gz.cdx.json \
		$(APP)/build/$(RELEASE_NAME)-linux-x64.AppImage.cdx.json

changelog: ## Draft the CHANGELOG.md section of the next release from the commits since the last tag
	@$(ROOT)/tool/release/changelog.py draft

reset: ## Delete all data of the test instance
	rm -rf "$(DATA_DIR)"
	@echo "Test data deleted: $(DATA_DIR)"

data-dir:
	@mkdir -p "$(DATA_DIR)/app" "$(DATA_DIR)/xdg"
	@echo "Test data: $(DATA_DIR)"

backend: ## Start a local PocketBase with the schema and hooks from server/ (PB_VERSION)
	@pb=$$($(ROOT)/tool/server/fetch-pocketbase.sh $(PB_VERSION)) && \
		echo "PocketBase $(PB_VERSION): http://127.0.0.1:$(BACKEND_PORT)/_/  (data: $(DATA_DIR)/pb_data)" && \
		echo "Create a superuser: $$pb superuser upsert EMAIL PASS --dir $(DATA_DIR)/pb_data" && \
		SETDING_PUBLIC_DIR=$(APP)/build/web SETDING_REGISTRATION=$(BACKEND_REGISTRATION) \
		SETDING_INVITE_KEY=local-development-key \
		$$pb serve --dir $(DATA_DIR)/pb_data --hooksDir $(ROOT)/server/pb_hooks \
			--migrationsDir $(ROOT)/server/pb_migrations --http 127.0.0.1:$(BACKEND_PORT) \
			--publicDir $(APP)/build/web

web: ## Build the web client into app/build/web (ADR-0018)
	$(ROOT)/tool/build-web.sh

web-serve: web ## Build the web client and serve it with the local backend (make backend)
	$(MAKE) backend

site: ## Build the website and user documentation into website/dist (ADR-0030)
	$(ROOT)/tool/build-site.sh

site-dev: ## Serve the website with live reload on http://localhost:4321 (docs/development/website.md)
	cd $(ROOT)/website && npm ci --no-audit --no-fund --loglevel=error && ASTRO_TELEMETRY_DISABLED=1 npx --no-install astro dev

deps: ## Check that all external libraries are the newest versions
	$(ROOT)/tool/check-deps.sh

triage: ## List open issues and pull requests nobody has looked at yet (no label; docs/development/git-workflow.md section 2)
	cd $(ROOT) && python3 tool/triage.py

upgrade-guard: ## Stop if another session already changes dependencies (worktrees, open PRs, issues; UPGRADE_FORCE=1 overrides)
	cd $(ROOT) && python3 tool/upgrade_guard.py

upgrade: upgrade-guard ## Upgrade all external libraries within their constraints (after upgrade-guard)
	cd $(PACKAGE) && $(DART) pub upgrade
	cd $(ROOT)/server && $(DART) pub upgrade
	cd $(ROOT)/tool/sbom && $(DART) pub upgrade
	cd $(APP) && $(FLUTTER) pub upgrade
	cd $(ROOT)/website && npm update --no-audit --no-fund
	$(ROOT)/tool/check-deps.sh

check: ## The test gate: the checks (dependencies, format, analysis, l10n, tests, web build, website) of the areas the branch changes
	$(ROOT)/tool/check.sh

check-full: ## Run every check regardless of the changed files (larger changes; dependency check fatal)
	CHECK_FULL=1 $(ROOT)/tool/check.sh

release-gate: ## Before a release: every check, the Linux release build with its SBOMs, the server release test (bundle, image, update), then the web (Chrome and Firefox), end-to-end and Android integration tests, in parallel after the check (RELEASE_GATE_PARALLEL=0: one after another; docs/development/releases.md)
	MAKE="$(MAKE)" $(ROOT)/tool/release-gate.sh

rules-golden: ## Rewrite server/test/golden/rules.txt, the effective API rules and fields of the server (review the diff; server/AGENTS.md)
	cd $(ROOT)/server && SETDING_UPDATE_GOLDEN=1 $(DART) test test/rules_golden_test.dart

test: ## Run all tests
	cd $(PACKAGE) && $(DART) test
	cd $(ROOT)/server && $(DART) test
	cd $(APP) && $(FLUTTER) test

coverage: ## Measure the test coverage of the app and the ChordPro package, report only (docs/development/coverage.md)
	$(ROOT)/tool/coverage/coverage.sh

coverage-ratchet: coverage ## Measure the coverage and check the minimum of the critical areas (tool/coverage/ratchet.json)
	cd $(ROOT) && python3 tool/coverage/ratchet.py

FUZZ_ITERATIONS ?= 10000

fuzz: ## Run the fuzz tests of the ChordPro parser, the archive import, the attachment type detection and the sync convergence longer (FUZZ_ITERATIONS=<n> inputs per test, default 10000; docs/development/fuzz-tests.md)
	cd $(PACKAGE) && FUZZ_ITERATIONS=$(FUZZ_ITERATIONS) $(DART) test test/fuzz_test.dart
	cd $(APP) && FUZZ_ITERATIONS=$(FUZZ_ITERATIONS) $(FLUTTER) test test/archive_fuzz_test.dart test/attachment_storage_test.dart test/sync_convergence_test.dart

codegen: ## Regenerate the drift database code
	cd $(APP) && $(DART) run build_runner build

schema-snapshot: ## Write the schema of the current database version to app/test/schemas/ (after raising it, ADR-0084)
	cd $(APP) && WRITE_SCHEMA=1 $(FLUTTER) test test/schema_snapshots_test.dart --plain-name 'the snapshot of the current schema'

l10n: ## Regenerate the translations from the ARB files into app/lib/l10n/generated/ (run after changing them; builds do not)
	$(ROOT)/tool/l10n.sh

android-test: ## Run the Android integration tests on an own emulator, or on a USB device with DEVICE=<id> (docs/development/android-tests.md)
	$(ROOT)/tool/android-test.sh

web-test: ## Run the web integration tests in headless Chrome (or BROWSER=firefox) against a local PocketBase (docs/development/web-tests.md)
	$(ROOT)/tool/web-test.sh

e2e: ## Run the end-to-end tests: Linux desktop and web client at the same time against one local PocketBase (STORIES=…, BROWSER=firefox; docs/development/e2e-tests.md)
	$(ROOT)/tool/e2e-test.sh

perf: ## Measure performance on a USB-connected Android device (DEVICE=<id>, ONLY=<scenarios>; docs/development/performance.md)
	$(ROOT)/tool/perf.sh

screenshots: ## Render screenshots with real fonts to app/build/screenshots/ and copy those of the README and website to docs/screenshots/ (ONLY="<test name regex>": only the matching tests, for a PR; all of them in the release PR)
	rm -rf $(APP)/build/screenshots
	cd $(APP) && $(FLUTTER) test test_screenshots --dart-define=WRITE_SCREENSHOTS=true $(if $(ONLY),--name '$(ONLY)')
	@echo "Screenshots: $(APP)/build/screenshots/"
	$(ROOT)/tool/copy-screenshots.sh $(if $(ONLY),--partial)

branding: ## Regenerate the splash screens, favicon and web icons from app/branding/*.svg
	$(ROOT)/tool/branding.sh

examples: ## Rebuild the example ZIPs and song archives in docs/examples from the example files
	cd $(ROOT)/docs/examples && rm -f feature-showcase.zip && \
		python3 -c "import zipfile; z = zipfile.ZipFile('feature-showcase.zip', 'w', zipfile.ZIP_DEFLATED); [z.write(f) for f in ('feature-showcase.cho', 'stage-plan.svg')]; z.close()"
	@echo "Updated docs/examples/feature-showcase.zip"
	cd $(ROOT)/docs/examples/nord-test && rm -f ../nord-test.zip && \
		python3 -c "import glob, zipfile; z = zipfile.ZipFile('../nord-test.zip', 'w', zipfile.ZIP_DEFLATED); [z.write(f) for f in sorted(glob.glob('*.cho'))]; z.close()"
	@echo "Updated docs/examples/nord-test.zip"
	cd $(APP) && $(FLUTTER) test test/doc_examples_archive_test.dart --dart-define=WRITE_EXAMPLES=true
	@echo "Updated the song archives docs/examples/*.setDING.zip"

doctor: ## Show the state of the Flutter toolchain
	$(FLUTTER) doctor

clean: ## Remove build output (keeps test data; see 'make reset')
	cd $(APP) && $(FLUTTER) clean

server-target:
	@test -z "$(SERVER)$(SITE_SERVER)" || { echo "SERVER and SITE_SERVER were renamed: set SERVER_PROD, SERVER_STAGING and SERVER_SITE in local.mk (docs/operations/server.md)"; exit 1; }
	@case "$(T)" in prod | staging) ;; *) echo "TARGET must be prod or staging, not '$(T)'"; exit 1 ;; esac
	@test -n "$(SRV)" || { echo "Set SERVER_$(if $(filter staging,$(T)),STAGING,PROD) to the SSH target in local.mk (docs/operations/server.md)"; exit 1; }

server-install: T = $(or $(TARGET),staging)
server-install: server-target ## Install the server built from the working tree on the test server (TARGET=staging, default; TARGET=prod FORCE=1 only in an emergency)
	@test "$(T)" != prod || test "$(FORCE)" = 1 || { echo "Production gets releases only (make server-release); TARGET=prod FORCE=1 only in an emergency"; exit 1; }
	@SERVER=$(SRV) SSH="$(SSH)" $(SERVER_DEPLOY)

# A pre-release (VERSION with a suffix) goes to staging by default; production
# refuses it (ADR-0069).
server-release: T = $(or $(TARGET),$(if $(findstring -,$(VERSION)),staging,prod))
server-release: server-target ## After a release: wait for its green build, then install its published bundle (VERSION=x.y.z, default newest; TARGET=prod, default, or staging; a pre-release x.y.z-beta.n goes to staging)
	@SERVER=$(SRV) TARGET=$(T) SSH="$(SSH)" $(SERVER_RELEASE_DEPLOY) $(VERSION)

server-bundle: ## Build the server bundle setding-server-<version>-linux-<arch>.tar.gz and SHA256SUMS into build/server-dist (ARCH=amd64|arm64, WEB_DIR=<web build>; ADR-0063)
	@ARCH=$(ARCH) WEB_DIR=$(WEB_DIR) PB_VERSION=$(PB_VERSION) $(ROOT)/tool/server-dist/build-bundle.sh

server-image: ## Build the Docker image of the server from a bundle (BUNDLE=<.tar.gz>, default built now; IMAGE=<name:tag>; ADR-0063)
	@BUNDLE=$(BUNDLE) IMAGE=$(IMAGE) ARCH=$(ARCH) WEB_DIR=$(WEB_DIR) PB_VERSION=$(PB_VERSION) $(ROOT)/tool/server-dist/build-image.sh

server-site: ## Build and deploy the website to SERVER_SITE, from the working tree or the release tag (VERSION=x.y.z; ADR-0030)
	@test -z "$(SERVER)$(SITE_SERVER)" || { echo "SERVER and SITE_SERVER were renamed: set SERVER_PROD, SERVER_STAGING and SERVER_SITE in local.mk (docs/operations/server.md)"; exit 1; }
	@test -n "$(SERVER_SITE)" || { echo "Set SERVER_SITE to the website server's SSH target in local.mk"; exit 1; }
	@SERVER_SITE=$(SERVER_SITE) SSH="$(SSH)" $(SITE_DEPLOY) $(VERSION)

server-status: server-target ## Show the services, version, health, latest backups and disk of the server (TARGET=prod|staging)
	@$(SSH) $(SRV) '$(AS_ROOT) $$s systemctl --no-pager --lines=0 status setding cloudflared || true; \
		echo; echo "setDING $$(cat /opt/setding/current/VERSION)"; curl -fsS http://127.0.0.1:8090/api/health; echo; \
		echo; echo "Backups:"; $$s ls -lht $(SERVER_BACKUPS) 2>/dev/null | head -n 6 | grep . || echo "  none yet"; echo; df -h /'

server-logs: server-target ## Follow the setDING and tunnel logs of the server (Ctrl+C to stop; TARGET=prod|staging)
	$(SSH) -t $(SRV) '$(AS_ROOT) $$s journalctl -u setding -u cloudflared -n 100 -f'

server-backup: server-target ## Create a backup on the server now (TARGET=prod|staging)
	$(SSH) $(SRV) '$(AS_ROOT) $$s /usr/local/bin/setding-backup-now'

server-watch-setup: ## Set up the nightly encrypted copy of the production backup on SERVER_WATCH, e.g. the Proxmox at home and the checks that mail (KEY=<public GPG key file> MAIL=<address>)
	@test -n "$(SERVER_WATCH)" && test -n "$(SERVER_PROD)" || { echo "Set SERVER_WATCH and SERVER_PROD in local.mk (docs/operations/server.md)"; exit 1; }
	@test -s "$(KEY)" || { echo "Usage: make server-watch-setup KEY=<file with the public GPG key> MAIL=<address>"; exit 1; }
	@test -n "$(MAIL)" || { echo "Set MAIL=<address> that gets the alerts"; exit 1; }
	@tar -cf - -C $(ROOT)/tool/server/watch . | $(SSH) $(SERVER_WATCH) 'install -d $(WATCH_DIR) && tar -C $(WATCH_DIR) --no-same-owner -xf -'
	@$(SSH) $(SERVER_WATCH) 'cat >$(WATCH_DIR)/recipient.asc' <"$(KEY)"
	@$(SSH) $(SERVER_WATCH) 'bash $(WATCH_DIR)/setup.sh "$(SERVER_PROD)" $(WATCH_DIR)/recipient.asc "$(MAIL)"'

server-fetch-backup: server-target ## Copy the latest backup of the server to BACKUP_DIR (off-host copy; TARGET=prod|staging)
	@umask 077; mkdir -p "$(BACKUP_DIR)"; chmod 700 "$(BACKUP_DIR)"; \
		latest=$$($(SSH) $(SRV) '$(AS_ROOT) $$s sh -c "ls -1t $(SERVER_BACKUPS)/*.zip 2>/dev/null | head -n 1"'); \
		test -n "$$latest" || { echo "No backup on the server yet"; exit 1; }; \
		printf '%s' "$$latest" | $(SSH) $(SRV) '$(AS_ROOT) p=$$(cat); $$s cat "$$p"' >"$(BACKUP_DIR)/$(T)-$$(basename $$latest)"; \
		echo "Saved $(BACKUP_DIR)/$(T)-$$(basename $$latest)"

server-founder-invite: server-target ## Create a one-time link that founds an organization (NAME="…", ADR-0024; TARGET=prod|staging)
	@test -n "$(NAME)" || { echo 'Set NAME, e.g. make server-founder-invite NAME="Music school"'; exit 1; }
	@printf '%s' "$(NAME)" | $(SSH) $(SRV) '$(AS_ROOT) n=$$(cat); $$s /usr/local/bin/setding founder-invite "$$n" 2>&1' | \
		grep -o '{"id".*}' || { echo "Creating the founder invitation failed"; exit 1; }

server-ssh: server-target ## Open a shell on the server (TARGET=prod|staging)
	$(SSH) $(SRV)
