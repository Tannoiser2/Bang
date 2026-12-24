class_name Ia
extends RefCounted
## I giocatori finti. Sanno solo quello che saprebbe una persona seduta al loro posto: il proprio ruolo, la propria
## mano, le carte in tavola e chi ha colpito chi (S.sosp: positivo = sembra un fuorilegge, negativo = sembra un vice).

var M: Motore
var rng := RandomNumberGenerator.new()      # separato da quello delle regole: non disturba il salvataggio

## quanto vale tenersi una carta
const VAL := {"bang": 5.0, "mancato": 6.0, "birra": 7.5, "panico": 5.5, "catbalou": 5.5, "diligenza": 8.0, "wellsfargo": 9.0, "gatling": 6.0, "duello": 4.5, "indiani": 4.5,
	"emporio": 4.0, "saloon": 3.5, "prigione": 4.5, "dinamite": 2.0, "barile": 7.0, "mirino": 6.0, "mustang": 6.5, "volcanic": 5.0, "schofield": 4.0, "remington": 5.0, "carabine": 5.5,
	"winchester": 6.0, "schivata": 7.0, "ritorno": 7.0, "pugno": 4.8, "springfield": 5.0, "ragtime": 4.6, "rissa": 4.6, "whisky": 5.0, "tequila": 3.8, "binocolo": 5.8, "riparo": 6.5,
	"placca": 6.6, "sombrero": 6.6, "cappello": 6.6, "bibbia": 7.0, "borraccia": 6.0, "ponyexpress": 8.0, "conestoga": 6.0, "cancan": 5.0, "howitzer": 6.0, "fuga": 5.0, "salvo": 4.0,
	"mira": 4.0, "ultimogiro": 6.5, "lemat": 5.0, "shotgun": 4.0, "tornado": 5.0, "poker": 5.0, "banditi": 5.0,
	"frusta": 5.5, "squaw": 5.6, "giulatesta": 7.0, "bomba": 5.0, "bandoliera": 5.5, "fusto": 6.5, "doppietta": 4.0, "cassa": 7.0, "bigfifty": 6.5, "ricarica": 4.0, "asso": 6.5, "freccia": 5.5, "colporapido": 5.6, "campanile": 4.5,
	"rotolacampo": 4.5, "carovana": 8.0, "buntline": 5.0, "ruggine": 3.5, "goccetto": 7.0, "grimaldello": 5.8, "flintlock": 5.4, "thunderer": 6.0,
	"cassaforte": 7.5, "prossima": 5.5, "ricercatissimi": 5.0, "scambio": 4.0, "saccosoldi": 4.0, "rapinatreno": 5.0, "mappa": 6.5, "coltello": 5.6, "tuttovapore": 4.0, "scansato": 7.2, "serbatoio": 6.0, "dragoon": 6.0, "cactus": 7.0, "rimborso": 6.5,
	"vpasseggeri": 6.5, "vletto": 6.0, "vcarbone": 5.5, "vposta": 7.0, "vprivato": 5.0, "vprigionieri": 6.0, "vcirco": 5.0, "vsalotto": 6.0, "vespresso": 7.0, "vbagagli": 6.5, "vlegname": -3.0, "vbestiame": 5.5, "vfantasma": 8.0, "vpanorama": 7.0, "vcoda": 6.0, "vristorante": 6.0}

func _init(m: Motore) -> void:
	M = m
	rng.randomize()

func val(p: int, c: int) -> float:
	var t := Dati.tipo(c)
	var v: float = VAL.get(t, 4.5)
	var g: Dictionary = M.G(p)
	if Dati.bordo(t) != "m" and M.in_campo(p, t) >= 0:
		v = 1.0
	if Dati.J["armi"].has(t) and int(Dati.J["armi"][t]) <= M.portata(p) and M.arma(p) != "" and t != "volcanic":
		v = 1.2
	if t == "birra" and g["vita"] <= 2:
		v = 9.5
	if t in ["mancato", "schivata"] and g["vita"] <= 2:
		v += 1.5
	if t == "bang" and (M.ab(p, "willy") or M.arma(p) == "volcanic"):
		v = 6.5
	if t in ["mancato"] and M.ab(p, "spencer"):
		v = 1.0
	return v + rng.randf() * .2

