class_name MotoreDadi
extends Motore
## Le regole di «BANG! The Dice Game». Domande, scene, risposte e salvataggi sono quelli di Motore: qui c'e' solo il gioco.

const FACCE := ["freccia", "dinamite", "1", "2", "birra", "gatling"]
const MUCCHIO := 9
const PREDA := {"vice": "rinnegato", "rinnegato": "fuorilegge", "fuorilegge": "vice"}

var copione := []          # tutorial: facce gia' decise, lancio per lancio

func nuova(giocatori: Array, opz: Dictionary, seme := 0, prep := {}) -> void:
	Dati.prepara()
	if seme == 0:
		seme = randi_range(1, 2000000000)
	rng.seed = seme
	par = {"g": giocatori.duplicate(true), "opz": opz.duplicate(true), "seme": seme, "v": VERSIONE, "gioco": "dadi"}
	storico = []
	ia = IaDadi.new(self)
	var n := giocatori.size()
	var ruoli: Array = prep.get("ruoli", mescola(Dati.RUOLI[n].duplicate()))
	var pp: Array = mescola(Dati.D["pers"].keys())
	copione = prep.get("dadi", []).duplicate(true)
	var g := []
	for i in n:
		g.append({"nome": giocatori[i]["nome"], "uid": giocatori[i].get("uid", ""), "slot": int(giocatori[i].get("slot", -1)), "bot": bool(giocatori[i].get("bot", false)),
			"ruolo": ruoli[i], "scoperto": ruoli[i] == "sceriffo" or n == 3, "pers": prep["pers"][i] if prep.has("pers") else pp.pop_back(),
			"vita": 0, "max": 0, "frecce": 0, "vivo": true, "fant": false, "ombra": false, "lato": "", "leg": false})
	S = {"n": n, "g": g, "ordine": range(n), "esp": [], "tre": n == 3, "turno": -1, "fase": "ruoli", "giro": 0, "capo": 0, "mucchio": MUCCHIO,
		"dadi": [], "tenuti": [], "usati": [], "lanci": 0, "maxl": 3, "ora": -1, "mire": [], "wws": "",
		"dom": vuoto(n, null), "qid": 0, "scena": {"k": "", "id": 0}, "log": [], "banco": [], "vince": "", "vincono": [], "motivo": "", "sosp": vuoto(n, 0.0), "stat": []}
	for i in n:
		S["stat"].append({"colpi": 0, "danni": 0, "uccisi": 0, "birre": 0})
		if ruoli[i] == ("vice" if n == 3 else "sceriffo"):
			S["capo"] = i
	var scelta := bool(opz.get("due", false)) and pp.size() >= n and not prep.has("pers")
	_partita(prep, pp if scelta else [])

func P(p: int) -> Dictionary:
	return Dati.D["pers"][S["g"][p]["pers"]]

func e(p: int, k: String) -> bool:
	return S["g"][p]["pers"] == k

func ruolo_visto(p: int) -> String:
	return S["g"][p]["ruolo"]

func _vita_max(p: int) -> void:
	var g: Dictionary = S["g"][p]
	g["max"] = int(P(p)["v"]) + (2 if g["ruolo"] == "sceriffo" else 0)
	g["vita"] = g["max"]

func _partita(prep: Dictionary, pp: Array) -> void:
	var n: int = S["n"]
	for i in n:
		_vita_max(i)
	if not pp.is_empty():
		var q := {}
		for i in n:
			var a: String = S["g"][i]["pers"]
			var b: String = pp.pop_back()
			q[i] = {"tipo": "pers", "tit": "Scegli il personaggio", "t": "Sei %s. Con quale personaggio vuoi giocare?" % _il_ruolo(S["g"][i]["ruolo"]),
				"opz": [{"k": a, "t": Dati.D["pers"][a]["n"], "img": "x_" + a}, {"k": b, "t": Dati.D["pers"][b]["n"], "img": "x_" + b}], "min": 1, "max": 1, "img": ""}
		var r := await chiedi_molti(q)
		for i in n:
			S["g"][i]["pers"] = r[i][0]
			_vita_max(i)
	elif not prep.get("salta_ruoli", false):
		var q := {}
		for i in n:
			q[i] = {"tipo": "visto", "tit": "Il tuo ruolo", "t": "Guarda il tuo ruolo e il tuo personaggio, poi conferma.", "opz": [{"k": "ok", "t": "HO VISTO"}], "min": 1, "max": 1, "img": ""}
		await chiedi_molti(q)
	S["fase"] = "gioco"
	dico("Comincia la partita: %s tira per primo." % nome(S["capo"]))
	var p: int = S["capo"]
	S["giro"] = 1
	while true:
		await turno_di(p)
		for k in n:
			p = (p + 1) % n
			if p == S["capo"]:
				S["giro"] += 1
			if S["g"][p]["vivo"]:
				break

