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
if [[ ${1:-} == --manual ]]; then
    # Owner interaction only. Keep values out of redirected output and scrollback.
    [[ -t 0 && -t 1 && -z ${CI:-} && ${TERM:-dumb} != dumb ]] || {
        echo "Use a private interactive terminal." >&2
        exit 1
    }
    printf '%s\n' 'Откройте https://github.com/okurilo/lampa/settings/secrets/actions' \
        'Для каждого значения нажмите New repository secret.' \
        'Секрет будет виден на экране. Отключите запись и демонстрацию экрана.' \
        'Копируйте только значение, без имени. Очистите буфер обмена после вставки.'
    read -r -p 'Показать секреты по одному? Введите YES для продолжения: ' confirm
    [[ $confirm == YES ]] || exit 1
    clear_view() { printf '\033[2J\033[H\033[?1049l' >/dev/tty; }
    trap clear_view EXIT
    trap 'exit 1' INT TERM HUP
    printf '\033[?1049h' >/dev/tty
    for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD; do
        printf '\033[2J\033[H%s\n\n' "$name" >/dev/tty
        if [[ $name == KEYSTORE_BASE64 ]]; then
            base64 -w0 "$key" >/dev/tty
        else
            cat "$password" >/dev/tty
        fi
        printf '\n\nНажмите Enter после сохранения в GitHub, чтобы скрыть значение.\n' >/dev/tty
        read -r </dev/tty
    done
    exit 0
fi
if [[ ${1:-} == --prompt ]]; then
    if GH_TOKEN=placeholder-not-a-credential gh api user --silent >/dev/null 2>&1; then
        echo 'Среда подставляет авторизацию интеграции. Используйте --manual без токена.' >&2
        exit 1
    fi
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
