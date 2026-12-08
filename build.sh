#!/usr/bin/env bash
# SPDX-License-Identifier: LGPL-2.1-or-later
set -euo pipefail

# Use a fresh directory on each run so a failed build cannot contaminate the next.
out=$(mktemp -d "${1:-.}/wu2g-build.XXXXXXXX")
out=$(realpath "$out")
fetch() {
    local name=$1 url=$2 checksum=$3
    curl --fail --silent --show-error --location --output "$out/$name" "$url"
    (cd "$out" && printf '%s  %s\n' "$checksum" "$name" | sha256sum --check --status)
}

fork=6e8724c994f73b77b2561bb4fe7b4501aa52c6df
reference=782098cd8bfa11ee6ae37335e8b2c87e48bbf628
fetch library.tar.gz "https://codeload.github.com/vojtapl/libfprint/tar.gz/$fork" \
    97bd1e55cc73f48819e7256896f84767b1a7a1e663c675256e5651cbb9e82edf
fetch daemon.tar.gz 'https://gitlab.freedesktop.org/libfprint/fprintd/-/archive/v1.94.5/fprintd-v1.94.5.tar.gz' \
    a026ef34c31b25975275cc29a5e4eba2b54524769672095a5228098a08acd82c
fetch persistent-data.patch "https://raw.githubusercontent.com/d-maggipinto/dynabook-l50g-fingerprint-linux/$reference/patches/0003-fprintd-load-store-persistent-data-0600.patch" \
    e96aa3962a06bd1d791873ae187aa8f15836aabc1928c3eaffdfb454500ef21c

cd "$out"
mkdir library daemon
tar -xf library.tar.gz --strip-components=1 -C library
tar -xf daemon.tar.gz --strip-components=1 -C daemon
patch --batch --fuzz=0 -p1 -d daemon -i "$out/persistent-data.patch"

prefix=/opt/wu2g-fingerprint
meson setup library-build library --prefix="$prefix" --libdir=lib --buildtype=release \
    -Ddrivers=synatlsmoc -Ddoc=false -Dintrospection=false -Dinstalled-tests=false
meson compile -C library-build
export PKG_CONFIG_PATH="$out/library-build/meson-uninstalled${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
meson setup daemon-build daemon --prefix="$prefix" --libdir=lib --buildtype=release \
    -Dpam=false -Dman=false
meson compile -C daemon-build
meson install --destdir "$out/stage" -C daemon-build --no-rebuild

# Only two artifacts are required by the systemd service. Avoid installing distro-owned files.
mkdir "$out/runtime"
install -m755 "$out/stage$prefix/libexec/fprintd" "$out/runtime/fprintd"
install -m755 "$out/library-build/libfprint/libfprint-2.so.2.0.0" "$out/runtime/libfprint-2.so.2"
for file in "$out/runtime/"*; do
    dynamic=$(readelf -d "$file")
    if grep -Eq '\((RPATH|RUNPATH)\)' <<< "$dynamic"; then
        echo "Unexpected library search path in $file" >&2
        exit 1
    fi
done
printf 'Built isolated runtime in %s/runtime\n' "$out"