# ------------------------------------------------------------------ posti
## distanza in posti fra chi e' ancora in gioco (dalla parte piu' corta)
func posti(a: int, b: int) -> int:
	var l := in_gioco()
	var d: int = abs(l.find(a) - l.find(b))
	return min(d, l.size() - d)

func bersagli(p: int, faccia: String) -> Array:
	var l := in_gioco()
	var dd := [int(faccia)] if l.size() > 3 else [1]
	if e(p, "janet") and l.size() > 3:
		dd = [1, 2]
	elif e(p, "rose"):
		dd = [dd[0], dd[0] + 1]
	return l.filter(func(q): return q != p and posti(p, q) in dd)

func _opz_posti(l: Array) -> Array:
	return l.map(func(q): return {"k": "g%d" % q, "t": nome(q), "g": q})

func quanti(f: String) -> int:
	return S["dadi"].count(f)

func soglia_gatling(p: int) -> int:
	return 2 if e(p, "willy") else 3

# ------------------------------------------------------------------ turno
func turno_di(p: int) -> void:
	S["turno"] = p
	S["dadi"] = []
	S["tenuti"] = []
	S["usati"] = []
	S["mire"] = []
	S["ora"] = -1
	S["lanci"] = 0
	S["maxl"] = 4 if e(p, "lucky") else 3
	await mostra("turno", {"p": p, "t": "Turno di %s" % nome(p)}, 1.3)
	if e(p, "sid") and in_gioco().any(func(q): return S["g"][q]["vita"] < S["g"][q]["max"]):
		var r := await chiedi(p, "birra", "Sid Ketchum", "Chi guadagna 1 punto vita?", _opz_posti(da_qui(p)))
		await _cura(int(r[0].substr(1)), 1, p, -1)
	await chiedi(p, "lancia", "Tocca a te", "Tira i cinque dadi.", [{"k": "lancia", "t": "TIRA I DADI"}])
	var quali: Array = range(5)
	while true:
		_lancia(quali)
		await mostra("lancio", {"p": p, "l": quali, "t": ""}, 1.75)
		var nf: int = quali.filter(func(i): return S["dadi"][i] == "freccia").size()
		if nf > 0:
			await _prendi_frecce(p, nf)
			if not S["g"][p]["vivo"]:
				return
		if quanti("dinamite") >= 3 or S["lanci"] >= S["maxl"]:
			break
		var o := []
		for i in 5:
			if S["dadi"][i] != "dinamite" or e(p, "jack"):
				o.append({"k": "d%d" % i, "d": i, "t": Dati.D["facce"][S["dadi"][i]]["n"]})
		if o.is_empty():
			break
		var nl: int = o.size()
		o.append({"k": "tieni", "t": "BASTA COSÌ", "sola": true})
		var resta: int = S["maxl"] - S["lanci"]
		var r := await chiedi(p, "dadi", "Quali dadi tieni?", "Tocca i dadi da tenere: gli altri si ritirano. %s." % ("Hai ancora un lancio" if resta == 1 else "Hai ancora %d lanci" % resta), o, 1, nl)
		if r[0] == "tieni":
			break
		quali = range(5).filter(func(i): return ("d%d" % i) in r)
		S["tenuti"] = range(5).filter(func(i): return not (i in quali))
	await _applica(p)
	S["ora"] = -1

func _lancia(quali: Array) -> void:
	S["lanci"] += 1
	S["usati"] = [false, false, false, false, false]
	if S["dadi"].is_empty():
		S["dadi"] = ["1", "1", "1", "1", "1"]
	var c: Array = copione.pop_front() if not copione.is_empty() else []
	for k in quali.size():
		S["dadi"][quali[k]] = c[k] if k < c.size() else FACCE[rng.randi_range(0, 5)]

func _prendi_frecce(p: int, n: int) -> void:
	while n > 0 and S["g"][p]["vivo"]:
		var k: int = min(n, S["mucchio"])
		n -= k
		S["mucchio"] -= k
		S["g"][p]["frecce"] += k
		var t := "%s prende %s" % [nome(p), "una freccia" if k == 1 else "%d frecce" % k]
		dico(t + ".")
		await mostra("freccia", {"p": p, "n": k, "t": t}, 1.0)
		if S["mucchio"] == 0:
			await _indiani()

