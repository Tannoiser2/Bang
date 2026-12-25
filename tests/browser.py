"""Prova completa nel browser: tavolo (Godot web) e telefoni collegati con la rete «locale» (BroadcastChannel).
python3 tests/browser.py build/web /tmp/web [telefoni] [bot] [esp] [secondi]"""
import sys, os, random, time, threading, http.server, functools
from playwright.sync_api import sync_playwright
DIR, OUT = sys.argv[1], sys.argv[2]
NT = int(sys.argv[3]) if len(sys.argv) > 3 else 3
BOT = int(sys.argv[4]) if len(sys.argv) > 4 else 2
ESP = sys.argv[5] if len(sys.argv) > 5 else ''
SEC = int(sys.argv[6]) if len(sys.argv) > 6 else 240
GIOCO = sys.argv[7] if len(sys.argv) > 7 else 'carte'
os.makedirs(OUT, exist_ok=True); random.seed(4)
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 8765), functools.partial(Q, directory=DIR)); threading.Thread(target=srv.serve_forever, daemon=True).start()
err = []
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox', '--autoplay-policy=no-user-gesture-required'])
    ctx = b.new_context(viewport={'width': 1280, 'height': 720})
    tv = ctx.new_page(); tv.set_default_timeout(180000)
    tv.on('console', lambda m: (err.append('TV ' + m.text) if m.type == 'error' else print('TV:', m.text) if 'stato' in m.text else None)); tv.on('pageerror', lambda e: err.append('TV! ' + str(e)))
    tv.goto('http://127.0.0.1:8765/index.html?rete=locale'); tv.wait_for_timeout(1500); tv.screenshot(path=OUT + '/avvio.png')
    tv.goto(f'http://127.0.0.1:8765/index.html?rete=locale&auto=1&noschermo&veloce&vai=tv&bot={BOT}&esp={ESP}&gioco={GIOCO}')
    cod = ''
    for i in range(120):
        tv.wait_for_timeout(1000); cod = tv.evaluate("window.FR?.codice?.()||''")
        if cod: break
    print('stanza', cod); tel = []
    dim = [(390, 844), (360, 640), (430, 932), (1180, 820), (375, 667)]
    for i in range(NT):
        t = ctx.new_page(); t.set_viewport_size({'width': dim[i % 5][0], 'height': dim[i % 5][1]})
        t.on('pageerror', lambda e, i=i: err.append(f'tel{i}! {e}')); t.on('console', lambda m, i=i: err.append(f'tel{i} {m.text}') if m.type == 'error' else None)
        t.goto(f'http://127.0.0.1:8765/telefono.html?s={cod}&rete=locale'); t.wait_for_selector('#nome', timeout=60000)
        if i == 0: t.screenshot(path=OUT + '/tel_nome.png')
        t.fill('#nome', ['Stefano', 'Lina', 'Gigi', 'Chiara', 'Marco'][i]); t.click('#entra'); tel.append(t); tv.wait_for_timeout(500)
    tv.wait_for_timeout(2000); tv.screenshot(path=OUT + '/tv_sala.png'); tel[0].screenshot(path=OUT + '/tel_sala.png')
    tel[0].click('[data-k="via"]'); t0 = time.time(); foto = {}; fine = False; mosse = 0
    def scatta(t, i, n):
        k = f'{i}_{n}'
        if foto.get(k, 0) < 1: foto[k] = 1; t.screenshot(path=f'{OUT}/tel{i}_{n}.png')
    fermo = time.time()
    while time.time() - t0 < SEC and not fine:
        for i, t in enumerate(tel):
            try:
                r = t.evaluate('''() => { const v=document.querySelector('#velo'); const q=(s)=>document.querySelector(s);
                    const o={velo:v.innerHTML.length, visto:!!q('#velo [data-r]'), sc:document.querySelectorAll('#velo .scelta-carte [data-k]').length, conf:!!q('#conf:not([disabled])'), fine:!!q('.fine-g'), ch:!!q('#velo #ch'),
                      mira:document.querySelectorAll('.g.mira,.io-box.mira').length, ok:!!q('.com [data-a=conferma]:not([disabled])'), op:document.querySelectorAll('.com [data-a=op]').length, fai:document.querySelectorAll('.com [data-a=fai]').length,
                      puo:document.querySelectorAll('.mano .c.puo:not(.su),.io-box img.puo:not(.scelta)').length, su:document.querySelectorAll('.mano .c.su,.io-box img.scelta').length, altre:!!q('[data-a=altre]'), dadi:document.querySelectorAll('.com [data-r]:not([disabled])').length, puod:document.querySelectorAll('.dado.puo').length, dom:q('.dom h2')?.textContent||'',
                      sfora: document.documentElement.scrollHeight>innerHeight+1 || [...document.querySelectorAll('#app>*')].some(e=>{const r=e.getBoundingClientRect();return r.bottom>innerHeight+2||r.right>innerWidth+2}) }; return o; }''')
                if r['sfora']: scatta(t, i, 'SFORA'); err.append(f'tel{i} esce dallo schermo') if foto.get(f'{i}_S') is None else None; foto[f'{i}_S'] = 1
                if r['fine']: fine = True; scatta(t, i, 'fine'); continue
                js = lambda s, n=0: t.evaluate(f"document.querySelectorAll({s!r})[{n}].click()")
                fatto = True
                if r['velo'] and (r['visto'] or r['sc']):
                    scatta(t, i, 'velo_' + ('carte' if r['sc'] else 'testo'))
                    if r['conf']: js('#conf')
                    elif r['sc']: js('#velo .scelta-carte [data-k]' + ('' if r['ch'] else ':not(.su)'), random.randrange(r['sc']) if r['sc'] > 1 and not r['conf'] else 0)
                    else: js('#velo [data-r]')
                elif r['velo']: js('#velo #ch') if r['ch'] else None
                elif r['mira']: scatta(t, i, 'bersaglio'); js('.g.mira,.io-box.mira', random.randrange(r['mira']))
                elif r['dadi']:
                    if r['puod'] > 1 and r['dadi'] == 2 and random.random() < .5: js('.dado.puo', random.randrange(r['puod']))
                    else: scatta(t, i, 'dadi_' + r['dom'][:8].replace(' ', '_')); js('.com [data-r]:not([disabled])', random.randrange(r['dadi']))
                elif r['ok']: scatta(t, i, 'conferma'); js('.com [data-a=conferma]')
                elif r['op']: js('.com [data-a=op]')
                elif r['su'] and r['fai']: js('.com [data-a=fai]')
                elif r['puo'] and random.random() < .85: scatta(t, i, 'mano_' + r['dom'][:8].replace(' ', '_')); js('.mano .c.puo:not(.su),.io-box img.puo:not(.scelta)', random.randrange(r['puo']))
                elif r['altre'] and random.random() < .3: js('[data-a=altre]')
                elif r['fai']: js('.com [data-a=fai]', r['fai'] - 1)
                else: fatto = False
                if fatto: mosse += 1; fermo = time.time()
            except Exception as e:
                if 'click' not in str(e): err.append(str(e)[:150])
        el = int(time.time() - t0)
        if el // 12 not in foto: foto[el // 12] = 1; tv.screenshot(path=f'{OUT}/tv_{el // 12:02d}.png')
        tv.wait_for_timeout(120)
    tv.wait_for_timeout(1500); tv.screenshot(path=OUT + '/tv_fine.png')
    print('fine' if fine else 'NON FINITA', 'mosse', mosse, 'secondi', int(time.time() - t0), 'ultima mossa', int(time.time() - fermo), 's fa')
    print('stato piu lungo', max([0]+[t.evaluate('window.LUNGO||0') for t in tel])); print('errori', len(err)); [print(' ', e) for e in dict.fromkeys(err)]
    b.close()
