#!/usr/bin/env bash
# Downloads the Georgia extract from Geofabrik into build/ and checks its md5.
# Called by the extract-1/2/3 jobs in .github/workflows/build.yml.
# Writes build/extract/{georgia-latest.osm.pbf,georgia-latest.osm.pbf.md5,url.txt}
set -euo pipefail
: "${PBF_URL:?}"
out=build/extract
mkdir -p "$out"
get() { curl -fsSL --connect-timeout 30 --retry 5 --retry-delay 20 --retry-all-errors "$@"; }

# 'latest' redirects to a dated file. Resolve it once, then fetch the
# file and its .md5 from the same dated URL so they always match.
url=$(get -I -o /dev/null -w '%{url_effective}' "$PBF_URL")
# Geofabrik's redirect may land on http:// (Dec 2026); always fetch over https.
url="${url/#http:\/\//https://}"
if ! [[ "$url" =~ ^https://download\.geofabrik\.de/europe/(georgia/)?georgia-[0-9]{6}\.osm\.pbf$ ]]; then
  echo "::error::unexpected extract URL '$url'"; exit 1
fi
echo "extract: $url"
get -o "$out/georgia-latest.osm.pbf" "$url"
get -o "$out/georgia-latest.osm.pbf.md5" "$url.md5"
expected=$(cut -d' ' -f1 "$out/georgia-latest.osm.pbf.md5")
actual=$(md5sum "$out/georgia-latest.osm.pbf" | cut -d' ' -f1)
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
  echo "::error::md5 mismatch: expected '$expected', got '$actual'"; exit 1
fi
printf '%s\n' "$url" > "$out/url.txt"
echo "md5 ok, $(wc -c < "$out/georgia-latest.osm.pbf") bytes"