func _indiani() -> void:
	var l := []
	for q in in_gioco():
		var g: Dictionary = S["g"][q]
		var n: int = min(1, g["frecce"]) if e(q, "jourdonnais") else g["frecce"]
		if n > 0:
			l.append([q, n])
	dico("Ultima freccia: gli Indiani attaccano!")
	await mostra("indiani", {"l": l, "t": "Gli Indiani attaccano!"}, 2.3)
	for x in l:
		_togli(x[0], x[1])
	for g in S["g"]:
		g["frecce"] = 0
	S["mucchio"] = MUCCHIO
	await mostra("danni", {"l": l, "t": "Ognuno perde 1 punto vita per freccia"}, 1.5)
	await _morti(-1)

func _togli(p: int, n: int) -> void:
	S["g"][p]["vita"] = max(0, S["g"][p]["vita"] - n)

func _scarta_frecce(p: int, n: int) -> void:
	n = min(n, S["g"][p]["frecce"])
	S["g"][p]["frecce"] -= n
	S["mucchio"] += n

func _cura(q: int, n: int, da: int, dado: int) -> void:
	var g: Dictionary = S["g"][q]
	var v: int = min(n, g["max"] - g["vita"])
	g["vita"] += v
	if dado >= 0:
		S["stat"][da]["birre"] += 1
	var t := ("%s beve" % nome(q) if q == da else "%s offre da bere a %s" % [nome(da), nome(q)]) if dado >= 0 else "%s guadagna %s" % [nome(q), "1 punto vita" if v == 1 else "%d punti vita" % v]
	if v == 0:
		t += ", ma ha già tutti i punti vita"
	dico(t + ".")
	await mostra("cura" if v > 0 else "testo", {"p": q, "n": v, "a": da, "d": dado, "t": t}, 1.2)

# ------------------------------------------------------------------ i risultati
func _applica(p: int) -> void:
	var g: Dictionary = S["g"][p]
	S["tenuti"] = []
	if quanti("dinamite") >= 3:
		dico("Dinamite! %s perde 1 punto vita e il turno finisce." % nome(p))
		_segna("dinamite")
		await mostra("esplode", {"p": p, "t": "Tre dinamiti: il turno finisce"}, 1.5)
		await _colpisci({p: 1}, -1)
		if not g["vivo"]:
			return
	else:
		_segna("dinamite")
	var fr := quanti("freccia")
	if fr > 0:
		_segna("freccia")
	var colpi := range(5).filter(func(i): return S["dadi"][i] in ["1", "2"])
	var birre := range(5).filter(func(i): return S["dadi"][i] == "birra")
	var senza_mirini := colpi.is_empty()
	if not colpi.is_empty():
		var doppio := -1
		if e(p, "slab") and not birre.is_empty():
			var o := []
			var viste := []
			for i in colpi:
				if not (S["dadi"][i] in viste):
					viste.append(S["dadi"][i])
					o.append({"k": "x%d" % i, "t": "Raddoppia un " + S["dadi"][i]})
			o.append({"k": "no", "t": "No, tengo la Birra", "sola": true})
			var r := await chiedi(p, "slab", "Slab the Killer", "Vuoi usare una Birra per raddoppiare un colpo?", o)
			if r[0] != "no":
				doppio = int(r[0].substr(1))
				S["usati"][birre.pop_front()] = true
				dico("%s usa una Birra per raddoppiare un colpo." % nome(p))
		var danni := {}
		for i in colpi:
			var l := bersagli(p, S["dadi"][i])
			var a: int = l[0]
			S["ora"] = i
			if l.size() > 1:
				var r := await chiedi(p, "mira", "A chi spari?", "Mirino %s%s: scegli il bersaglio." % [S["dadi"][i], " doppio" if i == doppio else ""], _opz_posti(l), 1, 1, "y_" + S["dadi"][i])
				a = int(r[0].substr(1))
			_sospetta(p, a, l.size() > 1)
			S["mire"].append([i, a, 2 if i == doppio else 1])
			danni[a] = danni.get(a, 0) + (2 if i == doppio else 1)
		for x in S["mire"].duplicate():
			S["ora"] = x[0]
			S["usati"][x[0]] = true
			S["stat"][p]["colpi"] += 1
			dico("%s spara a %s%s." % [nome(p), nome(x[1]), " due volte" if x[2] == 2 else ""])
			await mostra("sparo", {"p": p, "a": x[1], "d": x[0], "n": x[2], "t": "%s spara a %s" % [nome(p), nome(x[1])]}, 1.0)
		S["mire"] = []
		S["ora"] = -1
		await _colpisci(danni, p)
		if not g["vivo"]:
			return
	var sete: bool = e(p, "jesse") and g["vita"] <= 4
	for i in birre:
		S["ora"] = i
		var q := p
		if in_gioco().any(func(x): return S["g"][x]["vita"] < S["g"][x]["max"]):
			var r := await chiedi(p, "birra", "Una Birra", "Chi beve? Guadagna %s." % ("1 punto vita, tu 2" if sete else "1 punto vita"), _opz_posti(da_qui(p)), 1, 1, "y_birra")
			q = int(r[0].substr(1))
			if q != p:
				S["sosp"][p] += -1.0 if S["g"][q]["ruolo"] == "sceriffo" else clampf(S["sosp"][q], -1, 1) * .4
		S["usati"][i] = true
		await _cura(q, 2 if q == p and sete else 1, p, i)
	S["ora"] = -1
	var ng := quanti("gatling")
	if ng >= soglia_gatling(p):
		_segna("gatling")
		dico("%s attiva la Gatling Gun e scarta le sue frecce." % nome(p))
		_scarta_frecce(p, 99)
		var danni := {}
		for q in in_gioco():
			if q != p and not e(q, "paul"):
				danni[q] = 1
		await mostra("gatling", {"p": p, "l": danni.keys(), "t": "%s: Gatling Gun!" % nome(p)}, 1.6)
		if S["g"][S["capo"]]["ruolo"] == "sceriffo" and p != S["capo"]:
			S["sosp"][p] += .1
		await _colpisci(danni, p)
		if not g["vivo"]:
			return
	if e(p, "kit"):
		for k in ng:
			var l := da_qui(p).filter(func(q): return S["g"][q]["frecce"] > 0)
			if l.is_empty():
				break
			var o := _opz_posti(l)
			o.append({"k": "no", "t": "NESSUNA", "sola": true})
			var r := await chiedi(p, "kit", "Kit Carlson", "Di chi scarti una freccia? Ne puoi scartare ancora %d." % (ng - k), o, 1, 1, "y_gatling")
			if r[0] == "no":
				break
			var q := int(r[0].substr(1))
			_scarta_frecce(q, 1)
			dico("Kit Carlson scarta una freccia di %s." % nome(q))
			await mostra("via_freccia", {"p": q, "t": "%s ha una freccia in meno" % nome(q)}, .9)
	_segna("gatling")
	if e(p, "suzy") and senza_mirini and g["vita"] < g["max"]:
		await _cura(p, 2, p, -1)
	await mostra("passa", {"p": p, "t": ""}, .5)

