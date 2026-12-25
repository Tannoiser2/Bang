"""Grafica del Gioco di dadi dal modulo TTS. Uso: python3 prepara_dadi.py <cartella immagini> <uscita>
x_<pers> carta del personaggio (via il testo inglese), fx_<pers> ritratto, q_<ruolo> ruoli, y_<faccia> facce dei dadi, t_freccia, d_dadi dorso, logo_dadi"""
import sys, os, glob, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
MAT, OUT = sys.argv[1:3]
Q = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def apri(c, modo='RGB'): return Image.open(glob.glob(os.path.join(MAT, '*'+c+'.webp'))[0]).convert(modo)
def sv(im, n, q=88): im.save(os.path.join(OUT, n+'.webp'), 'WEBP', quality=q, method=6)
def tondo(im, r):
    M = Image.new('L', (im.width*2, im.height*2), 0); ImageDraw.Draw(M).rounded_rectangle((1, 1, im.width*2-2, im.height*2-2), r*2, fill=255)
    im = im.convert('RGBA'); im.putalpha(M.resize(im.size, Image.LANCZOS)); return im
# personaggi: riga del fregio e margine sinistro del testo (nella cella 567x407), ritratto (x, y, lato)
P = {'bart': (303, 285, 30, 25, 180), 'willy': (316, 335, 110, 50, 180), 'gringo': (302, 314, 30, 0, 180), 'jack': (322, 339, 75, 65, 200),
 'janet': (323, 345, 60, 25, 180), 'jesse': (302, 338, 70, 40, 185), 'jourdonnais': (322, 312, 60, 25, 185), 'kit': (325, 305, 40, 70, 220),
 'lucky': (322, 355, 50, 15, 190), 'paul': (323, 338, 80, 80, 180), 'pedro': (304, 332, 50, 30, 200), 'rose': (304, 330, 20, 20, 180),
 'sam': (305, 350, 85, 30, 180), 'sid': (306, 333, 40, 15, 190), 'slab': (322, 266, 25, 35, 190), 'suzy': (306, 358, 95, 65, 190)}
A = np.array(apri('942B85C57')); K = 1050/567
for i, (k, (ys, xs, fx, fy, fl)) in enumerate(P.items()):
    c = A[i//4*754:i//4*754+754, i%4*1050:i%4*1050+1050].copy(); g = c.max(2); sat = c.max(2).astype(int)-c.min(2)
    y0, x0 = int(ys*K)-22, int(xs*K)-8
    m = (g < 150).astype('uint8'); n, l, st, _ = cv2.connectedComponentsWithStats(m, connectivity=8); T = np.zeros_like(m)
    for j in range(1, n):
        x, y, w, h, a = st[j]
        if y >= y0 and x >= x0 and w <= 100 and h <= 62 and sat[l == j].mean() < 45: T[l == j] = 1
        if y >= y0 and 44 <= w <= 100 and 44 <= h <= 62 and x >= x0: T[y:y+h, x:x+w] = 1
    if k in ('gringo',): T[:, :int(300*K)] = 0
    c = cv2.inpaint(c, cv2.dilate(T, np.ones((9, 9), 'uint8')), 7, cv2.INPAINT_TELEA)
    im = Image.fromarray(c); f = im.crop([int(v*K) for v in (fx, fy, fx+fl, fy+fl)]).resize((260, 260), Image.LANCZOS)
    sv(tondo(im.resize((840, 603), Image.LANCZOS), 26), 'x_'+k); sv(f, 'fx_'+k)
# ruoli: nella striscia bassa, al posto dell'inglese, l'obiettivo
R = apri('929558DEE'); OB = {'sceriffo': (0, 0, 'ELIMINA FUORILEGGE|E RINNEGATI'), 'vice': (1, 0, 'PROTEGGE|LO SCERIFFO'), 'fuorilegge': (0, 1, 'ELIMINANO|LO SCERIFFO'), 'rinnegato': (0, 2, "DEVE RESTARE|L'ULTIMO")}
ft = os.path.join(Q, 'assets/font/Rye-Regular.ttf')
for k, (cx, cy, t) in OB.items():
    im = R.crop((cx*764, cy*1057, cx*764+764, cy*1057+1057)); a = np.array(im)
    M = np.zeros(a.shape[:2], 'uint8'); cv2.fillPoly(M, [np.array([(112, 896), (650, 826), (664, 930), (120, 984)])], 255)
    col = {'sceriffo': (240, 214, 60), 'vice': (240, 214, 60), 'fuorilegge': (236, 230, 220), 'rinnegato': (240, 96, 70)}[k]
    a[M > 0] = (18, 14, 12); im = Image.fromarray(a); L = Image.new('RGBA', (1200, 300), (0, 0, 0, 0)); d = ImageDraw.Draw(L); rr = t.split('|')
    c = 70
    while max(d.textlength(x, font=ImageFont.truetype(ft, c)) for x in rr) > 505: c -= 1
    c = min(c, 48); F = ImageFont.truetype(ft, c)
    for j, x in enumerate(rr): d.text((600, 150+(j-.5)*c*1.02), x, font=F, fill=col, anchor='mm')
    L = L.rotate(6.2, Image.BICUBIC); im.paste(L, (388-600, 906-150), L)
    sv(tondo(im.resize((560, 775), Image.LANCZOS), 28), 'q_'+k)
sv(tondo(apri('BE165B0DD').resize((560, 775), Image.LANCZOS), 28), 'd_dadi')
# logo ritagliato dal legno
b = np.array(apri('C5F0B7F2B')); h = cv2.cvtColor(b, cv2.COLOR_RGB2HSV); r = b.astype(int)
m = ((r.max(2) < 62) | ((r[..., 0] > 150) & (r[..., 1] < 70)) | ((r.min(2) > 150) & (h[..., 1] < 60))).astype('uint8')
m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5))); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9)))
n, l, st, _ = cv2.connectedComponentsWithStats(m); O = np.isin(l, [j for j in range(1, n) if st[j, 4] > 9000]).astype('uint8')
cc, _ = cv2.findContours(O, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); M = np.zeros_like(O); cv2.drawContours(M, cc, -1, 255, -1); M = cv2.GaussianBlur(M, (0, 0), 1.1)
im = Image.fromarray(b).convert('RGBA'); im.putalpha(Image.fromarray(M)); im = im.crop(Image.fromarray(M).point(lambda v: 255*(v > 60)).getbbox()); sv(im, 'logo_dadi', 92)
# facce dei dadi: simbolo originale su un dado color avorio
D = apri('AEFE3FBC4'); S = {'2': (0, 1, 0), 'freccia': (1, 1, 0), '1': (2, 1, 0), 'dinamite': (0, 2, 180), 'gatling': (1, 2, 0), 'birra': (2, 2, 180)}
def dado():
    N = 640; im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((4, 4, N-5, N-5), 118, fill=(196, 176, 138, 255)); d.rounded_rectangle((10, 8, N-11, N-26), 112, fill=(238, 226, 200, 255))
    g = Image.new('L', (N, N), 0); ImageDraw.Draw(g).ellipse((46, 40, N-46, N-56), fill=255); g = g.filter(ImageFilter.GaussianBlur(26)); im.paste((250, 243, 226, 255), (0, 0), g); return im
