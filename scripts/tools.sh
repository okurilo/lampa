set -euo pipefail
source "$(dirname "$0")/env.sh"
mkdir -p .cache
cd .cache
fetch(){
    local url=$1 file=${1##*/} hash=$2
    if [[ ! -s $file ]]; then
        curl --retry 3 -fsSL "$url" -o "$file.part"
        mv "$file.part" "$file"
    fi
    echo "$hash  $file" | sha256sum -c -
}
if ! javac -version 2>&1 | grep -q '^javac 17\.'; then
    file=OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz
    fetch "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/$file" 0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4
    mkdir -p jdk
    tar xf "$file" -C jdk --strip-components=1
fi
sdk=${ANDROID_HOME:-$PWD/sdk}
if [[ ! -s $sdk/licenses/android-sdk-license && ${ACCEPT_ANDROID_SDK_LICENSE:-} != yes ]]; then
    echo 'Android SDK license required https://developer.android.com/studio/terms' >&2
    exit 1
fi
mkdir -p "$sdk/licenses"
if [[ ! -s $sdk/licenses/android-sdk-license ]]; then
    echo 24333f8a63b6825ea9c5514f83c2829b004d1fee >"$sdk/licenses/android-sdk-license"
fi
install_sdk(){
    [[ ! -d $sdk/$1 ]] || return 0
    fetch "https://dl.google.com/android/repository/$2.zip" "$3"
    local tmp=$(mktemp -d)
    unzip -q "$2.zip" -d "$tmp"
    mkdir -p "$(dirname "$sdk/$1")"
    mv "$tmp"/* "$sdk/$1"
    rmdir "$tmp"
}
install_sdk cmdline-tools/12.0 commandlinetools-linux-11076708_latest 2d2d50857e4eb553af5a6dc3ad507a17adf43d115264b1afc116f95c92e5e258
install_sdk platforms/android-34 platform-34-ext7_r03 16fdb74c55e59ae3ef52def135aec713508467bd56d7dabcd8c9be31fa8b20f3
install_sdk build-tools/34.0.0 build-tools_r34-linux e858c4b60069d0431051b225d384413b1643e1289b00a4825aed347f25bd510f
install_sdk build-tools/30.0.3 build-tools_r30.0.3-linux 24593500aa95d2f99fb4f10658aae7e65cb519be6cd33fa164f15f27f3c4a2d6
install_sdk platform-tools platform-tools_r37.0.3-linux 214548146cadb2ca3508143d8a1d4be4c59de5bb837253e3ede89ed74cf450d1
