#!/usr/bin/env bash
# Run only on a fresh CI emulator
set -euo pipefail
[[ $(adb shell getprop ro.kernel.qemu | tr -d '\r') == 1 ]]
pkg=io.github.okurilo.lampaclean
adb install -r out/Lampa-Clean-MiBox.apk
adb logcat -c
adb shell am start -W -S -n "$pkg/top.rootu.lampa.MainActivity"
for attempt in {1..45}; do
    if adb logcat -d | grep -F 'LAMPA onLoadFinished https://appassets.androidplatform.net/assets/lampa/index.html' >/dev/null; then break; fi
    sleep 2
done
adb logcat -d | grep -F 'LAMPA onLoadFinished https://appassets.androidplatform.net/assets/lampa/index.html' >/dev/null
for key in DPAD_LEFT DPAD_DOWN DPAD_CENTER BACK; do adb shell input keyevent "$key"; done
adb shell pidof "$pkg"
if adb logcat -d | grep -E "ANR in $pkg|FATAL EXCEPTION" >/dev/null; then exit 1; fi
adb install -r out/Lampa-Clean-MiBox.apk
