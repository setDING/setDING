# Build environment for the Linux release (make release-linux, ADR-0019).
#
# Debian bookworm (buildpack-deps: git, curl, xz, unzip, python3) with Flutter
# at FLUTTER_VERSION, plus the toolchain and libraries `flutter build linux`
# needs. Debian's glibc targets the x86-64 baseline, so the release runs on any
# x86-64 CPU, independent of the distribution and CPU of the machine that runs
# make. Built locally on demand, tagged with the Flutter version; Docker
# rebuilds it when this file or FLUTTER_VERSION changes.
# The base image is pinned by digest (#1761): a release is built from a known
# image, not from whatever the tag points to that day. Renovate raises the
# digest (ADR-0071). It comes from Amazon's copy of the Docker Official
# Images: Docker Hub refused the GitHub runners during a release (#1832).
FROM public.ecr.aws/docker/library/buildpack-deps:bookworm@sha256:a6dc188ea7bceef80df11e8a750580c5cc9f4a9a05fa343365b26d8b48109eb3

ARG FLUTTER_VERSION

# Runners with user namespace remapping cannot chown extracted files.
ENV TAR_OPTIONS=--no-same-owner \
    FLUTTER_ROOT=/opt/flutter \
    PATH=/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH

RUN test -n "$FLUTTER_VERSION" \
 && git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" \
      https://github.com/flutter/flutter.git /opt/flutter \
 && git config --system --add safe.directory '*' \
 && flutter config --no-analytics --no-cli-animations \
 && dart --disable-analytics \
 && flutter precache --no-android --no-ios --no-web --linux \
 && flutter --version

RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
      cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev liblzma-dev binutils \
 && rm -rf /var/lib/apt/lists/*

# clang 19 from Debian bookworm instead of its default clang 14, which cannot
# compile the C++20 of native build hooks such as flutter_zxing's zxing-cpp
# (ranges over libstdc++ 12, captured structured bindings; #1133). Only the
# compiler is newer: the bundle still links against bookworm's glibc and
# libstdc++, so the baseline of ADR-0019 stays. Flutter and the build hooks
# find the toolchain through `clang`/`clang++` on the PATH.
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends clang-19 lld-19 llvm-19 \
 && rm -rf /var/lib/apt/lists/* \
 && for tool in clang clang++ ld.lld llvm-ar llvm-nm llvm-strip; do \
      ln -sf "/usr/lib/llvm-19/bin/$tool" "/usr/bin/$tool"; \
    done \
 && clang++ --version | grep -q 'version 19\.'

# AppImage tooling (ADR-0038), pinned by version and checksum: appimagetool
# (MIT) and the type-2 runtime (MIT; contains libfuse, LGPL-2.1, statically)
# that becomes the start of every AppImage. appimagetool is an AppImage itself;
# extracted, so it runs without FUSE inside the container.
# Pinned: appimagetool 1.9.1, type2-runtime 20251108 (newest releases).
ARG APPIMAGETOOL_VERSION=1.9.1
ARG APPIMAGETOOL_SHA256=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
ARG APPIMAGE_RUNTIME_VERSION=20251108
ARG APPIMAGE_RUNTIME_SHA256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends curl ca-certificates file \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /opt/appimage \
 && cd /opt/appimage \
 && curl -fsSL -o appimagetool.AppImage \
      "https://github.com/AppImage/appimagetool/releases/download/${APPIMAGETOOL_VERSION}/appimagetool-x86_64.AppImage" \
 && echo "${APPIMAGETOOL_SHA256}  appimagetool.AppImage" | sha256sum -c - \
 && curl -fsSL -o runtime-x86_64 \
      "https://github.com/AppImage/type2-runtime/releases/download/${APPIMAGE_RUNTIME_VERSION}/runtime-x86_64" \
 && echo "${APPIMAGE_RUNTIME_SHA256}  runtime-x86_64" | sha256sum -c - \
 && curl -fsSL -o runtime-LICENSE \
      "https://raw.githubusercontent.com/AppImage/type2-runtime/${APPIMAGE_RUNTIME_VERSION}/LICENSE" \
 && chmod +x appimagetool.AppImage \
 && ./appimagetool.AppImage --appimage-extract >/dev/null \
 && mv squashfs-root appimagetool \
 && rm appimagetool.AppImage

# Recorded in the AppImage SBOM (ADR-0037).
ENV APPIMAGE_RUNTIME_VERSION=${APPIMAGE_RUNTIME_VERSION}
