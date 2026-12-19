"""Offline smoke with intercepted network and a generated movie."""
import os, re, subprocess, tempfile
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright

root = Path('frontend/build/github/lampa').resolve()
base = 'https://appassets.androidplatform.net/assets/lampa/'
requests, errors = [], []

def serve(route):
    url = route.request.url
    requests.append(url.split('?')[0])
    if url.startswith(base):
        file = (root / urlsplit(url[len(base):]).path).resolve()
        if root in file.parents and file.is_file():
            return route.fulfill(path=file)
        if url.startswith(base+'demo.') and file.name in ('demo.m3u8','demo.ts'):
            return route.fulfill(path=demo.with_suffix(file.suffix),
                                 content_type='video/mp2t' if file.suffix=='.ts' else 'application/vnd.apple.mpegurl')
        if url.startswith(base+'demo.mp4'):
            return route.fulfill(path=demo, content_type='video/mp4')
    route.abort()

with tempfile.TemporaryDirectory() as tmp, sync_playwright() as pw:
    demo = Path(tmp)/'demo.mp4'
    subprocess.run(['ffmpeg','-loglevel','error','-f','lavfi','-i','testsrc2=size=160x90:rate=5',
                    '-t','90','-c:v','libx264','-preset','ultrafast','-movflags','+faststart',str(demo)],check=True)
    subprocess.run(['ffmpeg','-loglevel','error','-i',str(demo),'-c','copy','-f','hls','-hls_flags','single_file',
                    '-hls_time','100',str(demo.with_suffix('.m3u8'))],check=True)
    browser = pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),
                                   args=['--autoplay-policy=no-user-gesture-required'])
    p = browser.new_page()
    p.route('**/*',serve)
    p.on('pageerror',lambda e: errors.append(str(e)))
    p.on('console',lambda m:print(m.text[:80]) if 'LoadingProgress' in m.text else None)
    p.clock.install()
    p.goto(base+'index.html',timeout=90000)
    p.wait_for_function("window.appready && window.show_app", timeout=90000)
    p.locator(".welcome").wait_for(state="hidden",timeout=12000)
    assert p.evaluate('window.LAMPA_CLEAN') == 'Clean a5dec775fc67'
    p.evaluate("Lampa.Controller.toggle('settings')")
    p.wait_for_function("document.body.classList.contains('settings--open') && document.body.innerText.includes('TorrServer')")
    print('Local UI, Russian settings OK')
    p.evaluate("""() => {
        Lampa.Controller.back()
        window.events = []
        for (const name of ['start','ready']) Lampa.Player.listener.follow(name,()=>events.push(name))
    }""")
    ad = 'https://ads.invalid/test'
    for i, data in enumerate([{}, {'vast_url':ad}, {'vast_banner':ad},
                              {'vast_url':ad,'vast_banner':ad}, {'vast_url':'','vast_banner':''}, {}]):
        data.update(url=base+'demo.mp4?episode='+str(i),title='Demo '+str(i),episode=i+1)
        p.evaluate("""data => {
            window.lampa_settings.developer.ads = data.episode > 2
            window.events.length = 0
            Lampa.Player.runas('inner')
            Lampa.Player.play(data)
        }""", data)
        assert p.evaluate('events') == ['start','ready'], p.evaluate('events')
        p.wait_for_function('[...document.querySelectorAll("video")].some(v=>v.currentTime>0)',timeout=15000)
        if data.get('vast_banner'):
            p.clock.fast_forward(75000)
        assert p.evaluate('events') == ['start','ready']
        assert not p.locator('.ad-video-block,.ad-banner').count()
        p.evaluate('Lampa.Player.close()')
        print('MP4 episode',i+1,'OK')
    p.evaluate('''url => {
        events.length = 0
        Lampa.Player.runas('inner')
        Lampa.Player.play({url, title:'Test HLS'})
    }''',base+'demo.m3u8')
    p.wait_for_function('[...document.querySelectorAll("video")].some(v=>v.currentTime>0)',timeout=20000)
    assert p.evaluate('events') == ['start','ready']
    assert base+'demo.ts' in requests
    p.evaluate('Lampa.Player.close()')
    print('HLS OK')
    Path('.cache/requests.txt').write_text('\n'.join(requests))
    assert not [r for r in requests if re.search('ads.invalid|imasdk|/vast|/preroll|lampainit|/plugin/',r)]
    assert not [r for r in requests if r.endswith(('app.min.js','app.css')) and not r.startswith(base)]
    assert not errors,errors
    browser.close()
