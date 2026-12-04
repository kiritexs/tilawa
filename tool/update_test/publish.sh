#!/usr/bin/env bash
# Puts a test release on the local update server (tool/update_test/root),
# as a published GitHub release would be: the files, a release.json signed
# with a test key, and the release list.
#   bash tool/update_test/publish.sh <version> <target>=<file> [...]
# e.g.
#   bash tool/update_test/publish.sh 1.1.1 \
#     linux-x64=installer/Output/tilawa-1.1.1-linux-x64.tar.gz
# Environment:
#   TEST_KEY       the signing key (default ~/tilawa-update-test/main.key);
#                  its passphrase is asked for, or read from
#                  APP_SELF_UPDATE_KEY_PASSPHRASE
#   SERVE_INSTEAD  a file to serve under the (first) file's name after
#                  signing: the "swapped file" test
set -euo pipefail
cd "$(dirname "$0")/../.."
if [ $# -lt 2 ]; then
  sed -n '2,15p' "$0"
  exit 1
fi
version="$1"
shift
key="${TEST_KEY:-$HOME/tilawa-update-test/main.key}"
root="tool/update_test/root"
tag="v$version"
dir="$root/files/$tag"
rm -rf "$dir"
mkdir -p "$dir"

args=()
names=()
for pair in "$@"; do
  target="${pair%%=*}"
  file="${pair#*=}"
  cp "$file" "$dir/"
  names+=("$(basename "$file")")
  args+=(--file "$target=$file")
done

dart run app_self_update:sign sign --key "$key" --app tilawa \
  --version "$version" --manifest "$dir/release.json" "${args[@]}"
names+=(release.json)

if [ -n "${SERVE_INSTEAD:-}" ]; then
  cp "$SERVE_INSTEAD" "$dir/${names[0]}"
  echo "serving $SERVE_INSTEAD as ${names[0]}"
fi

base="https://github.com/kiritexs/tilawa/releases"
assets=""
for name in "${names[@]}"; do
  [ -z "$assets" ] || assets="$assets,"
  size="$(wc -c < "$dir/$name" | tr -d ' ')"
  assets="$assets{\"name\":\"$name\",\"browser_download_url\":\"$base/download/$tag/$name\",\"size\":$size}"
done
printf '[{"tag_name":"%s","draft":false,"prerelease":false,"html_url":"%s/tag/%s","body":"Test release %s.","assets":[%s]}]\n' \
  "$tag" "$base" "$tag" "$version" "$assets" > "$root/releases.json"
echo "published $tag: ${names[*]}"