# ------------------------------------------------------------------ amici e nemici
## quanto p vuole colpire q: positivo = nemico, negativo = da proteggere
func odio(p: int, q: int) -> float:
	var S: Dictionary = M.S
	var io: String = S["g"][p]["ruolo"]
	var g: Dictionary = S["g"][q]
	if S["g"][p]["lato"] != "" and not S["g"][p]["vivo"]:
		io = S["g"][p]["lato"]
	var debole := .35 if g["vita"] <= 1 and g["vivo"] else 0.0
	if not g["vivo"]:
		debole = -.8          # contro un fantasma si sprecano i colpi
	if S["wws"] == "wildwest":
		return 1.0 + debole
	if S["tre"]:
		var preda: String = {"vice": "rinnegato", "rinnegato": "fuorilegge", "fuorilegge": "vice"}[io]
		return (1.6 if g["ruolo"] == preda else .7) + debole
	var vivi: Array = M.in_gioco()
	var r: String = g["ruolo"] if g["scoperto"] else ""
	var s: float = clamp(S["sosp"][q] / 1.5, -1.0, 1.0)
	var mio: float = S["ost"][q][p]
	match io:
		"sceriffo":
			if r != "":
				return (1.6 if r != "vice" else -1.5) + debole
			var fuori := _nascosti(["fuorilegge", "rinnegato"])
			var buoni := _nascosti(["vice"])
			if buoni == 0:
				return 1.4 + debole
			return .15 + s * 1.3 + mio * .3 + (debole if s > 0 else -debole) + float(fuori - buoni) * .06
		"vice":
			if r == "sceriffo":
				return -3.0
			if r != "":
				return (1.6 if r != "vice" else -1.5) + debole
			if _nascosti(["vice"]) <= 1:
				return 1.3 + debole
			return .2 + s * 1.3 + debole * s
		"fuorilegge":
			if r == "sceriffo":
				return 1.7 + debole * 2.0
			if r != "":
				return 1.2 if r == "vice" else (.6 if r == "rinnegato" else -.6)
			return -s * .9 + mio * .15 - .1
		_:
			if vivi.size() == 2:
				return 2.0
			var fl := _nascosti(["fuorilegge"])
			if r == "sceriffo":
				return -1.6 if fl > 0 or vivi.size() > 2 else 2.0
			# il Rinnegato tiene in equilibrio le due parti: prima i fuorilegge, poi i vice
			if fl > 0:
				return .35 + s * .9 + debole * .5
			return 1.2 + debole

## quanti ruoli di quel tipo sono ancora in gioco e coperti (si sa dal numero di giocatori)
func _nascosti(l: Array) -> int:
	var n := 0
	for r in Dati.RUOLI[M.S["n"]]:
		if r in l:
			n += 1
	for q in M.S["n"]:
		var g: Dictionary = M.S["g"][q]
		if g["scoperto"] and g["ruolo"] in l:
			n -= 1
	return max(0, n)

func somma(p: int) -> float:
	var t := 0.0
	for q in M.da_qui(p, false):
		var h := odio(p, q)
		if h < -2.0 and M.G(q)["vita"] <= 2:
			h *= 2.0
		t += h
	return t

func migliore(p: int, l: Array, verso := 1.0) -> int:
	var m: int = l[0]
	var mv := -999.0
	for q in l:
		var v: float = (odio(p, q) if q != p else -1.2) * verso + rng.randf() * .1
		if v > mv:
			mv = v
			m = q
	return m

# ------------------------------------------------------------------ risposte
func scegli(p: int) -> Array:
	var d: Dictionary = M.S["dom"][p]
	var r := _scegli(p, d)
	return r if not r.is_empty() else _ripiego(d)

func _ripiego(d: Dictionary) -> Array:
	var l := []
	for o in d["opz"]:
		if not o.get("sola", false) and l.size() < int(d["min"]):
			l.append(o["k"] + (">%d" % o["b"][0] if o.has("b") else ""))
	return l

