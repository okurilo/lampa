set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT=$PWD
source upstream.lock
if [[ -x $ROOT/.cache/jdk/bin/java ]]; then export JAVA_HOME=$ROOT/.cache/jdk; fi
if [[ -d $ROOT/.cache/sdk ]]; then export ANDROID_HOME=$ROOT/.cache/sdk; fi
export PATH="${JAVA_HOME:-}/bin:${ANDROID_HOME:-}/build-tools/34.0.0:${ANDROID_HOME:-}/platform-tools:${ANDROID_HOME:-}/cmdline-tools/12.0/bin:$PATH"
