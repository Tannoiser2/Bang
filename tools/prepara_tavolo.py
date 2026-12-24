"""Fondali, dorsi, gettoni, logo e ritratti. Uso: python3 prepara_tavolo.py <immagini modulo> <mappa> <altri.json> <logo.png> <pagina.png> <uscita>"""
import sys, json, os, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter
import dati_carte as d
MAT, MAPPA, ALTRI, LOGO, PAG, OUT = sys.argv[1:7]
os.makedirs(OUT, exist_ok=True)
A = json.load(open(ALTRI)); m = json.load(open(MAPPA)); rng = np.random.default_rng(7)
def sv(im, n, q=86): im.save(os.path.join(OUT, n+'.webp'), 'WEBP', quality=q, method=6)
# logo: rosso con contorno nero
a = np.array(Image.open(LOGO).convert('RGB')).astype(int)
rosso = (a[..., 0] > 190) & (a[..., 1] < 70) & (a[..., 2] < 80); nero = a.max(2) < 60
n, l, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx((rosso | nero).astype('uint8'), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))), connectivity=8)
k = 1+np.argmax(st[1:, 4]); M = (l == k).astype('uint8')*255; M = cv2.GaussianBlur(cv2.morphologyEx(M, cv2.MORPH_CLOSE, np.ones((5, 5))), (0, 0), 1.2)
im = Image.fromarray(a.astype('uint8')).convert('RGBA'); im.putalpha(Image.fromarray(M)); im = im.crop(Image.fromarray(M).getbbox()); im.thumbnail((900, 900), Image.LANCZOS); sv(im, 'logo', 92)
# deserto con i tre cavalieri
a = Image.open(A[6]).convert('RGB').crop((430, 335, 2101, 1275)).resize((1920, 1080), Image.LANCZOS); a = np.array(a).astype('float32')*(1.5, 1.32, 1.12); sv(Image.fromarray(np.clip(a, 0, 255).astype('uint8')), 'deserto', 82)
# tavolo di assi
W, H = 1920, 1080; na = 7; T = np.zeros((H, W, 3), 'float32'); y = 0
for i in range(na):
    h = H//na+1; base = np.array([92, 54, 30], 'float32')*rng.uniform(.82, 1.12)
    g = rng.normal(0, 1, (h, W)).astype('float32'); g = cv2.GaussianBlur(g, (0, 0), sigmaX=90, sigmaY=1.1); g /= g.std()
    o = rng.normal(0, 1, (h, W)).astype('float32'); o = cv2.GaussianBlur(o, (0, 0), sigmaX=260, sigmaY=9); o /= o.std()
    yy = np.arange(h)[:, None]; bordo = np.clip(np.minimum(yy, h-1-yy)/5., 0, 1)*.55+.45
    t = base*(1+.10*g+.13*o)[..., None]*bordo[..., None]; e = min(h, H-y); T[y:y+e] = t[:e]; y += h-1
    xx = int(rng.integers(300, W-300)); T[max(0, y-h):y, xx:xx+3] *= .5
    for q in (xx-22, xx+24):
        for yq in (y-h+24, y-24): cv2.circle(T, (q, yq), 5, (38, 26, 18), -1, cv2.LINE_AA); cv2.circle(T, (q-1, yq-1), 2, (120, 96, 70), -1, cv2.LINE_AA)
Y, X = np.mgrid[0:H, 0:W]; v = 1.18-.62*(((X-W/2)/(W*.62))**2+((Y-H/2)/(H*.68))**2); T *= np.clip(v, .38, 1.15)[..., None]
sv(Image.fromarray(np.clip(T, 0, 255).astype('uint8')), 'tavolo', 84)
# pergamena dal regolamento
sv(Image.open(A[29]).convert('RGB').resize((1100, 475)), 'pergamena', 84)
# dorsi
def tondo(im, r=.055):
    im = im.convert('RGB').resize((420, 653), Image.LANCZOS); M = Image.new('L', (840, 1306), 0); ImageDraw.Draw(M).rounded_rectangle((2, 2, 837, 1303), int(840*r*1.9), fill=255); im.putalpha(M.resize((420, 653), Image.LANCZOS)); return im