func _carta(o: Dictionary) -> int:
	if o.has("c"):
		return o["c"]
	return int(o["k"].substr(1)) if o["k"].substr(0, 1) == "c" and o["k"].substr(1).is_valid_int() else -1

func _peggiori(p: int, d: Dictionary, n: int) -> Array:
	var l := []
	for o in d["opz"]:
		if _carta(o) >= 0:
			l.append([val(p, _carta(o)), o["k"]])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, n).map(func(x): return x[1])

func _migliori(p: int, d: Dictionary, n: int) -> Array:
	var l := []
	for o in d["opz"]:
		if _carta(o) >= 0:
			l.append([-val(p, _carta(o)), o["k"]])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, n).map(func(x): return x[1])

func _tipo_img(i: String) -> String:
	return Dati.tipo(int(i.substr(1))) if i.substr(0, 1) == "c" and i.substr(1).is_valid_int() else ""

func _ha(d: Dictionary, k: String) -> bool:
	return d["opz"].any(func(o): return o["k"] == k)

func _scegli(p: int, d: Dictionary) -> Array:
	var g: Dictionary = M.G(p)
	match d["tipo"]:
		"turno":
			return _turno(p, d)
		"difesa":
			var l := []
			for o in d["opz"]:
				if not o.get("sola", false):
					var c := _carta(o)
					l.append([val(p, c) - (4.0 if c in g["gioco"] else 0.0), o["k"]])
			l.sort_custom(func(a, b): return a[0] < b[0])
			if l.size() >= int(d["max"]) and l.size() >= int(d["min"]):
				if int(d["max"]) > 1 and g["vita"] > 3 and rng.randf() < .5:
					return ["no"]
				return l.slice(0, int(d["max"])).map(func(x): return x[1])
			for o in d["opz"]:
				if o.get("sola", false) and o["k"] != "no":
					return [o["k"]]
			return ["no"]
		"rispondi", "evita", "rimbalzo", "lemonade":
			if d["tipo"] == "evita" and g["vita"] > 2 and rng.randf() < .35:
				return ["no"]
			var l := _peggiori(p, d, 1)
			if d["tipo"] == "lemonade" and val(p, int(l[0].substr(1))) > 5.5 and g["vita"] > 2:
				return ["no"]
			return l
		"morte":
			return [d["opz"][0]["k"]]
		"salvo":
			var chi := -1
			for q in M.S["n"]:
				if q != p and M.nome(q) in d["t"]:
					chi = q
			return _peggiori(p, d, 1) if chi >= 0 and odio(p, chi) < -.2 else ["no"]
		"premio":
			return ["mazzo"]
		"evade":
			return _peggiori(p, d, 1)
		"devia":
			return _peggiori(p, d, 1)
		"cambia":
			var l := _peggiori(p, d, 1)
			return l if val(p, int(l[0].substr(1))) < 4.8 else ["no"]
		"risparmia":
			var m := "no"
			var mv := -.3
			for o in d["opz"]:
				if o.has("g") and odio(p, o["g"]) < mv:
					mv = odio(p, o["g"])
					m = o["k"]
			return [m]
		"regala":
			var l := []
			for o in d["opz"]:
				l.append(o["g"])
			return ["g%d" % (p if p in l and "vfantasma" in _tipo_img(d["img"]) else migliore(p, l, -1.0))]
		"regalo", "oregon", "mappa", "vagone":
			if d["tipo"] == "oregon":
				return ["si"] if g["mano"].size() >= 2 else ["no"]
			if d["tipo"] == "mappa":
				var l := _peggiori(p, d, 1)
				return l if val(p, int(l[0].substr(1))) < 5.0 else ["no"]
			if d["tipo"] == "vagone":
				return [d["opz"][0]["k"]]
			return ["no"]
		"potenzia":
			return ["si"] if d["img"] == "" or rng.randf() < .75 else ["no"]
		"potenzia_n":
			return [d["opz"][-1]["k"]]
		"potenzia_g":
			for o in d["opz"]:
				if o.has("g") and odio(p, o["g"]) > .4:
					return [o["k"]]
			return ["no"]
		"arma", "preacher":
			return ["si"]
		"paga", "carica":
			var m := ""
			var mv := -99.0
			for o in d["opz"]:
				var v := 3.0 + rng.randf()
				if o["k"] != "pg" and _carta(o) >= 0:
					v = VAL.get(Dati.tipo(_carta(o)), 4.0) - 1.5 * int(M.S["car"].get(_carta(o), 0))
					if d["tipo"] == "paga":
						v = -v
				if v > mv:
					mv = v
					m = o["k"]
			return [m]
		"rotola":
			var h := odio(p, d["chi"]) if d["chi"] != p else -2.0
			return ["si"] if (d["ok"] and h > .8) or (not d["ok"] and h < -1.0) else ["no"]
		"canton":
			var m: String = d["opz"][0]["k"]
			for o in d["opz"]:
				if o.has("di") and o["di"] != p and odio(p, o["di"]) > .2 and Dati.tipo(_carta(o)) != "vlegname":
					m = o["k"]
			return [m]
		"vapore":
			return ["2"] if g["vita"] > 3 or M.S["tr"]["loco"] == "leland" else ["0"]
		"cedi":
			return _peggiori(p, d, 1)
		"rapina":
			var x := -1
			for o in d["opz"]:
				x = o.get("x", x)
			var difese: int = M._mancati(p).size()
			return ["bang"] if (difese > 0 and g["vita"] > 1) or (g["vita"] > 3 and VAL.get(Dati.tipo(x), 4.0) > 6.4) else ["scarto"]
		"impresa":
			return [d["opz"][0]["k"]]
		"vanta", "togli":
			var l := []
			for o in d["opz"]:
				if o["k"] != "no":
					l.append(o["k"])
			# le Imprese facili si tengono per compierle davvero
			for k in l:
				if d["tipo"] == "vanta" and k in ["scrugs", "banda", "mille", "orgoglio", "rapida"]:
					return [k]
			return [l[rng.randi_range(0, l.size() - 1)]]
		"eccesso", "scarta", "dai", "claus", "poker":
			return _peggiori(p, d, int(d["min"]))
		"ranch":
			var l := []
			for o in d["opz"]:
				if _carta(o) >= 0 and val(p, _carta(o)) < 4.0:
					l.append(o["k"])
			return l if not l.is_empty() else ["no"]
		"banditi":
			if g["vita"] > 2 and g["mano"].size() <= 2:
				return ["no"]
			return _peggiori(p, d, int(d["min"]))
		"kit", "emporio", "poker2":
			return _migliori(p, d, int(d["max"]))
		"estrai":
			var voglio: String = {"Barile": "C", "Jourdonnais": "C", "Prigione": "C", "Vendetta": "C", "Don Bell": "CQ", "Helena Zontero": "CQ", "Colorado Bill": "P", "Bomba": "CQ", "Vagone ristorante": "C", "Cactus": "CQ", "Julie Cutter": "CQ"}.get(d["tit"], "CQF")
			for o in d["opz"]:
				var c := _carta(o)
				if M.seme(c) in voglio or (d["tit"] == "Dinamite" and Dati.valore(c) > 9):
					return [o["k"]]
			return [d["opz"][0]["k"]]
		"prima":
			var l := []
			for o in d["opz"]:
				if o.has("g"):
					l.append(o["g"])
			if not l.is_empty():
				var q := migliore(p, l)
				return ["g%d" % q] if odio(p, q) > 0 else ["mazzo"]
			return ["scarti"] if val(p, M.S["scarti"][-1]) > 5.4 else ["mazzo"]
		"pat":
			var m := "no"
			var mv := 7.0
			for o in d["opz"]:
				if o.has("di") and o["di"] != p and odio(p, o["di"]) > 0:
					var v := val(p, _carta(o)) + odio(p, o["di"])
					if v > mv and not (Dati.tipo(_carta(o)) in ["prigione", "dinamite", "serpente", "taglia"]):
						mv = v
						m = o["k"]
			return [m]
		"quale":
			var m := ""
			var mv := -99.0
			for o in d["opz"]:
				var v := 4.0
				if o["k"] != "mano":
					var t := Dati.tipo(_carta(o))
					v = {"prigione": -5.0, "dinamite": -3.0, "bomba": -5.0, "vlegname": -5.0, "serpente": -5.0, "taglia": -4.0, "fantasma": 9.0}.get(t, VAL.get(t, 4.0))
				v += rng.randf()
				if v > mv:
					mv = v
					m = o["k"]
			return [m]
		"bersaglio", "vera":
			if d["tipo"] == "vera":
				return [d["opz"][rng.randi_range(0, d["opz"].size() - 1)]["k"]]
			var l := []
			for o in d["opz"]:
				l.append(o["g"])
			var amico: bool = d["img"] == "g_bicchierino"
			return ["g%d" % migliore(p, l, -1.0 if amico else 1.0)]
		"fratelli":
			for o in d["opz"]:
				if o.has("g") and odio(p, o["g"]) < -1.0 and g["vita"] > 3 and M.G(o["g"])["vita"] <= 2:
					return [o["k"]]
			return ["no"]
		"identita":
			return ["si"] if g["vita"] <= 1 else ["no"]
		"deck":
			return ["si"] if rng.randf() < .4 else ["no"]
		"liquore":
			return ["si"] if g["vita"] <= 2 else ["no"]
		"evelyn":
			var n := 0
			for q in M.a_tiro(p):
				if odio(p, q) > .5:
					n += 1
			return [str(min(n, d["opz"].size() - 1))] if g["mano"].size() >= 3 else ["0"]
		"manette":
			var c := {"P": 0.0, "C": 0.0, "Q": 0.0, "F": 0.0}
			for x in g["mano"]:
				c[M.seme(x)] += val(p, x) + (3.0 if Dati.tipo(x) == "bang" else 0.0)
			var m := "P"
			for k in c:
				if c[k] > c[m]:
					m = k
			return [m]
		"dorothy", "peyote", "pers":
			return [d["opz"][rng.randi_range(0, d["opz"].size() - 1)]["k"]]
	return []