func _segna(f: String) -> void:
	for i in 5:
		if S["dadi"][i] == f:
			S["usati"][i] = true

## colpi (o Gatling) andati a segno tutti insieme; da = -1 per la Dinamite
func _colpisci(danni: Dictionary, da: int) -> void:
	var l := []
	var gringo := false
	for q in da_qui(S["turno"]):
		if not danni.has(q):
			continue
		var n: int = danni[q]
		if e(q, "bart") and da >= 0:
			for k in danni[q]:
				if S["mucchio"] < 2:
					break
				var r := await chiedi(q, "bart", "Bart Cassidy", "Stai per perdere 1 punto vita. Prendi una freccia al suo posto?", [{"k": "si", "t": "PRENDO UNA FRECCIA", "sola": true}, {"k": "no", "t": "PERDO 1 PUNTO VITA"}])
				if r[0] == "no":
					break
				n -= 1
				S["mucchio"] -= 1
				S["g"][q]["frecce"] += 1
				dico("%s prende una freccia invece di perdere un punto vita." % nome(q))
				await mostra("freccia", {"p": q, "n": 1, "t": "%s si prende una freccia" % nome(q)}, .9)
		if n > 0:
			l.append([q, n])
			if da >= 0:
				S["stat"][da]["danni"] += n
				gringo = gringo or e(q, "gringo")
	if l.is_empty():
		return
	for x in l:
		_togli(x[0], x[1])
		if e(x[0], "pedro"):
			_scarta_frecce(x[0], x[1])
		dico("%s perde %s." % [nome(x[0]), "1 punto vita" if x[1] == 1 else "%d punti vita" % x[1]])
	await mostra("danni", {"l": l, "t": "%s perde %s" % [nome(l[0][0]), "1 punto vita" if l[0][1] == 1 else "%d punti vita" % l[0][1]] if l.size() == 1 else "Colpiti!"}, 1.3)
	await _morti(da)
	if gringo and S["g"][da]["vivo"]:
		dico("El Gringo si vendica: %s prende una freccia." % nome(da))
		await _prendi_frecce(da, 1)

