#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/tools.sh
source scripts/env.sh
checkout(){
    local dir=$1 repo=$2 sha=$3
    if [[ ! -e $dir ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "https://github.com/$repo.git"
        git -C "$dir" fetch --depth 1 origin "$sha"
        git -C "$dir" checkout -q --detach FETCH_HEAD
    fi
    [[ $(git -C "$dir" rev-parse HEAD) == "$sha" ]] || { echo "Wrong base $dir"; exit 1; }
    if git -C "$dir" apply --reverse --check "$ROOT/patches/$dir.patch" 2>/dev/null; then return; fi
    git -C "$dir" apply --check "$ROOT/patches/$dir.patch"
    git -C "$dir" apply "$ROOT/patches/$dir.patch"
}
checkout android lampa-app/LAMPA "$ANDROID_SHA"
checkout frontend yumata/lampa-source "$FRONTEND_SHA"
unzip -tq android/app/libs/xwalk_shared*.aar
if [[ ! -f frontend/package-lock.json ]]; then cp package-lock.json frontend/; fi
cmp package-lock.json frontend/package-lock.json
if [[ ! -x frontend/node_modules/.bin/gulp ]]; then
    (cd frontend && npm ci --no-audit --no-fund --ignore-scripts)
fi
if [[ ! -f .cache/debug-$ANDROID_SHA ]]; then
    if [[ ! -d .cache/base ]]; then git clone -q android .cache/base; fi
    (cd .cache/base && chmod +x gradlew && ./gradlew --max-workers=4 assembleLiteDebug) | tee .cache/baseline.log
    touch ".cache/debug-$ANDROID_SHA"
fi