# ------------------------------------------------------------------ il proprio turno
func _turno(p: int, d: Dictionary) -> Array:
	var g: Dictionary = M.G(p)
	var scelta := "fine"
	var mv := 0.0
	var tot := somma(p)
	var bang := 0
	for c in g["mano"]:
		if Dati.tipo(c) == "bang":
			bang += 1
	for o in d["opz"]:
		if o["k"] == "fine":
			continue
		var b := -1
		var h := 0.0
		var amici: bool = "bicchierino" in o.get("img", "") or (o.has("c") and Dati.tipo(o["c"]) in ["tequila", "fantasma"] and o["k"].substr(0, 1) == "c")
		if o.has("b"):
			b = migliore(p, o["b"], -1.0 if amici else 1.0)
			h = odio(p, b) if b != p else -1.2
			if amici:
				h = -h
		var v := _voto(p, o, h, tot, bang)
		if v > 0:
			v += rng.randf() * .3
		if v > mv:
			mv = v
			scelta = o["k"] + (">%d" % b if b >= 0 else "")
	if scelta == "fine" and not _ha(d, "fine"):       # Legge del West: qualcosa va giocato
		for o in d["opz"]:
			if o.get("c", -1) == M.S["legge"]:
				return [o["k"] + (">%d" % migliore(p, o["b"]) if o.has("b") else "")]
		return []
	return [scelta]