func _sospetta(p: int, a: int, scelta: bool) -> void:
	var s: Array = S["sosp"]
	if S["g"][a]["ruolo"] == "sceriffo":
		s[p] += .9 if scelta else .2
	elif scelta:
		s[p] -= clampf(s[a], -1, 1) * .4
	s[p] = clampf(s[p], -2, 2)

func _morti(da: int) -> void:
	var l := in_gioco().filter(func(q): return S["g"][q]["vita"] <= 0)
	if l.is_empty():
		return
	for q in l:
		var g: Dictionary = S["g"][q]
		g["vivo"] = false
		g["scoperto"] = true
		_scarta_frecce(q, 99)
		if da >= 0 and da != q:
			S["stat"][da]["uccisi"] += 1
	for q in l:
		dico("%s è eliminato: era %s." % [nome(q), _il_ruolo(S["g"][q]["ruolo"])])
		await mostra("morte", {"p": q, "img": "q_" + S["g"][q]["ruolo"], "t": "%s era %s" % [nome(q), _il_ruolo(S["g"][q]["ruolo"])]}, 2.4)
	await _verdetto(l, da)
	for q in in_gioco():
		if e(q, "sam") and S["g"][q]["vita"] < S["g"][q]["max"]:
			await _cura(q, 2 * l.size(), q, -1)

func _verdetto(morti: Array, da: int) -> void:
	var vivi := in_gioco()
	if S["tre"]:
		if da >= 0 and S["g"][da]["vivo"]:
			for q in morti:
				if S["g"][q]["ruolo"] == PREDA[S["g"][da]["ruolo"]]:
					await _fine("uno", [da], "%s ha eliminato la sua preda, %s." % [nome(da), _il_ruolo(S["g"][q]["ruolo"])])
		if vivi.size() == 1:
			await _fine("uno", vivi, "%s è l'ultimo rimasto in gioco." % nome(vivi[0]))
		elif vivi.is_empty():
			await _fine("nessuno", [], "Sono stati eliminati tutti.")
		return
	var c := {"sceriffo": 0, "vice": 0, "fuorilegge": 0, "rinnegato": 0}
	for q in vivi:
		c[S["g"][q]["ruolo"]] += 1
	if c["sceriffo"] == 0:
		if vivi.size() == 1 and c["rinnegato"] == 1:
			await _fine("rinnegato", vivi, "Il Rinnegato è l'ultimo rimasto in gioco.")
		await _fine("fuorilegge", _con_ruolo(["fuorilegge"]), "Sono stati eliminati tutti." if vivi.is_empty() else "Lo Sceriffo è stato eliminato.")
	elif c["fuorilegge"] == 0 and c["rinnegato"] == 0:
		await _fine("legge", _con_ruolo(["sceriffo", "vice"]), "Fuorilegge e Rinnegati sono stati tutti eliminati.")

# ------------------------------------------------------------------ stato per tavolo e telefoni
func pubblico() -> Dictionary:
	var gg := []
	for p in S["n"]:
		var g: Dictionary = S["g"][p]
		gg.append({"n": g["nome"], "s": g["slot"], "b": 1 if g["bot"] else 0, "p": g["pers"], "v": g["vita"], "m": g["max"], "fr": g["frecce"], "r": g["ruolo"] if g["scoperto"] else "", "w": 1 if g["vivo"] else 0})
	return {"gioco": "dadi", "g": gg, "ord": S["ordine"], "turno": S["turno"], "fase": S["fase"], "dadi": S["dadi"], "tenuti": S["tenuti"], "usati": S["usati"], "lanci": S["lanci"], "maxl": S["maxl"], "ora": S["ora"],
		"mire": S["mire"], "mucchio": S["mucchio"], "scena": S["scena"], "log": S["log"].slice(-14), "att": in_attesa(), "vince": S["vince"], "vincono": S["vincono"], "motivo": S["motivo"], "tf": S.get("titolo_fine", ""), "esp": [], "giro": S["giro"]}

func segreto(p: int) -> Dictionary:
	var dd := []
	for q in S["n"]:
		dd.append(posti(p, q) if q != p and S["g"][q]["vivo"] and S["g"][p]["vivo"] else 0)
	return {"r": S["g"][p]["ruolo"], "h": [], "q": S["dom"][p] if not in_pausa else null, "d": dd}
