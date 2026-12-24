"""Scrive dati/carte.json (letto da Godot e dai telefoni) da dati_carte.py"""
import json, os, dati_carte as d
q = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = {
 'mazzo': [[c['t'], c['v'], c['s'], c['e']] for c in d.MAZZO],
 'tipi': {k: {'n': v[0], 'b': v[1], 'd': v[2]} for k, v in d.T.items()},
 'armi': d.PORTATA,
 'pers': {k: {'n': v[1], 'v': v[2], 'e': v[3], 'd': v[4]} for k, v in d.P.items()},
 'eventi': {k: {'n': v[1], 'm': v[2], 'd': v[4]} for k, v in d.E.items()},
 'equip': {k: {'n': v[1], 'c': v[2], 'b': v[3], 'q': v[4], 'd': v[6] or d.G_DESC[k]} for k, v in d.G.items()},
 'staz': {k: {'n': v[1], 'd': v[2]} for k, v in d.ST.items()},
 'loco': {k: {'n': v[1], 'd': v[2]} for k, v in d.LOCO.items()},
 'imp': {k: {'n': v[1], 'd': v[2]} for k, v in d.IMP.items()},
 'leg': {k: v[1] for k, v in d.LEG.items()},
 'ruoli': {k: {'n': v[1], 'd': v[2]} for k, v in d.R.items()},
}
json.dump(D, open(os.path.join(q, 'dati/carte.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
