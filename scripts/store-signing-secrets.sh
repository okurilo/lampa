#!/usr/bin/env bash
# Run in the owner's terminal. Never log the token, password or key.
set +x
set -euo pipefail
source "$(dirname "$0")/env.sh"
repo=okurilo/lampa
key="$HOME/.lampa-clean/test.jks"
password="$HOME/.lampa-clean/password"
expected=ff8f1f23ec08f0875ec42997c1677e6d235ee3fdeb33d978c5dd71d2d228f188
actual=$(keytool -exportcert -alias clean -keystore "$key" -storepass:file "$password" | sha256sum)
[[ ${actual%% *} == "$expected" ]] || { echo "Wrong signing key" >&2; exit 1; }
unset GH_DEBUG DEBUG
export GH_HOST=github.com
if [[ ${1:-} == --prompt ]]; then
    read -rs -p "GitHub token (okurilo/lampa Secrets write): " GH_TOKEN </dev/tty
    printf '\n'
    export GH_TOKEN="${GH_TOKEN:?No token supplied}"
fi
names=$(gh api "repos/$repo/actions/secrets?per_page=100" --paginate --jq '.secrets[].name')
if grep -qxE 'KEYSTORE_BASE64|KEYSTORE_PASSWORD' <<<"$names"; then
    echo "Existing signing secrets found. Refusing to overwrite." >&2
    exit 1
fi
gh api repos/$repo/actions/secrets/public-key --silent
base64 -w0 "$key" | gh secret set KEYSTORE_BASE64 -R "$repo"
printf '%s' "$(cat "$password")" | gh secret set KEYSTORE_PASSWORD -R "$repo"
for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD; do
    gh api "repos/$repo/actions/secrets/$name" --jq .name
done
