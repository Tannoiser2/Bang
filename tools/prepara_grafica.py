"""Prepara le immagini delle carte in italiano partendo dal modulo TTS (scompattato in MAT).
Titoli: ricomposti con le lettere prese dai titoli originali. Testi: riscritti dopo aver pulito il riquadro.
Uso: python3 prepara_grafica.py <cartella immagini del modulo> <mappa.json> <uscita> [solo id]"""
import sys, json, os, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import dati_carte as d
MAT, MAPPA, OUT = sys.argv[1:4]
SOLO = sys.argv[4:] 
m = json.load(open(MAPPA)); ALTRI = json.load(open(os.path.join(os.path.dirname(MAPPA), 'altri.json')))
FT = '/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf'
W, H = 707, 1100

def carica(k):
    if k.startswith('ALTRI_'): p = ALTRI[int(k[6:])]
    else: p = m[k][0] if k != '16_birraJ' else [f for f in os.listdir(MAT) if f.endswith('7EF0B.webp')][0]
    p = p if os.path.isabs(p) else os.path.join(MAT, p)
    a = Image.open(p).convert('RGBA'); b = Image.new('RGBA', a.size, (255, 255, 255, 255)); b.alpha_composite(a)
    return b.convert('RGB').resize((W, H), Image.LANCZOS)

# ------------------------------------------------------------------ lettere dai titoli originali
S = 4
FONTI_A = {'17_841': 'DUEL', '17_848': 'JAIL', '17_847': 'INDIANS!', '16_779': 'BANG!', '16_829': 'BEER', '16_835': 'BARREL', '16_836': 'SCOPE', '16_830': 'CAT BALOU',
 '16_825': 'GATLING', '16_828': 'SALOON', '18_867': 'IRON PLATE', '18_869': 'DODGE', '18_888': 'PEPPERBOX', '18_885': 'PUNCH', '18_872': 'BRAWL', '18_856': 'WHISKY', '18_870': 'HIDEOUT',
 '18_887': 'KNIFE', '18_859': 'HOWITZER', '34_935': 'SAVED', '34_929': 'POKER', '34_931': 'TOMAHAWK', '19_927': 'BOMB', '19_934': 'RUST', '19_911': 'WHIP', '37_779': 'ZIPPY ROY', '14_692': 'BLACK JACK'}
FONTI_B = {'25_797': 'CURSE', '26_462': 'LASSO', '26_464': 'PEYOTE', '26_465': 'RANCH', '26_458': 'AMBUSH', '26_468': 'SNIPER', '25_799': 'THIRST', '25_796': 'HANGOVER', '25_804': 'SHOOTOUT',
 '25_794': 'BLESSING', '25_798': 'GOLD RUSH', '29_488': 'GAG', '35_507': 'BOOTS', '35_522': 'WANTED', '35_508': 'BOTTLE', '35_517': 'RUCKSACK', '35_516': 'PICKAXE', '35_519': 'RUM', '35_511': 'GUN BELT', '35_509': 'GOLD PAN',
 '26_470': 'VENDETTA', '29_493': 'SACAGAWEA', '25_801': 'THE DOCTOR', '35_521': 'UNION PACIFIC', '35_514': 'PARDNER', '15_774': 'HANDCUFFS', '24_456': 'A FISTFUL OF CARDS', '29_489': 'HELENA ZONTERO', '35_512': 'HORSESHOE'}

