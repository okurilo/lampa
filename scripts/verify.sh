#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
apk=${1:-out/Lampa-Clean-MiBox.apk}
apksigner verify --verbose --print-certs "$apk"
zipalign -c 4 "$apk"
aapt dump badging "$apk" >.cache/badging
grep "^package: name='io.github.okurilo.lampaclean'" .cache/badging
grep "^sdkVersion:'21'" .cache/badging
grep "^leanback-launchable-activity:" .cache/badging
grep '^native-code:' .cache/badging
python3 - "$apk" <<'PY'
import sys, zipfile, hashlib, re, subprocess
from pathlib import Path
import xml.etree.ElementTree as ET
apk=sys.argv[1]
z=zipfile.ZipFile(apk)
assert z.testzip() is None
assert not any('/vender/vast/' in n for n in z.namelist())
a='{http://schemas.android.com/apk/res/android}'
manifest=ET.parse('android/app/build/intermediates/merged_manifests/liteRelease/AndroidManifest.xml')
auth=[p.get(a+'authorities') for p in manifest.iter('provider')]
print(auth)
assert len(auth)==len(set(auth)) and all(x.startswith('io.github.okurilo.lampaclean.') for x in auth)
assert any(f.get(a+'name')=='android.hardware.touchscreen' and f.get(a+'required')=='false' for f in manifest.iter('uses-feature'))
dump=subprocess.check_output(['aapt','dump','xmltree',apk,'AndroidManifest.xml'],text=True)
assert all(x in dump for x in auth) and 'android:debuggable' not in dump
assert 'permission.AD_ID' not in dump and 'REQUEST_INSTALL_PACKAGES' not in dump
for abi in ['armeabi-v7a','arm64-v8a']:
    assert 'lib/'+abi+'/libconscrypt_jni.so' in z.namelist()
base='assets/lampa/'
js=z.read(base+'app.min.js')
assert js==Path('frontend/build/github/lampa/app.min.js').read_bytes()
print('JS SHA256',hashlib.sha256(js).hexdigest())
html=z.read(base+'index.html').decode()
for item in re.findall(r'(?:href|src)="([^"]+)"',html):
    assert z.read(base+item.removeprefix('./').split('?')[0])
for folder in ['fonts','img','lang','vender']:
    assert any(n.startswith(base+folder+'/') for n in z.namelist())
PY
node scripts/ads.mjs
sha256sum "$apk"