func _voto(p: int, o: Dictionary, h: float, tot: float, bang: int) -> float:
	var g: Dictionary = M.G(p)
	var k: String = o["k"]
	var ini := k.substr(0, 1)
	var manca: int = g["max"] - g["vita"]
	if ini == "i" or ini == "j":
		match k.substr(2):
			"frontiera": return 4.0 if g["mano"].size() <= 1 else 0.0
			"senzanome": return 2.6 if g["vita"] >= 3 else 0.0
			"eroe": return 2.5
			"collo": return 2.4 if g["vita"] >= 3 else 0.0
			"azzardo", "compagnia": return 2.8
		return 9.5
	if o.has("tr"):
		var t := Dati.tipo(int(o["img"].substr(1)))
		var v: float = VAL.get(t, 5.0)
		if t == "vlegname":
			v = 3.0
		return v - 1.0 if v > 2 and (ini == "z" or g["mano"].size() >= 2) and not (manca >= 2 and "Tombrock" in o["t"]) else 0.0
	if o.has("c") and ini == "o":
		match Dati.tipo(o["c"]):
			"frusta", "grimaldello": return 5.5 + h if h > .3 else 0.0
			"fusto": return 8.0 if g["vita"] <= 2 else 4.0
			"asso": return 7.0
			"bandoliera": return 4.6 if bang > 0 and not M.puo_bang(p) and M.a_tiro(p).any(func(q): return odio(p, q) > .3) else 0.0
			"campanile": return 4.4 if bang > 0 and M.puo_bang(p) and not M.a_tiro(p).any(func(q): return odio(p, q) > .5) else 0.0
		return 0.0
	if o.has("c") and ini == "w":
		var t := Dati.tipo(o["c"])
		if o.has("b"):
			if t == "vletto":
				return 3.4 + h if h > .6 and M._blu(p, o["c"]).any(func(c): return val(p, c) < 3.0) else 0.0
			return 5.0 + h if h > .3 else 0.0
		match t:
			"vcarbone", "vposta", "vsalotto", "vbestiame": return 8.0
			"vcirco": return 5.0 if tot > .3 else 0.0
			"vespresso": return 1.0 if g["mano"].size() <= 1 else 0.0
		return 0.0
	if o.has("c"):
		var t := Dati.tipo(o["c"])
		match ini:
			"b":
				return 3.0 + h if h > .2 and val(p, o["c"]) < 6.3 else 0.0
			"f":
				return 3.2 + h if h > .2 else 0.0
			"r":
				return 4.2 + tot * .3 if tot > .6 and bang > 1 else 0.0
			"m":
				return 4.6 + h if h > .4 else 0.0
			"p":
				return 5.0 if manca == 0 or (g["vita"] > 2 and g["pep"] < 4) else 0.0
		match t:
			"bang", "pugno", "tomahawk", "sventagliata", "pepperbox", "derringer", "pugnale", "fucile":
				return 4.0 + h + (.4 if t != "bang" else 0.0) if h > .2 else 0.0
			"colporapido", "flintlock", "freccia", "coltello":
				return 4.6 + h if h > .2 else 0.0
			"rapinatreno":
				return 4.2 + h if h > .4 else 0.0
			"squaw":
				return 6.0 + h if h > .15 else 0.0
			"saccosoldi":
				return 5.0 + h if h > .3 or not o.has("b") else 0.0
			"scambio":
				return 3.5 if h > .5 and _conviene_scambio(p, migliore(p, o["b"])) else 0.0
			"carovana", "prossima", "serbatoio":
				return 9.5
			"goccetto":
				return 9.0
			"ricarica":
				return 6.0
			"ruggine":
				return 5.5 if tot > 0 else 3.0
			"ricercatissimi":
				return 5.0 if g["vita"] > 1 else 0.0
			"tuttovapore":
				return 3.2 if g["vita"] > 2 else 0.0
			"bomba":
				return 6.4 + h if h > .4 else 0.0
			"springfield":
				return 3.6 + h if h > .5 and g["mano"].size() > 2 else 0.0
			"panico", "conestoga":
				return 6.5 + h if h > .15 else 0.0
			"catbalou", "cancan":
				return 6.0 + h if h > .15 else 0.0
			"ragtime":
				return 5.0 + h if h > .4 and g["mano"].size() > 2 else 0.0
			"rissa":
				return 5.0 + tot * .3 if tot > .3 and g["mano"].size() > 2 else 0.0
			"diligenza", "wellsfargo", "ponyexpress":
				return 10.0
			"tornado":
				return 4.4
			"gatling", "howitzer":
				return 5.2 + tot * .4 if tot > .2 else 0.0
			"indiani", "banditi":
				return 5.0 + tot * .4 if tot > .2 else 0.0
			"poker":
				return 5.6
			"duello":
				return 4.4 + h + bang * .3 if h > .4 and (bang > 0 or g["vita"] > 3) else 0.0
			"emporio":
				return 4.2
			"saloon":
				return 6.0 if manca > 0 and (g["vita"] <= 2 or tot < 0) else 0.0
			"birra":
				return 11.0 if g["vita"] <= 2 else (6.2 if g["mano"].size() > M.limite(p) else (3.0 if manca >= 2 else 0.0))
			"whisky":
				return 9.0 if manca >= 2 and g["mano"].size() > 1 else 0.0
			"borraccia", "ultimogiro":
				return 8.0 if manca > 0 else 0.0
			"tequila":
				return 5.0 if h > .9 and g["mano"].size() > 1 else 0.0
			"barile", "mustang", "riparo", "mirino", "binocolo":
				return 9.0
			"fantasma":
				return 7.0 if h > .5 else 0.0
			"prigione":
				return 7.0 + h if h > .3 else 0.0
			"serpente", "taglia":
				return 6.4 + h if h > .3 else 0.0
			"dinamite":
				return 5.0 if g["vita"] >= 4 and rng.randf() < .6 else 0.0
		if Dati.J["armi"].has(t):
			var pt := int(Dati.J["armi"][t])
			if t == "volcanic":
				var vicini := M.da_qui(p, false).any(func(q): return M.dist(p, q) <= 1 and odio(p, q) > .3)
				return 8.0 if vicini and bang >= 2 and not M.ab(p, "willy") else (3.0 if M.arma(p) == "" and bang >= 2 else 0.0)
			if M.arma(p) == "":
				return 8.5
			return 8.4 if pt > M.portata(p) and not (M.arma(p) == "volcanic" and bang >= 2) else 0.0
		if Dati.bordo(t) in ["v", "a", "b"]:
			return 7.5
		return 0.0
	if ini == "x":
		return 3.4 if g["pep"] >= int(o["costo"]) + 2 and odio(p, int(k.substr(1).split("_")[0])) > .6 else 0.0
	if ini == "e" and o.has("costo"):
		var e: String = o["img"].substr(2)
		if ":birra" in k:
			return 9.0 if g["vita"] <= 2 else 0.0
		if ":emporio" in k:
			return 0.0
		if e == "bicchierino":
			return 6.0 if h > 1.0 else 0.0
		if e == "rhum":
			return 9.0 if manca >= 2 else 0.0
		if e == "corsaoro":
			return 9.0
		if o.has("b"):
			return 4.8 + h if h > .4 else 0.0
		return 7.0
	match k:
		"zippy":
			return 2.0
		"canton":
			return 6.0
		"mexicali", "sidbang":
			return 5.0 + h if h > .3 else 0.0
		"bass":
			return 3.2 if g["mano"].size() > M.limite(p) else 0.0
		"ringo":
			return 5.0
		"rosel":
			return 3.6 + h if h > .4 and M._blu(p).any(func(c): return val(p, c) < 3.0) else 0.0
		"cecchino":
			return 3.0 + h if h > .8 and bang >= 2 else 0.0
		"rimbalzo":
			return 3.1 + h if h > .6 and bang >= 2 else 0.0
		"sid":
			return 8.0 if g["vita"] <= 2 or g["mano"].size() > M.limite(p) + 1 else 0.0
		"chuck":
			return 4.0 if g["vita"] >= 3 and g["mano"].size() < 3 else 0.0
		"jose":
			return 3.6
		"doc":
			return 3.0 + h if h > .4 and g["mano"].size() >= 4 else 0.0
		"flint":
			return 6.0 if h > 0.0 and not g["mano"].is_empty() else 0.0
		"will":
			return 0.0
		"lee":
			return 3.6 + h if h > .4 or (not o.has("b") and M.S["ultima"] in ["diligenza", "wellsfargo"]) else 0.0
		"jacky":
			return 4.0 + h if h > .4 else 0.0
		"raddie", "setaccio":
			return 5.0 if g["pep"] >= 1 else 0.0
		"zaino":
			return 8.0 if g["vita"] <= 2 else 4.0
		"josh":
			return 3.0
	return 0.0

func _conviene_scambio(p: int, q: int) -> bool:
	for x in M._scambi(p, q):
		if VAL.get(Dati.tipo(x[1]), 4.0) > VAL.get(Dati.tipo(x[0]), 4.0) + 1.0:
			return true
	return false
