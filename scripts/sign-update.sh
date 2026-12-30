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
fail() { echo "::error::$1" >&2; exit 1; }
# Both the original Base64 and the generated hexadecimal password are whitespace-free.
KEYSTORE_PASSWORD=$(printf %s "$KEYSTORE_PASSWORD" | LC_ALL=C tr -d '[:space:]')
export KEYSTORE_PASSWORD
[[ $KEYSTORE_PASSWORD =~ ^[0-9a-f]{48}$ ]] ||
    fail "KEYSTORE_PASSWORD has the wrong format for this signing key. Replace it."
echo "Password format validated (unlock not yet checked)"
printf %s "$KEYSTORE_BASE64" | LC_ALL=C tr -d '[:space:]' | base64 --decode >"$work/key" ||
    fail "KEYSTORE_BASE64 is not valid Base64. Copy only the complete value."
unset KEYSTORE_BASE64
[[ $(wc -c <"$work/key") == 3414 ]] ||
    fail "KEYSTORE_BASE64 does not contain the complete original keystore. Replace it."
if ! keytool -exportcert -alias clean -keystore "$work/key" -storepass:env KEYSTORE_PASSWORD \
    >"$work/cert.der" 2>"$work/error"; then
    fail "Cannot open keystore with KEYSTORE_PASSWORD or find alias clean. Check both secrets."
fi
actual=$(sha256sum "$work/cert.der")
[[ ${actual%% *} == "$expected" ]] || fail "Wrong signing certificate"
echo "Verified original certificate $expected"
if [[ $apk == --check-key ]]; then exit 0; fi
aapt dump badging "$apk" >"$work/info"
grep -q "^package: name='io.github.okurilo.lampaclean'" "$work/info" || fail 'Wrong package ID'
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
