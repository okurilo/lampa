#!/usr/bin/env bash
# Run only on a fresh CI emulator
set -euo pipefail
[[ $(adb shell getprop ro.kernel.qemu | tr -d '\r') == 1 ]]
pkg=io.github.okurilo.lampaclean
adb install -r out/Lampa-Clean-MiBox.apk
adb logcat -c
adb shell am start -W -S -n "$pkg/top.rootu.lampa.MainActivity"
pid=$(adb shell pidof "$pkg" | tr -d '\r')
[[ $pid =~ ^[0-9]+$ ]]
echo "Cold start PID $pid"
for attempt in {1..45}; do
    if adb logcat -d --pid="$pid" | grep -F 'LAMPA onLoadFinished https://appassets.androidplatform.net/assets/lampa/index.html' >/dev/null; then break; fi
    sleep 2
done
adb logcat -d --pid="$pid" | grep -F 'LAMPA onLoadFinished https://appassets.androidplatform.net/assets/lampa/index.html' >/dev/null
for key in DPAD_LEFT DPAD_DOWN DPAD_CENTER BACK; do adb shell input keyevent "$key"; done
# The TV image can log failures from unrelated system services.
adb logcat -d --pid="$pid" >.cache/tv-process.log
adb logcat -d >.cache/tv-device.log
if grep -Fq 'FATAL EXCEPTION' .cache/tv-process.log ||
   grep -Fq "ANR in $pkg" .cache/tv-device.log ||
   grep -Fq "Process: $pkg, PID:" .cache/tv-device.log; then
    echo "Lampa Clean crash or ANR detected"
    grep -E 'AndroidRuntime.*at top[.]rootu[.]lampa' .cache/tv-process.log | head -15 || true
    exit 1
fi
[[ $(adb shell pidof "$pkg" | tr -d '\r') == "$pid" ]]
echo "Local page loaded, process survived remote input"
adb install -r out/Lampa-Clean-MiBox.apk
