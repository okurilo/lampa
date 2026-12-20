#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
repo=okurilo/lampa
file=Lampa-Clean-MiBox.apk
apk=${1:-out/$file}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp "$apk" "$tmp/$file"
apksigner verify --print-certs "$tmp/$file" >"$tmp/cert"
grep -Fxq 'Signer #1 certificate SHA-256 digest: ff8f1f23ec08f0875ec42997c1677e6d235ee3fdeb33d978c5dd71d2d228f188' "$tmp/cert"
aapt dump badging "$tmp/$file" >"$tmp/info"
version=$(sed -n "1s/^package: name='io.github.okurilo.lampaclean' .*versionName='\([^']*\)'.*/\1/p" "$tmp/info")
[[ $version =~ ^[0-9.]+-clean\.[0-9]+$ ]]
tag=v$version
digest=$(sha256sum "$tmp/$file" | cut -d' ' -f1)
existing=$(gh api --paginate "repos/$repo/releases?per_page=100" --jq '.[].tag_name')
if grep -Fxq "$tag" <<<"$existing"; then
    echo "Release already exists: $tag" >&2
    exit 1
fi
printf 'Android TV · ARMv7 / ARM64\n\nSHA-256 (%s)\n\n`%s`\n' "$file" "$digest" >"$tmp/notes"
gh release create "$tag" "$tmp/$file" --repo "$repo" --draft \
    --target "$(git rev-parse HEAD)" --title "Lampa Clean $version" --notes-file "$tmp/notes"
gh api "repos/$repo/releases?per_page=100" >"$tmp/releases"
python3 - "$tmp/releases" "$tag" "$file" "$digest" <<'PY'
import json,sys
path,tag,name,digest=sys.argv[1:]
release, = [r for r in json.load(open(path)) if r['tag_name']==tag]
asset, = release['assets']
assert release['draft'] and asset['name']==name and asset['state']=='uploaded'
assert asset['digest']=='sha256:'+digest
print('Verified draft',release['id'],release['html_url'])
PY