for i, n in ((16, 'd_gioco'), (31, 'd_ruolo'), (3, 'd_personaggio'), (18, 'd_noon'), (30, 'd_pugno'), (33, 'd_wws'), (32, 'd_gold'), (35, 'd_treno'), (41, 'd_imprese')):
    im = Image.open(A[i]).convert('RGBA'); b = Image.new('RGBA', im.size, 'white'); b.alpha_composite(im); sv(tondo(b), n)
# gettoni
for i, n in ((11, 't_vita'), (26, 't_pepita')):
    im = Image.open(A[i]).convert('RGBA'); im.thumbnail((160, 160), Image.LANCZOS); M = Image.new('L', (640, 640), 0); ImageDraw.Draw(M).ellipse((6, 6, 633, 633), fill=255); im.putalpha(M.resize(im.size, Image.LANCZOS)); sv(im, n, 90)
im = Image.open('%s' % os.path.join(OUT, 't_vita.webp')).convert('LA').convert('RGBA'); al = im.split()[3].point(lambda q: int(q*.38)); im.putalpha(al); sv(im, 't_vuota', 90)
for i, n in ((21, 't_carica'), (2, 't_fama0'), (22, 't_fama1'), (9, 't_fama2'), (10, 't_fama3'), (24, 't_fama4'), (27, 't_fama5'), (43, 't_fama6'), (5, 't_fama7')):
    im = Image.open(A[i]).convert('RGBA'); q = np.array(im)     # via il fondo bianco o nero attorno alla sagoma
    M = np.zeros((q.shape[0]+2, q.shape[1]+2), 'uint8'); g = q[..., :3].copy()
    for p in ((0, 0), (0, q.shape[0]-1), (q.shape[1]-1, 0), (q.shape[1]-1, q.shape[0]-1)):
        if q[p[1], p[0], 3] > 0 and q[p[1], p[0], :3].min() > 200: cv2.floodFill(g, M, p, (0, 0, 0), (12,)*3, (12,)*3, cv2.FLOODFILL_MASK_ONLY | (255 << 8))
    q[..., 3] = np.where(M[1:-1, 1:-1] > 0, 0, q[..., 3]); im = Image.fromarray(q); im = im.crop(im.split()[3].getbbox()); im.thumbnail((120, 120), Image.LANCZOS); c = Image.new('RGBA', (120, 120), (0, 0, 0, 0)); c.paste(im, ((120-im.width)//2, (120-im.height)//2)); sv(c, n, 90)
L = Image.open(A[38]).convert('RGB')
VISI = {'bart': (105, 15, 200), 'jack': (75, 20, 200), 'janet': (75, 20, 200), 'gringo': (75, 40, 200), 'jesse': (55, 15, 210), 'jourdonnais': (60, 20, 220), 'kit': (120, 25, 200), 'lucky': (70, 20, 190), 'paul': (80, 15, 190), 'pedro': (105, 25, 200),
 'rose': (75, 20, 190), 'sid': (70, 15, 210), 'slab': (50, 20, 200), 'suzy': (100, 20, 180), 'sam': (45, 20, 180), 'willy': (170, 90, 170)}
for k, (n, _) in d.LEG.items():
    x, y, w = VISI[k]; x += n%10*350; y += n//10*641; sv(L.crop((x, y, x+w, y+w)).resize((260, 260), Image.LANCZOS), 'f_l_'+k, 84)
# ritratti dei personaggi (dalla carta originale)
for k, v in d.P.items():
    im = Image.open(m[v[0]][0]).convert('RGB').resize((707, 1100), Image.LANCZOS).crop((124, 262, 508, 646)).resize((260, 260), Image.LANCZOS); sv(im, 'f_'+k, 82)
print(len(os.listdir(OUT)))