def lettere(fonti, y0, y1, ers, thrs, minh):
    G = {}
    for k, t in fonti.items():
        s = t.replace(' ', '').replace('!', '')
        a = cv2.cvtColor(np.array(carica(k)), cv2.COLOR_RGB2GRAY); h, w = a.shape
        c = a[int(h*y0):int(h*y1), int(w*.105):int(w*.895)]
        c = cv2.resize(c, None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC)
        fatto = False
        for er in ers:
            for thr in thrs:
                if fatto: break
                b = (c < thr).astype('uint8')
                r = max(er, 0); K = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*r+1, 2*r+1)); K2 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*r+3, 2*r+3))
                if er >= 0: e = cv2.erode(b, K)
                else: e = cv2.morphologyEx(b, cv2.MORPH_CLOSE, np.ones((5, 5), 'uint8'))
                n, l, st, _ = cv2.connectedComponentsWithStats(e, connectivity=8 if er < 0 else 4)
                L = [(*st[i], i) for i in range(1, n) if st[i][4] > 1200 and st[i][3] > minh and st[i][1] > 2 and st[i][1]+st[i][3] < c.shape[0]-2]
                if len(L) < len(s): continue
                L = sorted(L, key=lambda q: -q[4])[:len(s)]
                hh = np.median([q[3] for q in L])
                if any(abs(q[3]-hh) > hh*.14 for q in L): continue
                L.sort(); fatto = True; out = []
                for ch, q in zip(s, L):
                    mk = (cv2.dilate((l == q[5]).astype('uint8'), K2) if er >= 0 else (l == q[5]).astype('uint8')) & b
                    ys, xs = np.where(mk); out.append((ch, mk[ys.min():ys.max()+1, xs.min():xs.max()+1]*255, ys.min(), ys.max()+1))
                base = np.median([o[3] for o in out]); hh = np.median([o[3]-o[2] for o in out])
                for ch, mk, a0, a1 in out:
                    if hh > G.get(ch, (0,))[0]: G[ch] = (hh, mk, (a1-base)/hh, (a1-a0)/hh)
        if not fatto: print('  lettere non lette:', t)
    return G

def esclamativo():
    a = cv2.cvtColor(np.array(carica('16_779')), cv2.COLOR_RGB2GRAY)
    c = cv2.resize(a[int(H*.09):int(H*.225), int(W*.80):int(W*.895)], None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC)
    b = (c < 110).astype('uint8'); K = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
    n, l, st, _ = cv2.connectedComponentsWithStats(cv2.erode(b, K), connectivity=4)
    L = sorted([(st[i][4], i) for i in range(1, n)], reverse=True)[:2]
    mk = np.zeros_like(b)
    for _, i in L: mk |= (l == i).astype('uint8')
    mk = cv2.dilate(mk, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11))) & b
    ys, xs = np.where(mk); return mk[ys.min():ys.max()+1, xs.min():xs.max()+1]*255

