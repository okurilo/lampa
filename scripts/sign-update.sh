#!/usr/bin/env bash
set +x
set -euo pipefail
umask 077
source "$(dirname "$0")/env.sh"
: "${KEYSTORE_BASE64:?Missing signing key}" "${KEYSTORE_PASSWORD:?Missing password}"
expected=ff8f1f23ec08f0875ec42997c1677e6d235ee3fdeb33d978c5dd71d2d228f188
apk=${1:-out/Lampa-Clean-MiBox.apk}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
printf %s "$KEYSTORE_BASE64" | base64 --decode >"$work/key"
unset KEYSTORE_BASE64
actual=$(keytool -exportcert -alias clean -keystore "$work/key" -storepass:env KEYSTORE_PASSWORD | sha256sum)
[[ ${actual%% *} == "$expected" ]] || { echo "Wrong signing certificate" >&2; exit 1; }
aapt dump badging "$apk" >"$work/info"
grep -q "^package: name='io.github.okurilo.lampaclean'" "$work/info"
code=$(sed -n "1s/.*versionCode='\([0-9]*\)'.*/\1/p" "$work/info")
[[ $code =~ ^[0-9]+$ && $code -gt 197709272 ]] || { echo "Increase versionCode" >&2; exit 1; }
apksigner sign --ks "$work/key" --ks-key-alias clean --ks-pass env:KEYSTORE_PASSWORD \
    --key-pass env:KEYSTORE_PASSWORD --v4-signing-enabled false --out "$work/update.apk" "$apk"
unset KEYSTORE_PASSWORD
apksigner verify --print-certs "$work/update.apk" >"$work/cert"
grep -Fx "Signer #1 certificate SHA-256 digest: $expected" "$work/cert"
zipalign -c 4 "$work/update.apk"
mv "$work/update.apk" "$apk"
echo "Verified update versionCode=$code"