for k, (cx, cy, rot) in S.items():
    s = D.crop((cx*367, cy*367, cx*367+366, cy*367+366)).rotate(rot); a = np.array(s).astype('float32'); al = np.clip((255-a.min(2)-22)/70, 0, 1)
    if k == 'birra': pass
    s = Image.fromarray(np.dstack([np.clip(a*.94, 0, 255), al*255]).astype('uint8'), 'RGBA'); bb = s.split()[3].point(lambda v: 255*(v > 120)).getbbox(); s = s.crop(bb); z = 430/max(s.size); s = s.resize((int(s.width*z), int(s.height*z)), Image.LANCZOS)
    im = dado(); im.alpha_composite(s, ((640-s.width)//2, (628-s.height)//2)); sv(im.resize((256, 256), Image.LANCZOS), 'y_'+k, 92)
sv(dado().resize((256, 256), Image.LANCZOS), 'y_vuoto', 92)
# segnalino freccia, senza la tela
F = np.array(apri('A17F2E5B2')); F = cv2.bilateralFilter(F, 9, 60, 9); h = cv2.cvtColor(F, cv2.COLOR_RGB2HSV); m = ((h[..., 1] > 62) | (F.max(2) < 95)).astype('uint8')
m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((13, 13))); n, l, st, _ = cv2.connectedComponentsWithStats(m); j = 1+np.argmax(st[1:, 4]); m = (l == j).astype('uint8')
cc, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); M = np.zeros_like(m); cv2.drawContours(M, cc, -1, 255, -1); M = cv2.GaussianBlur(cv2.erode(M, np.ones((3, 3))), (0, 0), 1.5)
im = Image.fromarray(F).convert('RGBA'); im.putalpha(Image.fromarray(M)); im = im.rotate(-14.5, Image.BICUBIC, expand=True); im = im.crop(im.split()[3].getbbox())
im = im.resize((im.width, int(im.height*1.75)), Image.LANCZOS); q = Image.new('RGBA', (im.width+60, im.width+60), (0, 0, 0, 0)); q.paste(im, (30, (q.height-im.height)//2)); im = q     # piu' corposa: sul tavolo e' piccola
a = np.array(im).astype('float32'); a[..., :3] = np.clip(a[..., :3]*1.25+12, 0, 255); im = Image.fromarray(a.astype('uint8'))
b = im.split()[3].filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2)); q = Image.new('RGBA', im.size, (250, 236, 200, 0)); q.putalpha(b); q.alpha_composite(im); im = q
im = im.rotate(45, Image.BICUBIC, expand=True); im = im.crop(im.split()[3].getbbox()); im = im.resize((200, 200), Image.LANCZOS); sv(im, 't_freccia', 92)
