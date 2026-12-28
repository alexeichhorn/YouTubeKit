#!/bin/bash
# Refresh the three bundled files from published artifacts, without a local JS build.
# For an update, review the new EJS release and its package.json dependency versions.
# Update each URL and SHA-256 together from independently verified files. Review the
# resulting resource diff and run the package tests before committing it.
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
resources="$script_dir/../Sources/YouTubeKit/Resources"
stage=$(mktemp -d "$script_dir/.resources.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT

files=()
fetch() {
    local name=$1 url=$2 digest=$3 actual
    printf 'Downloading %s\n' "$name"
    curl -q --fail --silent --show-error --location \
        --proto '=https' --proto-redir '=https' --max-time 60 \
        --output "$stage/$name" "$url"

    actual=$(shasum -a 256 < "$stage/$name")
    if [[ ${actual%% *} != "$digest" ]]; then
        printf 'SHA-256 mismatch for %s\n' "$name" >&2
        exit 1
    fi
    files+=("$stage/$name")
}

fetch yt_ejs_helper.js \
    'https://github.com/yt-dlp/ejs/releases/download/0.9.0/yt.solver.core.js' \
    'e95781a62ab6b5932ceac708365c9a918f2640ac133855b8aa7242d50d5072a4'
fetch meriyah.umd.js \
    'https://cdn.jsdelivr.net/npm/meriyah@7.4.2/dist/meriyah.umd.js' \
    'a530904d780ba384b9a1a6c1fb9ff96fd08e87cdd6543a436a50542a9e2f5255'
fetch astring.umd.js \
    'https://unpkg.com/astring@1.9.0/dist/astring.min.js' \
    '0c479b5d1ad846bdf05cc9a0f1a6c746e7b342f33a125759b51b9004628098a7'

# Leave the entire existing bundle untouched on any download or checksum failure.
mv "${files[@]}" "$resources/"
printf 'Updated verified resources in %s\n' "$resources"
