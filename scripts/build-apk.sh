#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build-web.sh
source scripts/env.sh
node scripts/ads.mjs
export CLEAN_CODE=${CLEAN_CODE:-$(( $(date +%s) - 1600000000 ))}
source scripts/sign.sh
(cd android && chmod +x gradlew && ./gradlew --max-workers=4 assembleLiteRelease)
apk=android/app/build/outputs/apk/lite/release/app-lite-release.apk
bash scripts/verify.sh "$apk"
mkdir -p out
cp "$apk" out/Lampa-Clean-MiBox.apk
echo "$PWD/out/Lampa-Clean-MiBox.apk"