GA = lettere(FONTI_A, .09, .225, (4, 5, 6, 3), (110, 80), 70)
GB = lettere(FONTI_B, .055, .255, (-1, 0), (120,), 100)
GA['!'] = (1, esclamativo(), 0, 1)
q = np.pad(GB['O'][1], ((0, GB['O'][1].shape[0]//7), (0, 0))); hq, wq = q.shape   # la Q non c'e' nei titoli: O con la coda
cv2.fillPoly(q, [np.array([[int(wq*.42), int(hq*.70)], [int(wq*.66), int(hq*.66)], [int(wq*1.0), int(hq*.99)], [int(wq*.70), int(hq*.99)]])], 255)
GB['Q'] = (1, q, .14, 1.14)
print('A mancano:', set('ABCDEFGHIJKLMNOPRSTUVWZ!')-set(GA), ' B mancano:', set('ABCDEFGHILMNOPRSTUVZ')-set(GB))

def riga(testo, G, alt, sp):
    """una riga di titolo, alta alt pixel: maschera"""
    P = []; x = 0
    for ch in testo:
        if ch == ' ': x += int(alt*.42); continue
        if ch == "'":
            q = np.zeros((alt, int(alt*.2)), 'uint8'); cv2.fillPoly(q, [np.array([[0, 0], [int(alt*.19), 0], [int(alt*.07), int(alt*.33)]])], 255)
            P.append((x, 0, q)); x += q.shape[1]+sp; continue
        acc = ch in 'ÀÙ'; g = G[{'À': 'A', 'Ù': 'U'}.get(ch, ch)]; mk = g[1]
        hh = max(1, int(alt*g[3])); w = max(1, int(mk.shape[1]*hh/mk.shape[0]))
        q = cv2.resize(mk, (w, hh), interpolation=cv2.INTER_AREA); y = int(alt + alt*g[2] - hh); P.append((x, y, q))
        if acc:
            z = np.zeros((int(alt*.2), int(alt*.34)), 'uint8'); cv2.fillPoly(z, [np.array([[0, 0], [int(alt*.2), 0], [int(alt*.33), int(alt*.19)], [int(alt*.22), int(alt*.19)]])], 255)
            P.append((x+w//2-int(alt*.2), -int(alt*.26), z))
        x += w+sp
    M = np.zeros((int(alt*1.45), x+4), 'uint8'); o = int(alt*.3)
    for x, y, q in P:
        y += o; y0 = max(0, y); q = q[y0-y:]; q = q[:M.shape[0]-y0]
        M[y0:y0+q.shape[0], x:x+q.shape[1]] = np.maximum(M[y0:y0+q.shape[0], x:x+q.shape[1]], q)
    return M, o

def titolo(im, testo, stile, cy, wmax, hmax, cx=.5):
    G = GA if stile == 'A' else GB; alt = 240; sp = int(alt*(.075 if stile == 'A' else .06))
    M, o = riga(testo, G, alt, sp)
    h, w = M.shape; pad = 40; M = np.pad(M, pad)
    if stile == 'A':
        sc = min(wmax*W/w, hmax*H/alt)
        ff = min(1, max(.5, alt*sc/80)); g = 2.6*ff/sc; t = 3.0*ff/sc                               # filetto bianco e contorno nero, come nei titoli originali
        E = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*int(r)+1, 2*int(r)+1))
        fuori = cv2.dilate(M, E(g+t*.55)); d2 = np.zeros_like(fuori); s = int(t); d2[s:, s:] = fuori[:-s, :-s]; fuori = np.maximum(fuori, d2)
        dentro = cv2.dilate(M, E(g))
        A = np.maximum(fuori, dentro); col = np.where(M > 127, 0, np.where(dentro > 127, 255, 0)).astype('uint8')
    else:
        sc = min(wmax*W/w, hmax*H/alt); A = M; col = np.zeros_like(M)
    R = Image.merge('RGBA', [Image.fromarray(col)]*3+[Image.fromarray(A)])
    R = R.resize((max(1, int(R.width*sc)), max(1, int(R.height*sc))), Image.LANCZOS)
    im.paste(R, (int(cx*W-R.width/2), int(cy*H-(pad+o+alt/2)*sc)), R)

def scrivi(im, testo, r, massimo=36, minimo=20, allinea='c'):
    x0, y0, x1, y1 = r[0]*W, r[1]*H, r[2]*W, r[3]*H; dr = ImageDraw.Draw(im)
    for c in range(massimo, minimo-1, -1):
        f = ImageFont.truetype(FT, c); L = []; cur = ''
        for p in testo.split():
            t = (cur+' '+p).strip()
            if dr.textlength(t, font=f) <= x1-x0: cur = t
            else: L.append(cur); cur = p
        L.append(cur); lh = c*1.13
        if lh*len(L) <= y1-y0 and all(dr.textlength(q, font=f) <= x1-x0 for q in L): break
    else: print('  testo stretto:', testo[:40])
    y = y0+(y1-y0-lh*len(L))/2
    for q in L:
        w = dr.textlength(q, font=f); dr.text((x0+(x1-x0-w)/2 if allinea == 'c' else x0, y), q, font=f, fill=(18, 18, 18)); y += lh

def pulita(chiavi, q=82):
    """cornice pulita di una famiglia: dove una carta ha testo, un'altra e' bianca"""
    A = np.stack([np.array(carica(k)) for k in chiavi]); return np.percentile(A, q, axis=0).astype('uint8')

def riempi(im, r):
    a = np.array(im); x0, y0, x1, y1 = int(r[0]*W), int(r[1]*H), int(r[2]*W), int(r[3]*H)
    q = a[y0:y1, x0:x1].reshape(-1, 3); c = np.median(q[q.min(1) > 235], axis=0) if (q.min(1) > 235).any() else (254, 254, 254)
    a[y0:y1, x0:x1] = c; return Image.fromarray(a)

LATI = {}
def lati(im, bordo, r):
    """ripulisce i bordi laterali accanto al testo copiandoli da una carta senza testo"""
    k = {'m': '16_788', 'b': '16_851', 'v': '18_867'}[bordo]
    if k not in LATI: LATI[k] = np.array(carica(k))
    a = np.array(im); y0, y1 = int(r[1]*H), int(r[3]*H)
    for x0, x1 in ((int(.03*W), int(.13*W)), (int(.872*W), int(.97*W))): a[y0:y1, x0:x1] = LATI[k][y0:y1, x0:x1]
    return Image.fromarray(a)

def incolla(im, P, r):
    a = np.array(im); x0, y0, x1, y1 = int(r[0]*W), int(r[1]*H), int(r[2]*W), int(r[3]*H); a[y0:y1, x0:x1] = P[y0:y1, x0:x1]; return Image.fromarray(a)

def sbianca(im):
    """carte promo: il fondo grigio della scansione torna bianco come nelle altre"""
    a = np.array(im).astype('float32'); q = a[int(.665*H):int(.70*H), int(.3*W):int(.7*W)].reshape(-1, 3); c = np.median(q, axis=0)
    return Image.fromarray(np.clip(a*(254/np.maximum(c, 1)), 0, 255).astype('uint8'))

def angoli(im):
    """angoli tondi trasparenti: via il nero della scansione"""
    M = Image.new('L', (W*2, H*2), 0); ImageDraw.Draw(M).rounded_rectangle((6, 6, W*2-7, H*2-7), 74, fill=255); M = M.resize((W, H), Image.LANCZOS)
    a = np.array(im); hh = a.max(2) < 60
    for y0, x0 in ((0, 0), (0, W-60), (H-60, 0), (H-60, W-60)):
        z = a[y0:y0+60, x0:x0+60]; z[hh[y0:y0+60, x0:x0+60]] = 255
    for lato in (np.s_[:, :14], np.s_[:, W-14:], np.s_[:10, :], np.s_[H-10:, :]):
        z = a[lato]; z[z.max(2) < 215] = 252
    im = Image.fromarray(a).convert('RGBA'); im.putalpha(M); return im

def salva(im, nome, w=420):
    im = angoli(im); im.resize((w, round(w*H/W)), Image.LANCZOS).save(os.path.join(OUT, nome+'.webp'), 'WEBP', quality=84, method=6)

os.makedirs(OUT, exist_ok=True)
def voglio(n): return not SOLO or n in SOLO
TIT = (.115, .087, .885, .235)
for i, c in enumerate(d.MAZZO):
    n = 'c%03d' % i
    if SOLO and c['t'] not in SOLO: continue
    nome, bordo, _, tit, testo, r = d.T[c['t']]
    if c['e'] == 'vagoni': continue
    im = carica(c['im'])
    if c['im'] == '73_1054': im = sbianca(im)
    if tit:
        fam = 'arma' if c['t'] in d.PORTATA else ''
        im = riempi(im, TIT if c['e'] not in ('armed', 'rapina') else (.105 if c['t'] in ('doppietta', 'asso') else .112, .072, .893 if c['t'] in ('doppietta', 'asso') else .885, .235)); titolo(im, tit, 'A', .165, .73, .108)
    if testo:
        im = riempi(im, r); im = lati(im, bordo, r) if r[0] < .2 else im; scrivi(im, testo, (max(r[0]+.012, .135), r[1], .865 if r[0] < .2 else r[2], r[3]), 42 if r[0] < .2 else 34, 19, 'c' if r[0] < .2 else 's')
    for rq in {'freccia': [(.12, .655, .88, .68)], 'buntline': [(.215, .728, .84, .77)], 'grimaldello': [(.235, .748, .84, .80)], 'flintlock': [(.26, .778, .84, .81)]}.get(c['t'], []): im = riempi(im, rq)
    for rq, tq, cm in d.RIQ.get(c['t'], []):
        rq = (max(rq[0], .118), rq[1], min(rq[2], .88), rq[3]); sx, dx = {'bomba': (.088, .88), 'dragoon': (.118, .90), 'ruggine': (.10, .88), 'buntline': (.135, .845)}.get(c['t'], (rq[0], rq[2])); im = riempi(im, (sx, rq[1], dx, rq[3])); scrivi(im, tq, rq, cm, 22)
    salva(im, n)
fam = {}
for k, v in d.P.items(): fam.setdefault('p'+v[3], []).append(v[0])
tuttiP = [v[0] for v in d.P.values() if v[3] not in ('promo', 'armed', 'rapina')]
PP = pulita(tuttiP) if not SOLO or any(k in SOLO for k in d.P) else None
RP = (.055, .68, .945, .945)
for k, v in d.P.items():
    if voglio(k):
        im = carica(v[0])
        im = incolla(sbianca(im) if v[3] == 'promo' else im, PP, RP)
        scrivi(im, v[4], (.135, .70, .865, .895), 38, 22); salva(im, 'p_'+k)
FE = {'25': ['25_%d' % i for i in range(793, 805)]+['23_986'], '26': ['26_%d' % i for i in range(457, 471)]+['24_456'], '29': ['29_%d' % i for i in (485, 486, 487, 488, 489, 490, 491, 493, 494)]+['68_495']}
FE = {k: pulita(v, 80) for k, v in FE.items()} if not SOLO or any(k in SOLO for k in d.E) else {}
for k, v in d.E.items():
    if not voglio(k): continue
    im = carica(v[0]); f = {'23': '25', '24': '26', '68': '29'}.get(v[0][:2], v[0][:2])
    if f in FE and f != '29': r = (.02, .70, .98, .93); t = (.15, .72, .85, .905); tt = (.02, .10, .98, .272); cy = .19; ww = .66
    elif f == '29': r = (.02, .735, .98, .97); t = (.105, .745, .895, .945); tt = (.02, .03, .86, .235); cy = .15; ww = .76
    else: r = (.062, .735, .94, .945); t = (.095, .745, .915, .93); tt = (.11, .06, .85, .225); cy = .155; ww = .74
    if k == 'peyote': r = (.13, .672, .87, .93); t = (.15, .69, .85, .905)
    if f in FE:
        im = incolla(im, FE[f], r)
        if v[3]:
            im = incolla(im, FE[f], tt)
            for q in ([(.14, .112, .86, .245)] if f != '29' else [(.085, .075, .835, .235), (.80, .124, .89, .235)]): im = riempi(im, q)
            if f == '29': im = incolla(im, FE[f], (.88, .1, .98, .235))
    else:
        im = riempi(sbianca(im), r)
        if v[3]: im = riempi(im, tt)
    if v[3]: titolo(im, v[3], 'B', cy, ww, .105)
    scrivi(im, v[4], t, 38, 20); salva(im, 'e_'+k)
for k, v in d.G.items():
    if not voglio(k): continue
    im = carica(v[0])
    if v[5]: im = riempi(im, (.085, .062, .905, .236)); titolo(im, v[5], 'B', .155, .74, .11)
    if v[6]: im = riempi(riempi(im, (.10, .70, .80, .90)), (.10, .70, .90, .862)); scrivi(im, v[6], (.12, .71, .88, .858), 38, 22)
    salva(im, 'g_'+k)
print('fatto', len(os.listdir(OUT)))

# ------------------------------------------------------------------ ruoli
def ruolo(k):
    v = d.R[k]; im = carica(v[0]); fondo = np.median(np.array(im)[int(.80*H):int(.83*H), int(.2*W):int(.8*W)].reshape(-1, 3), axis=0)
    def campi(r):
        a = np.array(im); a[int(r[1]*H):int(r[3]*H), int(r[0]*W):int(r[2]*W)] = fondo; return Image.fromarray(a)
    im = campi((.13, .715, .88, .868)); scrivi(im, v[2], (.13, .725, .87, .868), 46, 24)
    if k in ('sceriffo', 'vice'):   # la scritta sulla stella
        a = np.array(im); x0, y0, x1, y1 = (222, 446, 478, 512) if k == 'sceriffo' else (262, 425, 440, 570)
        z = np.zeros((H, W), 'uint8'); z[y0:y1, x0:x1] = (a[y0:y1, x0:x1].max(2) < 175)*255; z = cv2.dilate(z, np.ones((7, 7)))
        im = Image.fromarray(cv2.inpaint(a, z, 9, cv2.INPAINT_TELEA))
        if k == 'sceriffo': titolo(im, 'SCERIFFO', 'B', .4365, .345, .052, .495)
        else: titolo(im, 'VICE', 'B', .449, .26, .085, .497)
    if k in ('fuorilegge', 'rinnegato'): im = campi((.09, .075, .91, .185)); titolo(im, v[1].upper(), 'B', .13, .74, .085)
    return im
if not SOLO or 'ruoli' in SOLO:
    for k in [k for k in d.R if not k.startswith('ombra')]: salva(ruolo(k), 'r_'+k)

# ------------------------------------------------------------------ Vagoni, stazioni, locomotive, Leggende, Imprese, ruoli ombra
FB = '/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf'; RYE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/font/Rye-Regular.ttf')
def cancella(im, r, scuro=None, largo=9):
    """toglie le scritte dentro r ricostruendo il fondo"""
    a = np.array(im); x0, y0, x1, y1 = r; z = a[y0:y1, x0:x1]
    sf = cv2.medianBlur(z, 61).astype(int) if min(z.shape[:2]) > 70 else np.median(z.reshape(-1, 3), axis=0)
    mk = (np.abs(z.astype(int)-sf).max(2) > (scuro or 26)).astype('uint8')*255; mk = cv2.dilate(mk, np.ones((largo, largo)))
    M = np.zeros(a.shape[:2], 'uint8'); M[y0:y1, x0:x1] = mk
    s = cv2.inpaint(a, M, 7, cv2.INPAINT_TELEA); q = s[y0:y1, x0:x1]; b = cv2.GaussianBlur(q, (0, 0), 6); q[mk > 0] = b[mk > 0]
    return Image.fromarray(s)
def blocco(im, testo, r, massimo, minimo, font, col, contorno=0, colc=None):
    dr = ImageDraw.Draw(im); x0, y0, x1, y1 = r
    for c in range(massimo, minimo-1, -1):
        f = ImageFont.truetype(font, c); L = []; cur = ''
        for p in testo.split():
            t = (cur+' '+p).strip()
            if dr.textlength(t, font=f) <= x1-x0: cur = t
            else: L.append(cur); cur = p
        L.append(cur); lh = c*1.14
        if lh*len(L) <= y1-y0 and all(dr.textlength(q, font=f) <= x1-x0 for q in L): break
    else: print('  testo stretto:', testo)
    y = y0+(y1-y0-lh*len(L))/2
    for q in L: dr.text((x0+(x1-x0-dr.textlength(q, font=f))/2, y), q, font=f, fill=col, stroke_width=contorno, stroke_fill=colc); y += lh
def vagone(k, nome, testo):
    im = carica(k); im = cancella(im, (4, 318, 703, 572)); im = cancella(im, (20, 930, 690, 1060), 22, 15)
    blocco(im, testo, (45, 335, 662, 560), 42, 24, FB, (24, 18, 12)); blocco(im, nome, (40, 935, 667, 1055), 74, 34, RYE, (250, 220, 120), 6, (45, 22, 12)); return im
def pieno(im, n): 
    """carte senza bordo bianco: solo gli angoli tondi"""
    M = Image.new('L', (W*2, H*2), 0); ImageDraw.Draw(M).rounded_rectangle((3, 3, W*2-4, H*2-4), 74, fill=255); im = im.convert('RGBA'); im.putalpha(M.resize((W, H), Image.LANCZOS))
    im.resize((420, 653), Image.LANCZOS).save(os.path.join(OUT, n+'.webp'), 'WEBP', quality=84, method=6)
def foglio(i, n):
    a = Image.open(ALTRI[i]).convert('RGB'); return a.crop((n % 10*350, n//10*641, n % 10*350+350, n//10*641+641))
if not SOLO or 'treno' in SOLO:
    for i, c in enumerate(d.MAZZO):
        if c['e'] == 'vagoni': pieno(vagone(c['im'], *[d.T[c['t']][j] for j in (0, 2)]), 'c%03d' % i)
    for k, v in d.ST.items():
        a = Image.open(m[v[0]][0]).convert('RGB'); a = a.resize((W, round(a.height*W/a.width)), Image.LANCZOS) if a.height*W/a.width >= H else a.resize((round(a.width*H/a.height), H), Image.LANCZOS)
        x = (a.width-W)//2; pieno(a.crop((x, 0, x+W, H)), 's_'+k)
    for k, v in d.LOCO.items():
        im = carica(v[0]); a = np.array(im)
        im = cancella(im, (30, 180, 560, 370) if k == 'ironhorse' else (60, 130, 625, 385), 30)
        blocco(im, v[2], (45, 175, 520, 380) if k == 'ironhorse' else (120, 170, 600, 330), 46, 24, FB, (24, 18, 12)); pieno(im, 'o_'+k)
if not SOLO or 'leggende' in SOLO:
    for k, (n, t) in d.LEG.items():
        a = foglio(38, n).resize((602, 1100), Image.LANCZOS); im = Image.new('RGB', (W, H), (96, 60, 24)); dr = ImageDraw.Draw(im)
        for i in range(52): 
            q = 1-abs(i-26)/26; dr.rectangle((i, i, W-1-i, H-1-i), outline=(int(120+110*q), int(80+90*q), int(30+35*q)))
        M = Image.new('L', (602, 1100), 0); ImageDraw.Draw(M).rounded_rectangle((3, 14, 598, 1085), 40, fill=255); im.paste(a, (52, 0), M)
        z = im.crop((95, 890, 612, 1062)); c = tuple(int(v) for v in np.percentile(np.array(z).reshape(-1, 3), 65, axis=0)); ImageDraw.Draw(im).rounded_rectangle((90, 886, 617, 1062), 26, fill=c)
        blocco(im, t, (102, 890, 605, 1058), 40, 22, FB, (110, 20, 24)); pieno(im, 'l_'+k)
    for k, (n, nome, t) in d.IMP.items():
        a = np.array(foglio(40, n).rotate(90, expand=True)); g = a.astype(int)
        filo = ((g.min(2) > 246) & (cv2.blur(a, (13, 13)).min(2) < 236)).astype('uint8')*255; a = cv2.inpaint(a, cv2.dilate(filo, np.ones((3, 3))), 3, cv2.INPAINT_TELEA)
        a = Image.fromarray(a); im = Image.new('RGB', (W, H)); im.paste((223, 216, 212), (0, 0, W, H))
        arte = a.crop((14, 17, 274, 305)).resize((562, 622), Image.LANCZOS); M = Image.new('L', arte.size, 0); ImageDraw.Draw(M).rectangle((26, 0, 535, 596), fill=255); im.paste(arte, (72, 40), M.filter(ImageFilter.GaussianBlur(12)))
        dr = ImageDraw.Draw(im)
        for i, c in ((0, (92, 78, 74)), (1, (92, 78, 74))): dr.rounded_rectangle((i, i, W-1-i, H-1-i), 38, outline=c, width=22)
        dr.rounded_rectangle((30, 30, W-31, H-31), 18, outline=(120, 104, 98), width=4)
        dr.rounded_rectangle((50, 665, W-51, 800), 14, fill=(252, 250, 246)); blocco(im, nome, (66, 668, W-67, 796), 62, 30, RYE, (20, 16, 14))
        blocco(im, t, (62, 812, W-63, 1046), 46, 26, FB, (125, 22, 40)); pieno(im, 'i_'+k)
if not SOLO or 'ombra' in SOLO:
    for k in ('ombra_v', 'ombra_f'):
        im = carica(d.R[k][0]); im = Image.fromarray(cv2.resize(np.array(im), (W, H)))
        a = np.array(im); fondo = np.median(a[int(.875*H):int(.90*H), int(.2*W):int(.6*W)].reshape(-1, 3), axis=0); dr = ImageDraw.Draw(im); c = tuple(int(x) for x in fondo)
        dr.rectangle((38, 80, 672, 168), fill=c); dr.rectangle((60, 895, 640, 1018 if k == 'ombra_v' else 1000), fill=c)
        titolo(im, 'RINNEGATO OMBRA', 'B', .115, .80, .07); blocco(im, d.R[k][2], (70, 900, 640, 1000), 38, 24, FT, (18, 18, 18))
        if k == 'ombra_v': dr.rectangle((255, 405, 452, 565), fill=(196, 196, 198)); blocco(im, 'VICE OMBRA', (268, 425, 440, 560), 56, 30, RYE, (25, 25, 25))
        else: dr.rectangle((255, 435, 460, 535), fill=(22, 22, 22)); blocco(im, 'OMBRA', (262, 440, 455, 530), 50, 30, RYE, (180, 178, 178))
        salva(im, 'r_'+k)
