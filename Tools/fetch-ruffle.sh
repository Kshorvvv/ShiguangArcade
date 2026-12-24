#!/bin/bash
# Fetch npm archives without executing npm lifecycle scripts. Verify cached copies, too.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Vendor
partial=
trap 'if [[ -n "$partial" ]]; then rm -f "$partial"; fi' EXIT

fetch() {
    local version=$1 expected=$2 file target
    file="Vendor/ruffle-rs-ruffle-$version.tgz"
    target="$file"
    if [[ ! -f "$file" ]]; then
        partial=$(mktemp "$file.XXXXXX")
        target="$partial"
        echo "Downloading Ruffle $version from npm..."
        curl --fail --silent --show-error --proto '=https' --retry 2 \
            --connect-timeout 15 --speed-limit 1024 --speed-time 45 --max-time 900 --output "$target" \
            "https://registry.npmjs.org/@ruffle-rs/ruffle/-/ruffle-$version.tgz"
    fi
    if ! printf '%s  %s\n' "$expected" "$target" | shasum -a 256 --check --status -; then
        echo "SHA-256 mismatch for $file. Check the archive before retrying." >&2
        exit 1
    fi
    if [[ -n "$partial" ]]; then
        mv "$partial" "$file"
        partial=
    fi
    echo "Ruffle $version verified."
}
fetch 0.8.0 33e36db218a69723bf9263ccaddcabf2a8cf59d4634e28fa89a60d6969357363
fetch 0.7.0 612791b6cf942869f738be00b8d22e709dbc8d0e415b31e08341cff441101c9a
