#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .cache
exec 9>.cache/web.lock
flock 9
bash scripts/setup.sh
source scripts/env.sh
cd frontend
rm -rf -- dest build/github/lampa
node_modules/.bin/gulp clean
cd build/github/lampa
for path in index.html app.min.js css/app.css vender/jquery/jquery.js vender/hls/hls.js lang/ru.js LICENSE; do test -s "$path"; done
grep -q "Clean ${FRONTEND_SHA:0:12}" app.min.js
