set -eu
if [[ -z ${KEYSTORE_FILE:-} ]]; then
    d="$HOME/.lampa-clean"
    mkdir -p -m 700 "$d"
    export KEYSTORE_FILE="$d/test.jks" RELEASE_SIGN_KEY_ALIAS=clean
    if [[ ! -e $d/password ]]; then (umask 077; openssl rand -hex 24 >"$d/password"); fi
    export KEYSTORE_PASSWORD="$(cat "$d/password")"
    export RELEASE_SIGN_KEY_PASSWORD="$KEYSTORE_PASSWORD"
    if [[ ! -e $KEYSTORE_FILE ]]; then
        keytool -genkeypair -alias clean -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Lampa Clean Test' -keystore "$KEYSTORE_FILE" -storepass:env KEYSTORE_PASSWORD -keypass:env RELEASE_SIGN_KEY_PASSWORD
    fi
fi
