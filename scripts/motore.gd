class_name Motore
extends RefCounted
## Regole di BANG! e delle espansioni Dodge City, Mezzogiorno di fuoco, Per un pugno di carte, Wild West Show,
## Gold Rush (con i pistoleri ombra), La valle delle ombre, Armed & Dangerous, La grande rapina al treno, Leggende e promo.
##
## Le regole scorrono come un racconto: quando serve una decisione si aspetta la risposta (await chiedi).
## Ogni risposta finisce in «storico»: seme iniziale + risposte bastano a ricostruire la partita, quindi
## il salvataggio e' piccolo e riprendere significa rigiocare tutto in un attimo.
## Fra una decisione e l'altra le scene (await mostra) lasciano al tavolo il tempo di far vedere cosa succede.

signal avanti          # e' arrivata una risposta
signal proseguito      # il tavolo ha finito di mostrare la scena
signal mai             # non arriva mai: qui si fermano le regole a partita finita
signal cambiato

const VERSIONE := 2

var S := {}
var par := {}          # giocatori, opzioni e seme con cui è cominciata
var storico := []      # [posto, [scelte]]
var rng := RandomNumberGenerator.new()
var svelto := false    # niente pause (prove e ripresa)
var in_pausa := false
var durata := 0.0
var _risp := {}
var ia: Ia

# ================================================================== avvio
func nuova(giocatori: Array, opz: Dictionary, seme := 0, prep := {}) -> void:
	Dati.prepara()
	if seme == 0:
		seme = randi_range(1, 2000000000)
	rng.seed = seme
	par = {"g": giocatori.duplicate(true), "opz": opz.duplicate(true), "seme": seme, "v": VERSIONE}
	storico = []
	ia = Ia.new(self)
	var n := giocatori.size()
	var exp: Array = opz.get("esp", [])
	var ruoli: Array = prep.get("ruoli", mescola(Dati.RUOLI[n].duplicate()))
	var mazzo := []
	for i in Dati.MAZZO.size():
		if Dati.MAZZO[i][3] == "base" or Dati.MAZZO[i][3] in exp:
			mazzo.append(i)
	mescola(mazzo)
	var pp := []
	for k in Dati.J["pers"]:
		var e: String = Dati.J["pers"][k]["e"]
		if (e == "base" or (e in exp and not "leggende" in exp)) and (k != "yto" or "gold" in exp):
			pp.append(k)
	mescola(pp)
	if prep.has("pers"):
		for k in prep["pers"]:
			pp.erase(k)
	var g := []
	for i in n:
		g.append({"nome": giocatori[i]["nome"], "uid": giocatori[i].get("uid", ""), "slot": int(giocatori[i].get("slot", -1)), "bot": bool(giocatori[i].get("bot", false)),
			"ruolo": ruoli[i], "scoperto": ruoli[i] == "sceriffo" or n == 3, "pers": prep["pers"][i] if prep.has("pers") else pp.pop_back(), "pers2": "", "copia": "", "extra": [],
			"vita": 0, "max": 0, "mano": [], "gioco": [], "nuove": [], "equip": [], "pep": 0, "vivo": true, "fant": false, "ombra": false, "salta": false,
			"car": 0, "fama": 5 if "leggende" in exp else 0, "leg": false, "lato": ""})
	S = {"n": n, "g": g, "ordine": range(n), "esp": exp.duplicate(), "tre": n == 3, "mazzo": mazzo, "scarti": [], "turno": -1, "fase": "ruoli", "giro": 0,
		"evento": "", "pila": [], "wws": "", "pilaw": [], "chi_wws": -1, "eqm": [], "eqf": [], "eqs": [], "seme": "", "legge": -1, "corsa": false, "primo_morto": -1, "tornato": false,
		"capo": 0, "capo_turni": 0, "t": {}, "dom": vuoto(n, null), "qid": 0, "scena": {"k": "", "id": 0}, "log": [], "banco": [], "vince": "", "vincono": [], "motivo": "",
		"sosp": vuoto(n, 0.0), "ost": [], "ultima": "", "stat": [],
		"car": {}, "tr": {}, "imp": [], "impm": [], "imps": [], "zitto": -1, "carta_colpo": -1}
	for i in n:
		S["ost"].append(vuoto(n, 0.0))
		S["stat"].append({"colpi": 0, "danni": 0, "uccisi": 0, "birre": 0})
		if ruoli[i] == ("vice" if n == 3 else "sceriffo"):
			S["capo"] = i
	_prepara_eventi(exp)
	if "rapina" in exp:
		var vv := []
		for i in Dati.MAZZO.size():
			if Dati.MAZZO[i][3] == "vagoni":
				vv.append(i)
		S["tr"] = {"mz": mescola(vv), "vag": [], "st": [], "pos": 0, "loco": ["ironhorse", "leland"][rng.randi_range(0, 1)]}
		_nuovo_treno()
	if "leggende" in exp:
		S["impm"] = mescola(Dati.J["imp"].keys())
		S["imp"] = [{"k": S["impm"].pop_back(), "s": {}}]
	for i in n:
		if "promo" in exp and "noon" in exp and not pp.is_empty() and not prep.has("pers"):
			g[i]["pers2"] = pp.pop_back()
	if prep.has("mazzo"):       # tutorial: le prime carte del mazzo, in ordine
		for i in range(prep["mazzo"].size() - 1, -1, -1):
			mazzo.erase(prep["mazzo"][i])
			mazzo.append(prep["mazzo"][i])
	if prep.has("mani"):
		for i in n:
			for c in prep["mani"][i]:
				mazzo.erase(c)
				g[i]["mano"].append(c)
	var scelta := bool(opz.get("due", false)) and pp.size() >= n and not prep.has("pers")
	_partita(prep, pp if scelta else [])

func _prepara_eventi(exp: Array) -> void:
	var a := []
	var finali := []
	for m in ["noon", "pugno"]:
		if m in exp:
			for k in Dati.J["eventi"]:
				if Dati.J["eventi"][k]["m"] == m:
					if k in ["mezzogiorno", "pugnodicarte"]:
						finali.append(k)
					elif not (k in ["manette", "identita"]) or "promo" in exp:
						a.append(k)
	if not a.is_empty():
		mescola(a)
		if finali.size() > 1:
			a = a.slice(0, 12)
			mescola(finali)
		a.append(finali[0])
		S["pila"] = a
	if "wws" in exp:
		var w := []
		for k in Dati.J["eventi"]:
			if Dati.J["eventi"][k]["m"] == "wws" and k != "wildwest":
				w.append(k)
		mescola(w)
		w.append("wildwest")
		S["pilaw"] = w
	if "gold" in exp:
		var q := []
		for k in Dati.J["equip"]:
			for i in int(Dati.J["equip"][k]["q"]):
				q.append(k)
		mescola(q)
		S["eqm"] = q
		for i in 3:
			S["eqf"].append(q.pop_back())

## riprende una partita salvata: rigioca tutte le risposte senza pause. Falso se non torna.
func riprendi(d: Dictionary) -> bool:
	if int(d.get("par", {}).get("v", 0)) != VERSIONE:
		return false
	svelto = true
	var gg := []
	for x in d["par"]["g"]:
		gg.append(x)
	nuova(gg, d["par"]["opz"], int(d["par"]["seme"]))
	for r in d["sto"]:
		var p := int(r[0])
		if S["vince"] != "" or p >= S["n"] or S["dom"][p] == null:
			svelto = false
			return false
		var sc := []
		for x in r[1]:
			sc.append(str(x))
		if not risposta(p, int(S["dom"][p]["id"]), sc):
			svelto = false
			return false
	svelto = false
	return true

func salvataggio() -> Dictionary:
	return {"par": par, "sto": storico}

# ================================================================== attrezzi
func vuoto(n: int, v) -> Array:
	var a := []
	for i in n:
		a.append(v)
	return a

func mescola(a: Array) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a

func G(p: int) -> Dictionary:
	return S["g"][p]

func nome(p: int) -> String:
	return S["g"][p]["nome"]

func dico(t: String) -> void:
	S["log"].append(t)
	if S["log"].size() > 60:
		S["log"].pop_front()

func dentro(p: int) -> bool:
	var g: Dictionary = S["g"][p]
	return g["vivo"] or g["fant"] or g["ombra"]

## puo' perdere e guadagnare punti vita
func carne(p: int) -> bool:
	return S["g"][p]["vivo"]

func in_gioco() -> Array:
	var l := []
	for p in S["ordine"]:
		if dentro(p):
			l.append(p)
	return l

## chi e' in gioco, in senso orario a partire da p (compreso)
func da_qui(p: int, compreso := true) -> Array:
	var o: Array = S["ordine"]
	var i := o.find(p)
	var l := []
	for k in o.size():
		var q: int = o[(i + k) % o.size()]
		if (q != p or compreso) and dentro(q):
			l.append(q)
	return l

func evento(k: String) -> bool:
	return S["evento"] == k or S["wws"] == k

func gold() -> bool:
	return "gold" in S["esp"]

## abilita' attive di un giocatore
func ab(p: int, k: String) -> bool:
	if p < 0 or not dentro(p) or evento("sbornia") or S["zitto"] == p:
		return false
	var g: Dictionary = S["g"][p]
	if g["leg"] and not (k in ["sid", "willy", "paul", "lucky", "sam"]):
		return false
	return g["pers"] == k or (g["pers"] == "vera" and g["copia"] == k) or k in g["extra"]

## abilita' leggendaria (Leggende)
func le(p: int, k: String) -> bool:
	return p >= 0 and S["g"][p]["leg"] and S["g"][p]["pers"] == k and dentro(p) and not evento("sbornia") and S["zitto"] != p

## le carte davanti a p hanno effetto?
func eff(p: int) -> bool:
	if evento("lazo") or S["zitto"] == p:
		return false
	var t: int = S["turno"]
	return not (t >= 0 and t != p and ab(t, "belle"))

func in_campo(p: int, t: String) -> int:
	for c in S["g"][p]["gioco"]:
		if Dati.tipo(c) == t:
			return c
	return -1

func ha(p: int, t: String) -> bool:
	return eff(p) and in_campo(p, t) >= 0

func eq(p: int, t: String) -> bool:
	return p >= 0 and t in S["g"][p]["equip"]

func seme(c: int) -> String:
	if evento("benedizione"):
		return "C"
	if evento("maledizione"):
		return "P"
	return Dati.MAZZO[c][2]

func arma(p: int) -> String:
	for c in S["g"][p]["gioco"]:
		if Dati.J["armi"].has(Dati.tipo(c)):
			return Dati.tipo(c)
	return ""

func portata(p: int) -> int:
	var a := arma(p)
	return int(Dati.J["armi"][a]) if a != "" and eff(p) else 1

func dist(a: int, b: int) -> int:
	if a == b:
		return 0
	if (a == S["turno"] and S["t"].get("camp", false)) or le(a, "rose"):
		return 1
	var d := 1
	var agguato := evento("agguato")
	if not agguato:
		var l := []
		for p in S["ordine"]:
			if dentro(p) or p == b or p == a:
				l.append(p)
		var x: int = abs(l.find(a) - l.find(b))
		d = min(x, l.size() - x)
	if ha(a, "mirino"):
		d -= 1
	if ha(a, "binocolo"):
		d -= 1
	if ha(b, "mustang"):
		d += 1
	if ha(b, "riparo"):
		d += 1
	if ha(a, "vpanorama"):
		d -= 1
	if ha(b, "vpanorama"):
		d += 1
	if ha(a, "vlegname"):
		d += 1
	if not agguato:
		if ab(a, "rose"):
			d -= 1
		if ab(b, "paul"):
			d += 1
	return max(1, d)

func a_tiro(p: int) -> Array:
	var l := []
	for q in da_qui(p, false):
		if dist(p, q) <= portata(p):
			l.append(q)
	return l

func ncarte(p: int) -> int:
	return S["g"][p]["mano"].size() + S["g"][p]["gioco"].size()

# ------------------------------------------------------------------ mazzo e scarti
func cima() -> int:
	if S["mazzo"].is_empty():
		if S["scarti"].is_empty():
			return -1
		S["mazzo"] = mescola(S["scarti"])
		S["scarti"] = []
		dico("Il mazzo è finito: si rimescolano gli scarti.")
	return S["mazzo"].pop_back()

func pesca(p: int, n: int) -> Array:
	var l := []
	for i in n:
		var c := cima()
		if c < 0:
			break
		S["g"][p]["mano"].append(c)
		l.append(c)
	return l

func vagone(c: int) -> bool:
	return c >= 0 and Dati.MAZZO[c][3] == "vagoni"

func scarta(c: int) -> void:
	if vagone(c):                      # i Vagoni tornano in fondo al loro mazzo
		if not (c in S["tr"]["mz"]):
			S["tr"]["mz"].push_front(c)
		return
	if c >= 0 and not (c in S["scarti"]):
		S["scarti"].append(c)

func togli(p: int, c: int) -> void:
	S["g"][p]["mano"].erase(c)
	S["g"][p]["gioco"].erase(c)
	S["g"][p]["nuove"].erase(c)

func butta(p: int, c: int) -> void:
	if p == S["turno"] and S["t"].has("fatti") and Dati.J["armi"].has(Dati.tipo(c)):
		S["t"]["fatti"]["cinquanta"] = true
	togli(p, c)
	scarta(c)

## una carta appena finita negli scarti passa in mano a p
func riprendi_carta(p: int, c: int) -> void:
	if c in S["scarti"]:
		S["scarti"].erase(c)
		S["g"][p]["mano"].append(c)

## rimette in ordine: i Vagoni non stanno mai in mano, le cariche delle carte uscite dal gioco tornano nella riserva
func sistema() -> void:
	var qui := {}
	for p in S["n"]:
		var g: Dictionary = S["g"][p]
		for c in g["mano"].duplicate():
			if vagone(c):
				g["mano"].erase(c)
				g["gioco"].append(c)
		for c in g["gioco"]:
			qui[c] = true
	for c in S["car"].keys():
		if not qui.has(c):
			S["car"].erase(c)

func suzy() -> void:
	sistema()
	for p in S["n"]:
		if le(p, "suzy") and S["g"][p]["mano"].size() < 2 and carne(p) and S["fase"] != "ruoli":
			pesca(p, 2 - S["g"][p]["mano"].size())
		if ab(p, "suzy") and S["g"][p]["mano"].is_empty() and carne(p) and S["fase"] != "ruoli":
			if not pesca(p, 1).is_empty():
				dico("Suzy Lafayette (%s) resta senza carte e ne pesca una." % nome(p))

## se a un fantasma viene tolta la carta Fantasma, esce di nuovo
func fantasmi() -> void:
	sistema()
	for p in S["n"]:
		var g: Dictionary = S["g"][p]
		var vf := in_campo(p, "vfantasma")
		if vf >= 0 and g["ruolo"] == "sceriffo":       # lo Sceriffo non puo' tenerlo
			togli(p, vf)
			await _metti_vagone(p, vf)
		if g["fant"] and in_campo(p, "fantasma") < 0 and in_campo(p, "vfantasma") < 0:
			g["fant"] = false
			g["scoperto"] = true
			dico("%s perde il Fantasma ed esce di nuovo dal gioco." % nome(p))
			_svuota(p)
			await controlla_fine(-1, -1)

func _svuota(p: int) -> void:
	var g: Dictionary = S["g"][p]
	for c in g["mano"] + g["gioco"]:
		scarta(c)
	g["mano"] = []
	g["gioco"] = []
	g["nuove"] = []
	for e in g["equip"]:
		S["eqs"].append(e)
	g["equip"] = []

# ================================================================== domande e scene
func opz_g(l: Array) -> Array:
	var o := []
	for q in l:
		o.append({"k": "g%d" % q, "t": nome(q), "g": q})
	return o

func chiedi(p: int, tipo: String, titolo: String, testo: String, opz: Array, mn := 1, mx := 1, img := "") -> Array:
	var r := await chiedi_molti({p: {"tipo": tipo, "tit": titolo, "t": testo, "opz": opz, "min": mn, "max": mx, "img": img}})
	return r[p]

func chiedi_molti(d: Dictionary) -> Dictionary:
	for p in d:
		S["qid"] += 1
		d[p]["id"] = S["qid"]
		S["dom"][p] = d[p]
		_risp.erase(p)
	var out := {}
	while true:
		var tutti := true
		for p in d:
			if S["dom"][p] != null:
				tutti = false
		if tutti:
			break
		await avanti
	for p in d:
		out[p] = _risp[p]
	return out

func in_attesa() -> Array:
	var l := []
	for i in S["n"]:
		if S["dom"][i] != null:
			l.append(i)
	return l

## Risposta di un giocatore. Le scelte sono le chiavi delle opzioni; con un bersaglio: «chiave>posto».
func risposta(p: int, qid: int, scelte: Array) -> bool:
	if p < 0 or p >= S["n"] or S["dom"][p] == null or in_pausa:
		return false
	var d: Dictionary = S["dom"][p]
	if int(d["id"]) != qid:
		return false
	var sole := false
	var visti := []
	for s in scelte:
		var kk := str(s).split(">")
		var ok := false
		for o in d["opz"]:
			if o["k"] == kk[0]:
				if o.has("b"):
					ok = kk.size() == 2 and int(kk[1]) in o["b"]
				else:
					ok = kk.size() == 1
				if o.get("sola", false):
					sole = true
		if not ok or kk[0] in visti:
			return false
		visti.append(kk[0])
	if sole:
		if scelte.size() != 1:
			return false
	elif scelte.size() < int(d["min"]) or scelte.size() > int(d["max"]):
		return false
	storico.append([p, scelte.duplicate()])
	S["dom"][p] = null
	_risp[p] = scelte.duplicate()
	avanti.emit()
	return true

## una scena da far vedere sul tavolo
func mostra(k: String, d := {}, sec := 1.7) -> void:
	var s := d.duplicate()
	s["k"] = k
	s["id"] = int(S["scena"]["id"]) + 1
	S["scena"] = s
	if svelto:
		return
	durata = sec
	in_pausa = true
	cambiato.emit()
	await proseguito

func prosegui() -> void:
	if in_pausa:
		in_pausa = false
		proseguito.emit()

# ================================================================== partita
func _partita(prep: Dictionary, pp: Array) -> void:
	var n: int = S["n"]
	if not pp.is_empty():
		var q := {}
		for i in n:
			var a: String = S["g"][i]["pers"]
			var b: String = pp.pop_back()
			q[i] = {"tipo": "pers", "tit": "Scegli il personaggio", "t": "Sei %s. Con quale personaggio vuoi giocare?" % _il_ruolo(S["g"][i]["ruolo"]),
				"opz": [{"k": a, "t": Dati.pers(a)["n"], "img": "p_" + a}, {"k": b, "t": Dati.pers(b)["n"], "img": "p_" + b}], "min": 1, "max": 1, "img": ""}
		var r := await chiedi_molti(q)
		for i in n:
			S["g"][i]["pers"] = r[i][0]
	else:
		var q := {}
		for i in n:
			q[i] = {"tipo": "visto", "tit": "Il tuo ruolo", "t": "Guarda il tuo ruolo e il tuo personaggio, poi conferma.", "opz": [{"k": "ok", "t": "HO VISTO"}], "min": 1, "max": 1, "img": ""}
		if not prep.get("salta_ruoli", false):
			await chiedi_molti(q)
	for i in n:
		var g: Dictionary = S["g"][i]
		g["max"] = int(Dati.pers(g["pers"])["v"]) + (1 if g["ruolo"] == "sceriffo" else 0)
		g["vita"] = g["max"]
		if not prep.has("mani"):
			pesca(i, 4 if leggende() else (5 if g["pers"] == "spencer" else g["max"]))
		if g["pers"] == "ringo":
			g["car"] = 4
	S["fase"] = "gioco"
	dico("Comincia la partita: %s apre il primo turno." % nome(S["capo"]))
	var p: int = S["capo"]
	while true:
		await turno_di(p)
		var o: Array = S["ordine"]
		var passo := -1 if evento("corsa") else 1
		p = o[(o.find(p) + passo + o.size()) % o.size()]

func _il_ruolo(r: String) -> String:
	return {"sceriffo": "lo Sceriffo", "vice": "un Vice", "fuorilegge": "un Fuorilegge", "rinnegato": "il Rinnegato"}[r]

# ------------------------------------------------------------------ eventi
func _nuovo_evento() -> void:
	if S["pila"].is_empty():
		return
	S["evento"] = S["pila"].pop_front()
	await _entra(S["evento"])

func _nuovo_wws(p: int) -> void:
	if S["pilaw"].is_empty() or S["wws"] == "wildwest":
		return
	S["wws"] = S["pilaw"].pop_front()
	S["chi_wws"] = p
	await _entra(S["wws"])

func _entra(k: String) -> void:
	dico("Evento: %s." % Dati.J["eventi"][k]["n"])
	await mostra("evento", {"img": "e_" + k, "t": Dati.J["eventi"][k]["n"]}, 4.5)
	match k:
		"dalton":
			for q in da_qui(S["turno"]):
				var o := []
				for c in S["g"][q]["gioco"]:
					if Dati.bordo(Dati.tipo(c)) == "b":
						o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "c": c})
				if not o.is_empty():
					var r := await chiedi(q, "scarta", "I Dalton", "Scegli una tua carta blu in gioco da scartare.", o, 1, 1, "e_dalton")
					var c := int(r[0].substr(1))
					butta(q, c)
					await mostra("scarta", {"p": q, "c": c, "t": "%s scarta %s" % [nome(q), Dati.nome(Dati.tipo(c))]})
					await fantasmi()
		"dottore":
			var m := 99
			for q in in_gioco():
				if carne(q):
					m = min(m, S["g"][q]["vita"])
			for q in in_gioco():
				if carne(q) and S["g"][q]["vita"] == m:
					await cura(q, 1)
		"roulette":
			var giro := da_qui(S["capo"] if dentro(S["capo"]) else S["turno"])
			var i := 0
			while true:
				var q: int = giro[i % giro.size()]
				i += 1
				var o := _mancati(q, false)
				if not o.is_empty() and dentro(q):
					o.append({"k": "no", "t": "Perdo 2 punti vita", "sola": true})
					var r := await chiedi(q, "difesa", "Roulette russa", "Scarta un Mancato! per passare la pistola.", o, 1, 1, "e_roulette")
					if r[0] != "no":
						await _usa_mancato(q, r[0], -1, -1, false)
						continue
				await danno(q, 2, -1)
				break
		"camposanto":
			var m := []
			var rr := []
			for q in S["n"]:
				if not dentro(q):
					m.append(q)
					rr.append(S["g"][q]["ruolo"])
			mescola(rr)
			for i in m.size():
				S["g"][m[i]]["ruolo"] = rr[i]
				S["g"][m[i]]["scoperto"] = false
		"helena":
			var c := await estrai(S["turno"], "Helena Zontero", func(x): return seme(x) in ["C", "Q"])
			if c >= 0 and seme(c) in ["C", "Q"]:
				var m := []
				var rr := []
				for q in S["n"]:
					if dentro(q) and S["g"][q]["ruolo"] != "sceriffo":
						m.append(q)
						rr.append(S["g"][q]["ruolo"])
				mescola(rr)
				var dd := {}
				for i in m.size():
					S["g"][m[i]]["ruolo"] = rr[i]
					S["g"][m[i]]["scoperto"] = S["tre"]
					S["sosp"][m[i]] = 0.0
					dd[m[i]] = {"tipo": "visto", "tit": "Nuovo ruolo!", "t": "I ruoli sono stati rimescolati: adesso sei %s." % _il_ruolo(rr[i]), "opz": [{"k": "ok", "t": "HO VISTO"}], "min": 1, "max": 1, "img": "r_" + rr[i]}
				dico("Helena Zontero rimescola i ruoli!")
				if not dd.is_empty():
					await chiedi_molti(dd)

# ------------------------------------------------------------------ un turno
func _t_nuovo() -> Dictionary:
	return {"bang": 0, "giocate": 0, "extra": 0, "ab": {}, "fatti": {}, "tipi": [], "colpiti": {}, "camp": false}

func turno_di(p: int) -> void:
	S["turno"] = p
	S["fase"] = "inizio"
	S["seme"] = ""
	S["legge"] = -1
	S["ultima"] = ""
	S["t"] = _t_nuovo()
	for q in S["n"]:
		S["g"][q]["nuove"] = []
	if not dentro(S["capo"]):
		var l := da_qui(S["capo"], false)
		if not l.is_empty() and p == l[0]:
			S["capo"] = p
	if p == S["capo"]:
		S["capo_turni"] += 1
		S["giro"] = S["capo_turni"]
		if S["capo_turni"] > 1:
			await _nuovo_evento()
	var g: Dictionary = S["g"][p]
	# eliminati che tornano
	if not dentro(p):
		if evento("camposanto"):
			_torna(p, 1, 0)
			await mostra("torna", {"p": p, "t": "%s esce dal camposanto con 1 punto vita!" % nome(p)}, 2.5)
		elif evento("deadman") and S["primo_morto"] == p and not S["tornato"]:
			S["tornato"] = true
			_torna(p, 2, 2)
			await mostra("torna", {"p": p, "t": "Dead Man: %s torna in gioco!" % nome(p)}, 2.5)
		elif evento("fantasmi"):
			g["ombra"] = true
			await mostra("torna", {"p": p, "t": "Città fantasma: %s torna come fantasma" % nome(p)}, 2.2)
		elif ombre():
			g["ombra"] = true
			if g["ruolo"] == "rinnegato":
				var l := 0
				var f := 0
				for q in S["n"]:
					if q != p and S["g"][q]["scoperto"]:
						if S["g"][q]["ruolo"] in ["sceriffo", "vice"]:
							l += 1
						elif S["g"][q]["ruolo"] == "fuorilegge":
							f += 1
				g["lato"] = "vice" if l > f else "fuorilegge"
				dico("%s, Rinnegato ombra, sta con %s." % [nome(p), "la Legge" if l > f else "i Fuorilegge"])
			await mostra("torna", {"p": p, "img": "r_" + ruolo_visto(p), "t": "%s torna come pistolero ombra" % nome(p)}, 2.2)
		else:
			return
	if g["salta"]:
		g["salta"] = false
		dico("%s salta il turno (Lady Rosa del Texas)." % nome(p))
		await mostra("testo", {"p": p, "t": "%s salta il turno" % nome(p)})
		return
	if p == S["capo"] and treno():
		await _treno_avanza(p)
		if not dentro(p):
			return
	var ancora := true
	var espresso := true
	var vendetta := true
	var bell := true
	while ancora:
		ancora = false
		await mostra("turno", {"p": p, "t": "Turno di %s" % nome(p)}, 1.6)
		var gioca := await _inizio(p)
		if not dentro(p):
			break
		if gioca:
			S["fase"] = "pesca"
			await _fase_pesca(p)
			if dentro(p):
				S["fase"] = "gioca"
				await _fase_gioca(p)
		if not dentro(p):
			break
		S["fase"] = "scarta"
		if gioca and not S["t"].get("espresso", false):
			await _fase_scarta(p)
		if not dentro(p):
			break
		if ab(p, "jimmy"):
			pesca(p, 1)
			dico("Jimmy Texas (%s) pesca 1 carta a fine turno." % nome(p))
		if ha(p, "cassaforte"):
			pesca(p, 1)
			dico("%s pesca 1 carta dalla Cassaforte." % nome(p))
		if leggende():
			await _fine_imprese(p)
			if not dentro(p):
				break
		if S["t"].get("espresso", false) and espresso:
			espresso = false
			vendetta = false
			bell = false
			ancora = true
		if S["t"].get("corsaoro", false):
			ancora = true
		if gioca and not ancora and vendetta and evento("vendetta"):
			vendetta = false
			var c := await estrai(p, "Vendetta", func(x): return seme(x) == "C")
			ancora = c >= 0 and seme(c) == "C"
		if gioca and not ancora and bell and ab(p, "don"):
			bell = false
			var c := await estrai(p, "Don Bell", func(x): return seme(x) in ["C", "Q"])
			ancora = c >= 0 and seme(c) in ["C", "Q"]
		if ancora:
			dico("%s gioca un altro turno!" % nome(p))
			S["t"] = _t_nuovo()
			S["seme"] = ""
			S["legge"] = -1
			g["nuove"] = []
	if g["ombra"]:
		g["ombra"] = false
		if not g["vivo"] and not g["fant"]:
			_svuota(p)

func _torna(p: int, v: int, carte: int) -> void:
	var g: Dictionary = S["g"][p]
	g["vivo"] = true
	g["vita"] = v
	g["lato"] = ""
	dico("%s torna in gioco con %d punti vita." % [nome(p), v])
	pesca(p, carte)

## eventi e carte che agiscono prima della fase 1. Falso se il turno salta (Prigione).
func _inizio(p: int) -> bool:
	var g: Dictionary = S["g"][p]
	if evento("mezzogiorno") and carne(p):
		dico("Mezzogiorno di fuoco: %s perde 1 punto vita." % nome(p))
		await danno(p, 1, -1)
		if not dentro(p):
			return false
	if evento("pugnodicarte"):
		for i in g["mano"].size():
			if dentro(p) and carne(p):
				await colpo(-1, p, {"nome": "Per un pugno di carte"})
		if not dentro(p):
			return false
	if evento("fratelli") and carne(p) and g["vita"] > 1:
		var l := []
		for q in da_qui(p, false):
			if carne(q) and S["g"][q]["vita"] < S["g"][q]["max"]:
				l.append(q)
		if not l.is_empty():
			var o := opz_g(l)
			o.append({"k": "no", "t": "No, grazie"})
			var r := await chiedi(p, "fratelli", "Fratelli di sangue", "Vuoi perdere 1 punto vita per darlo a un altro giocatore?", o, 1, 1, "e_fratelli")
			if r[0] != "no":
				var q := int(r[0].substr(1))
				dico("%s dà 1 punto vita a %s." % [nome(p), nome(q)])
				S["sosp"][p] += -S["sosp"][q] * .2
				await danno(p, 1, -1)
				await cura(q, 1)
	if evento("identita") and g["pers2"] != "" and carne(p):
		var a: String = g["pers2"]
		var r := await chiedi(p, "identita", "Nuova identità", "Vuoi diventare %s, ripartendo da 2 punti vita?" % Dati.pers(a)["n"], [{"k": "si", "t": "Cambio identità", "img": "p_" + a}, {"k": "no", "t": "Resto chi sono", "img": "p_" + g["pers"]}], 1, 1, "e_identita")
		if r[0] == "si":
			g["pers2"] = ""
			g["pers"] = a
			g["max"] = int(Dati.pers(a)["v"]) + (1 if g["ruolo"] == "sceriffo" else 0)
			g["vita"] = min(2, g["max"])
			g["copia"] = ""
			g["extra"] = []
			dico("%s cambia identità: ora è %s." % [nome(p), Dati.pers(a)["n"]])
			await mostra("testo", {"p": p, "img": "p_" + a, "t": "%s ora è %s" % [nome(p), Dati.pers(a)["n"]]}, 2.5)
	if evento("valentine"):
		var n: int = g["mano"].size()
		for c in g["mano"]:
			scarta(c)
		g["mano"] = []
		pesca(p, n)
		dico("Darling Valentine: %s cambia tutta la mano (%d carte)." % [nome(p), n])
	if g["pers"] == "vera":
		g["copia"] = ""
		var o := []
		for q in da_qui(p, false):
			var k: String = S["g"][q]["pers"]
			o.append({"k": k + "_%d" % q, "t": Dati.pers(k)["n"], "img": "p_" + k})
		if not o.is_empty() and not evento("sbornia"):
			var r := await chiedi(p, "vera", "Vera Custer", "Di quale personaggio vuoi l'abilità fino al tuo prossimo turno?", o, 1, 1, "p_vera")
			g["copia"] = r[0].split("_")[0]
			dico("Vera Custer (%s) copia %s." % [nome(p), Dati.pers(g["copia"])["n"]])
	if g["pers"] == "deck" and not evento("sbornia"):
		var cambia := true
		if not g["extra"].is_empty():
			var r := await chiedi(p, "deck", "Greygory Deck", "Vuoi cambiare i due personaggi?", [{"k": "si", "t": "Cambio"}, {"k": "no", "t": "Tengo questi", }], 1, 1, "p_deck")
			cambia = r[0] == "si"
		if cambia:
			var l := []
			for k in Dati.J["pers"]:
				if Dati.pers(k)["e"] == "base":
					l.append(k)
			for q in S["n"]:
				l.erase(S["g"][q]["pers"])
			mescola(l)
			g["extra"] = l.slice(0, 2)
			dico("Greygory Deck (%s) ha le abilità di %s e %s." % [nome(p), Dati.pers(l[0])["n"], Dati.pers(l[1])["n"]])
	# Dinamite, Prigione, Serpente
	var c := in_campo(p, "dinamite")
	if c >= 0 and eff(p):
		var x := await estrai(p, "Dinamite", func(x): return not (seme(x) == "P" and Dati.valore(x) <= 9), "c%03d" % c)
		if x >= 0 and seme(x) == "P" and Dati.valore(x) <= 9:
			butta(p, c)
			dico("La Dinamite esplode in faccia a %s!" % nome(p))
			await mostra("esplode", {"p": p, "c": c, "t": "BOOM! La Dinamite esplode"}, 2.2)
			await danno(p, 3, -1)
			await fantasmi()
			if not dentro(p):
				return false
		else:
			for q in da_qui(p, false):
				if in_campo(q, "dinamite") < 0:
					togli(p, c)
					S["g"][q]["gioco"].append(c)
					dico("La Dinamite passa a %s." % nome(q))
					await mostra("passa", {"p": p, "a": q, "c": c, "t": "La Dinamite passa a %s" % nome(q)})
					break
	c = in_campo(p, "bomba")
	if c >= 0 and eff(p):
		var x := await estrai(p, "Bomba", func(x): return seme(x) in ["C", "Q"], "c%03d" % c)
		if x >= 0 and seme(x) in ["C", "Q"]:
			var l := da_qui(p, false).filter(func(q): return in_campo(q, "bomba") < 0)
			if not l.is_empty():
				var q := await _chi(p, l, "Bomba", "A chi passi la Bomba?", Dati.img(c))
				togli(p, c)
				S["g"][q]["gioco"].append(c)
				_ostile(p, q, .8)
				dico("%s passa la Bomba a %s." % [nome(p), nome(q)])
				await mostra("passa", {"p": p, "a": q, "c": c, "t": "La Bomba passa a %s" % nome(q)})
		else:
			await _bomba(p, c, 2)
			if not dentro(p):
				return false
	c = in_campo(p, "prigione")
	if c >= 0 and eff(p) and leggende() and carne(p):
		var cc: Array = g["mano"].filter(func(x): return seme(x) == "C")
		if not cc.is_empty():
			var o := _opz_carte(cc)
			o.append({"k": "no", "t": "«Estraggo!»", "sola": true})
			var r := await chiedi(p, "evade", "Prigione", "Vuoi scartare una carta di Cuori per uscire subito?", o, 1, 1, Dati.img(c))
			if r[0] != "no":
				butta(p, int(r[0].substr(1)))
				butta(p, c)
				c = -1
				dico("%s scarta una carta di Cuori ed esce di Prigione." % nome(p))
				suzy()
	if c >= 0 and eff(p):
		var x := await estrai(p, "Prigione", func(x): return seme(x) == "C", "c%03d" % c)
		butta(p, c)
		if x < 0 or seme(x) != "C":
			dico("%s resta in Prigione e salta il turno." % nome(p))
			await mostra("testo", {"p": p, "c": c, "t": "%s resta in Prigione e salta il turno" % nome(p)}, 1.9)
			return false
		dico("%s evade dalla Prigione!" % nome(p))
	c = in_campo(p, "serpente")
	if c >= 0 and eff(p):
		var x := await estrai(p, "Serpente a sonagli", func(x): return seme(x) != "P", "c%03d" % c)
		if x >= 0 and seme(x) == "P":
			await danno(p, 1, -1)
	c = in_campo(p, "vristorante")
	if c >= 0 and eff(p) and carne(p) and g["vita"] < g["max"]:
		var x := await estrai(p, "Vagone ristorante", func(x): return seme(x) == "C", "c%03d" % c)
		if x >= 0 and seme(x) == "C":
			await cura(p, 1)
	c = in_campo(p, "mappa")
	if dentro(p) and c >= 0 and eff(p):
		var l := []
		for i in 2:
			var x := cima()
			if x >= 0:
				l.append(x)
		if not l.is_empty():
			var o := _opz_img(l)
			o.append({"k": "no", "t": "Le lascio lì"})
			var r := await chiedi(p, "mappa", "Mappa", "Sono le prime carte del mazzo, la prima a sinistra. Vuoi scartarne una?", o, 1, 1, Dati.img(c))
			if r[0] != "no":
				l.erase(int(r[0].substr(1)))
				scarta(int(r[0].substr(1)))
				dico("%s guarda la Mappa e scarta una carta." % nome(p))
			for i in range(l.size() - 1, -1, -1):
				S["mazzo"].append(l[i])
	return dentro(p)

# ------------------------------------------------------------------ fase 1: pescare
func _prima(p: int) -> int:
	if evento("miniera") and not S["scarti"].is_empty():
		var c: int = S["scarti"].pop_back()
		S["g"][p]["mano"].append(c)
		return c
	var l := pesca(p, 1)
	return l[0] if not l.is_empty() else -1

func _fase_pesca(p: int) -> void:
	var g: Dictionary = S["g"][p]
	if ab(p, "youl"):
		for q in da_qui(p, false):
			if S["g"][q]["mano"].size() > g["mano"].size():
				var r := await chiedi(q, "dai", "Youl Grinner", "Hai più carte di %s: dagliene una a tua scelta." % nome(p), _opz_mano(q), 1, 1, "p_youl")
				var c := int(r[0].substr(1))
				togli(q, c)
				g["mano"].append(c)
				dico("%s dà una carta a %s." % [nome(q), nome(p)])
		suzy()
	if evento("liquore") and carne(p) and g["vita"] < g["max"]:
		var r := await chiedi(p, "liquore", "Liquore forte", "Vuoi rinunciare a pescare per recuperare 1 punto vita?", [{"k": "si", "t": "Bevo e recupero 1 punto vita"}, {"k": "no", "t": "Pesco le carte"}], 1, 1, "e_liquore")
		if r[0] == "si":
			await cura(p, 1)
			await _dopo_pesca(p, -1)
			return
	if evento("peyote"):
		while true:
			var r := await chiedi(p, "peyote", "Peyote", "La prima carta del mazzo è rossa o nera?", [{"k": "rosso", "t": "ROSSA"}, {"k": "nero", "t": "NERA"}], 1, 1, "e_peyote")
			var c := cima()
			if c < 0:
				break
			var giusto: bool = (seme(c) in ["C", "Q"]) == (r[0] == "rosso")
			if giusto:
				g["mano"].append(c)
			else:
				scarta(c)
			await mostra("estrai", {"p": p, "l": [c], "c": c, "ok": giusto, "t": "Peyote: %s dice %s" % [nome(p), r[0]]}, 1.8)
			if not giusto:
				break
		await _dopo_pesca(p, -1)
		return
	var n := 2
	if g["ombra"] and evento("fantasmi"):
		n = 3
	if ab(p, "pete"):
		n = 3
	if ab(p, "bill"):
		n = 1 + max(0, g["max"] - g["vita"])
	if evento("sete"):
		n -= 1
	if n > 0 and leggende() and _impresa_utile(p, "oregon"):
		var r := await chiedi(p, "oregon", "La pista dell'Oregon", "Vuoi rinunciare alla prima carta per l'Impresa?", [{"k": "si", "t": "Rinuncio"}, {"k": "no", "t": "Pesco tutto"}], 1, 1, "i_oregon")
		if r[0] == "si":
			n -= 1
			S["t"]["fatti"]["oregon"] = true
	if le(p, "kit") and n > 0:
		var l := pesca(p, n + 1)
		var tt := da_qui(p, false)
		if not l.is_empty() and not tt.is_empty():
			var o := _opz_carte(l)
			o.append({"k": "no", "t": "Le tengo tutte", "sola": true})
			var r := await chiedi(p, "regalo", "Kit Carlson", "Vuoi dare una di queste carte a un altro giocatore?", o, 1, 1, "l_kit")
			if r[0] != "no":
				var q := await _chi(p, tt, "Kit Carlson", "A chi la dai?", "l_kit", true)
				togli(p, int(r[0].substr(1)))
				S["g"][q]["mano"].append(int(r[0].substr(1)))
				dico("%s regala una carta a %s." % [nome(p), nome(q)])
		await _dopo_pesca(p, -1)
		return
	if le(p, "jack") and n > 0:
		var l := []
		var tot := 0
		while tot <= 21:
			var c := cima()
			if c < 0:
				break
			l.append(c)
			tot += min(10, Dati.valore(c)) if Dati.MAZZO[c][1] != "A" else 11
		g["mano"].append_array(l)
		dico("Black Jack (%s) scopre carte fino a %d e le pesca tutte: %d." % [nome(p), tot, l.size()])
		await mostra("carte", {"p": p, "l": l, "t": "Black Jack arriva a %d" % tot}, 2.8)
		await _dopo_pesca(p, -1)
		return
	if le(p, "pedro") and not S["scarti"].is_empty():
		var c: int = S["scarti"].pop_back()
		g["mano"].append(c)
		dico("%s prende %s dagli scarti." % [nome(p), Dati.nome(Dati.tipo(c))])
	if le(p, "jesse") and n > 0:
		var l := da_qui(p, false).filter(func(q): return not S["g"][q]["mano"].is_empty())
		if not l.is_empty():
			var q := await _chi(p, l, "Jesse Jones", "Di chi guardi la mano?", "l_jesse")
			var r := await chiedi(p, "emporio", "Jesse Jones", "La mano di %s: scegli una carta da prendere." % nome(q), _opz_img(S["g"][q]["mano"]), 1, 1, "l_jesse")
			var c := int(r[0].substr(1))
			togli(q, c)
			g["mano"].append(c)
			n -= 1
			_ostile(p, q, .4)
			_rimborso(p, q, c)
			dico("%s guarda la mano di %s e prende una carta." % [nome(p), nome(q)])
			await mostra("ruba", {"p": p, "a": q, "t": "%s pesca dalla mano di %s" % [nome(p), nome(q)]})
	var salti := 0
	if ab(p, "evelyn") and n > 0:
		var tt := a_tiro(p)
		if not tt.is_empty():
			var o := []
			for i in min(n, tt.size()) + 1:
				o.append({"k": str(i), "t": "Pesco %d carte" % n if i == 0 else "Pesco %d e sparo %d BANG!" % [n - i, i]})
			var r := await chiedi(p, "evelyn", "Evelyn Shebang", "A quante carte rinunci per sparare?", o, 1, 1, "p_evelyn")
			salti = int(r[0])
			n -= salti
			var colpiti := []
			for i in salti:
				var l := []
				for q in a_tiro(p):
					if not (q in colpiti):
						l.append(q)
				if l.is_empty() or not dentro(p):
					break
				var b := l[0] as int
				if l.size() > 1:
					var rr := await chiedi(p, "bersaglio", "Evelyn Shebang", "Contro chi spari il colpo %d?" % (i + 1), opz_g(l), 1, 1, "p_evelyn")
					b = int(rr[0].substr(1))
				colpiti.append(b)
				await colpo(p, b, {"nome": "Evelyn Shebang", "ostile": 1.0})
			if not dentro(p):
				return
	var seconda := -1
	var fatte := 0
	if ab(p, "claus"):
		var tutti := da_qui(p, false)
		var l := pesca(p, tutti.size() + 2)
		await mostra("pesca", {"p": p, "n": l.size(), "t": "Claus pesca %d carte" % l.size()})
		for q in tutti:
			var r := await chiedi(p, "claus", "Claus \"The Saint\"", "Quale carta regali a %s?" % nome(q), _opz_carte(l), 1, 1, "p_claus")
			var c := int(r[0].substr(1))
			l.erase(c)
			togli(p, c)
			S["g"][q]["mano"].append(c)
		await _dopo_pesca(p, -1)
		return
	if ab(p, "pat") and n >= 1:
		var o := [{"k": "no", "t": "Pesco %d carte dal mazzo" % n}]
		for q in da_qui(p):
			for c in S["g"][q]["gioco"]:
				o.append({"k": "c%d" % c, "t": "%s: %s" % [nome(q), Dati.nome(Dati.tipo(c))], "img": Dati.img(c), "di": q})
		if o.size() > 1:
			var r := await chiedi(p, "pat", "Pat Brennan", "Peschi dal mazzo o prendi una carta in gioco?", o, 1, 1, "p_pat")
			if r[0] != "no":
				var c := int(r[0].substr(1))
				for q in S["n"]:
					if c in S["g"][q]["gioco"]:
						if q != p and not await _henry(p, q):
							return
						togli(q, c)
						if q != p:
							_ostile(p, q, .7)
							_rimborso(p, q, c)
				g["mano"].append(c)
				dico("%s prende %s in gioco invece di pescare." % [nome(p), Dati.nome(Dati.tipo(c))])
				await mostra("ruba", {"p": p, "c": c, "t": "%s prende %s" % [nome(p), Dati.nome(Dati.tipo(c))]})
				await fantasmi()
				await _dopo_pesca(p, -1)
				return
	if ab(p, "kit") and n >= 2 and not evento("miniera"):
		var l := []
		for i in n + 1:
			var c := cima()
			if c >= 0:
				l.append(c)
		if l.size() == n + 1:
			var r := await chiedi(p, "kit", "Kit Carlson", "Scegli le %d carte da pescare: l'altra torna in cima al mazzo." % n, _opz_img(l), n, n, "p_kit")
			for x in r:
				var c := int(x.substr(1))
				l.erase(c)
				g["mano"].append(c)
			S["mazzo"].append(l[0])
		else:
			g["mano"].append_array(l)
		fatte = n
		seconda = g["mano"][-1]
	elif ab(p, "dutch") and n >= 2:
		var l := pesca(p, 2)
		if l.size() == 2:
			var r := await chiedi(p, "scarta", "Dutch Will", "Scarta una delle due carte: prendi 1 pepita.", _opz_carte(l), 1, 1, "p_dutch")
			butta(p, int(r[0].substr(1)))
		if gold():
			g["pep"] += 1
		fatte = n
	if fatte < n:
		var o := []
		if ab(p, "jesse"):
			for q in da_qui(p, false):
				if not S["g"][q]["mano"].is_empty():
					o.append({"k": "g%d" % q, "t": "Dalla mano di %s" % nome(q), "g": q})
		if ab(p, "pedro") and not S["scarti"].is_empty():
			var c: int = S["scarti"][-1]
			o.append({"k": "scarti", "t": "Dagli scarti: %s" % Dati.nome(Dati.tipo(c)), "img": Dati.img(c)})
		if not o.is_empty():
			o.append({"k": "mazzo", "t": "Dal mazzo"})
			var r := await chiedi(p, "prima", Dati.pers("jesse")["n"] if ab(p, "jesse") else Dati.pers("pedro")["n"], "Da dove peschi la prima carta?", o, 1, 1, "p_jesse" if ab(p, "jesse") else "p_pedro")
			if r[0] == "scarti":
				g["mano"].append(S["scarti"].pop_back())
				fatte = 1
				dico("%s pesca la prima carta dagli scarti." % nome(p))
			elif r[0] != "mazzo":
				var q := int(r[0].substr(1))
				if not await _henry(p, q):
					return
				if not S["g"][q]["mano"].is_empty():
					var c: int = S["g"][q]["mano"][rng.randi_range(0, S["g"][q]["mano"].size() - 1)]
					togli(q, c)
					g["mano"].append(c)
					fatte = 1
					_ostile(p, q, .4)
					_rimborso(p, q, c)
					dico("%s pesca la prima carta dalla mano di %s." % [nome(p), nome(q)])
					await mostra("ruba", {"p": p, "a": q, "t": "%s pesca dalla mano di %s" % [nome(p), nome(q)]})
	while fatte < n:
		var c := _prima(p)
		fatte += 1
		if fatte == 2 and c >= 0:
			seconda = c
			if ab(p, "jack"):
				var rosso := seme(c) in ["C", "Q"]
				await mostra("estrai", {"p": p, "l": [c], "c": c, "ok": rosso, "t": "Black Jack mostra la seconda carta"}, 1.9)
				if rosso:
					pesca(p, 1)
		if c < 0:
			break
	if ab(p, "tuco"):
		var blu := false
		for c in g["gioco"]:
			if Dati.bordo(Dati.tipo(c)) == "b":
				blu = true
		if not blu:
			pesca(p, 2)
	await _dopo_pesca(p, seconda)

func _dopo_pesca(p: int, seconda: int) -> void:
	var g: Dictionary = S["g"][p]
	if eq(p, "piccone"):
		pesca(p, 1)
	if evento("treno"):
		_prima(p)
	suzy()
	if evento("legge") and seconda >= 0 and seconda in g["mano"]:
		S["legge"] = seconda
		dico("Legge del West: %s mostra %s." % [nome(p), Dati.nome(Dati.tipo(seconda))])
		await mostra("testo", {"p": p, "c": seconda, "t": "Legge del West: se può, %s deve giocarla" % nome(p)}, 2.2)
	if evento("ranch") and not g["mano"].is_empty():
		var o := _opz_mano(p)
		o.append({"k": "no", "t": "Tengo tutto", "sola": true})
		var r := await chiedi(p, "ranch", "Ranch", "Puoi scartare quante carte vuoi e pescarne altrettante.", o, 1, g["mano"].size(), "e_ranch")
		if r[0] != "no":
			for x in r:
				butta(p, int(x.substr(1)))
			pesca(p, r.size())
			dico("Ranch: %s cambia %d cart%s." % [nome(p), r.size(), "a" if r.size() == 1 else "e"])
	if evento("manette") and not g["mano"].is_empty():
		var o := []
		for k in Dati.SEMI:
			o.append({"k": k, "t": Dati.SEMI[k]})
		var r := await chiedi(p, "manette", "Manette", "Dichiara un seme: in questo turno puoi giocare solo carte di quel seme.", o, 1, 1, "e_manette")
		S["seme"] = r[0]
		dico("Manette: %s dichiara %s." % [nome(p), Dati.SEMI[r[0]]])

func _opz_mano(p: int, escluse := []) -> Array:
	var o := []
	for c in S["g"][p]["mano"]:
		if not (c in escluse):
			o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "c": c})
	return o

func _opz_carte(l: Array) -> Array:
	var o := []
	for c in l:
		o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "c": c})
	return o

## carte che non sono in mano: si mostrano come immagini
func _opz_img(l: Array) -> Array:
	var o := []
	for c in l:
		o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "img": Dati.img(c)})
	return o

# ------------------------------------------------------------------ fase 3: scartare
func limite(p: int) -> int:
	var g: Dictionary = S["g"][p]
	if not g["vivo"]:
		return 0
	var l: int = max(0, g["vita"])
	if ab(p, "sean"):
		l = max(l, 10)
	if eq(p, "cinturone"):
		l = max(l, 8)
	if leggende() and l == 1:
		l = 2
	return l

func _fase_scarta(p: int) -> void:
	var g: Dictionary = S["g"][p]
	if evento("susanna") and S["t"]["giocate"] < 3 and carne(p):
		dico("Miss Susanna: %s ha giocato meno di 3 carte." % nome(p))
		await danno(p, 1, -1)
		if not dentro(p):
			return
	var n: int = g["mano"].size() - limite(p)
	if n <= 0:
		return
	var l := []
	if limite(p) == 0:
		l = g["mano"].duplicate()
	else:
		var r := await chiedi(p, "eccesso", "Fine del turno", "Puoi tenere %d carte: scartane %d." % [limite(p), n], _opz_mano(p), n, n)
		for x in r:
			l.append(int(x.substr(1)))
	var gary := -1
	for q in da_qui(p, false):
		if ab(q, "gary") and g["vivo"]:
			gary = q
	if not l.is_empty() and g["vivo"]:
		S["t"]["fatti"]["cartainpiu"] = true
	for c in l:
		if Dati.J["armi"].has(Dati.tipo(c)):
			S["t"]["fatti"]["cinquanta"] = true
		togli(p, c)
		if gary >= 0:
			S["g"][gary]["mano"].append(c)
		elif evento("miniera"):
			S["mazzo"].append(c)
		else:
			scarta(c)
	dico("%s scarta %d cart%s in eccesso%s." % [nome(p), l.size(), "a" if l.size() == 1 else "e", " (le prende Gary Looter)" if gary >= 0 else ""])
	suzy()
	if armed() and g["vivo"]:
		await carica(p, l.size(), "Una carica per ogni carta scartata")

# ================================================================== estrarre, danni, cure
## «Estrai!»: scopre la prima carta del mazzo (Lucky Duke e Ferro di cavallo ne scoprono di piu').
func estrai(p: int, perche: String, buona: Callable, img := "") -> int:
	var scelta := -1
	while true:
		var n := 1 + (1 if ab(p, "lucky") else 0) + (1 if eq(p, "ferro") else 0)
		var l := []
		for i in n:
			var c := cima()
			if c >= 0:
				l.append(c)
		if l.is_empty():
			return -1
		scelta = l[0]
		if l.size() > 1:
			var r := await chiedi(p, "estrai", perche, "Hai scoperto più carte: scegli quella che conta.", _opz_img(l), 1, 1, img)
			scelta = int(r[0].substr(1))
		for c in l:
			scarta(c)
		if S["t"].has("fatti"):
			S["t"]["fatti"]["yoomat"] = true
		var ok: bool = buona.call(scelta)
		dico("%s estrae per %s: %s di %s." % [nome(p), perche, Dati.MAZZO[scelta][1], Dati.SEMI[seme(scelta)]])
		await mostra("estrai", {"p": p, "l": l, "c": scelta, "ok": ok, "per": img, "t": "%s: %s estrae" % [perche, nome(p)]}, 2.1)
		# Rotolacampo: qualcuno la fa ripetere?
		var ripeti := false
		if armed():
			for q in da_qui(S["turno"] if S["turno"] >= 0 else p):
				var rc := in_campo(q, "rotolacampo")
				if rc >= 0 and eff(q) and int(S["car"].get(rc, 0)) >= 1:
					var d := {q: {"tipo": "rotola", "tit": "Rotolacampo", "t": "%s ha estratto %s di %s per %s: %s. Paghi 1 carica per far ripetere?" % [nome(p), Dati.MAZZO[scelta][1], Dati.SEMI[seme(scelta)], perche, "gli va bene" if ok else "gli va male"],
						"opz": [{"k": "si", "t": "Falla ripetere"}, {"k": "no", "t": "Va bene così", "sola": true}], "min": 1, "max": 1, "img": Dati.img(rc), "chi": p, "ok": ok}}
					var r := await chiedi_molti(d)
					if r[q][0] == "si":
						usa_carica(q, rc, 1)
						dico("%s usa il Rotolacampo: %s estrae di nuovo." % [nome(q), nome(p)])
						ripeti = true
						break
		if not ripeti:
			break
	if le(p, "lucky") and S["turno"] == p:
		riprendi_carta(p, scelta)
	for q in S["n"]:
		if ab(q, "john") and S["g"][q]["mano"].size() < 6:
			riprendi_carta(q, scelta)
			break
	return scelta

func cura(p: int, n: int) -> void:
	var g: Dictionary = S["g"][p]
	if not carne(p):
		return
	var v: int = min(n, g["max"] - g["vita"])
	if v <= 0:
		return
	g["vita"] += v
	if S["turno"] == p and S["t"].has("ab"):
		S["t"]["ab"]["curato"] = 1
	dico("%s recupera %d punt%s vita." % [nome(p), v, "o" if v == 1 else "i"])
	await mostra("cura", {"p": p, "n": v, "t": "%s recupera %d punt%s vita" % [nome(p), v, "o" if v == 1 else "i"]}, 1.1)

func _ostile(a: int, b: int, q: float) -> void:
	if a < 0 or a == b:
		return
	S["ost"][a][b] += q
	# sospetti pubblici: chi colpisce la legge sembra un fuorilegge, chi colpisce un sospetto sembra un vice
	if S["g"][b]["ruolo"] == "sceriffo":
		S["sosp"][a] += q
	elif S["g"][a]["ruolo"] != "sceriffo":
		S["sosp"][a] += clamp(-S["sosp"][b], -1.0, 1.0) * q * .45
	S["sosp"][a] = clamp(S["sosp"][a], -5.0, 5.0)

func danno(p: int, n: int, da: int, secco := false) -> void:
	var g: Dictionary = S["g"][p]
	if not carne(p):
		return
	# Salvo!
	var salvatore := -1
	for q in da_qui(p, false):
		if n <= 0 or secco:
			break
		var o := []
		for c in S["g"][q]["mano"]:
			if Dati.tipo(c) == "salvo":
				o.append({"k": "c%d" % c, "t": "Salvo!", "c": c})
		if not o.is_empty():
			o.append({"k": "no", "t": "Lascio fare", "sola": true})
			var r := await chiedi(q, "salvo", "Salvo!", "%s sta per perdere %d punt%s vita. Vuoi evitargliene 1?" % [nome(p), n, "o" if n == 1 else "i"], o, 1, 1)
			if r[0] != "no":
				var c := int(r[0].substr(1))
				butta(q, c)
				n -= 1
				salvatore = q
				S["sosp"][q] += clamp(S["sosp"][p], -1.0, 1.0) * .6 if g["ruolo"] != "sceriffo" else -1.2
				dico("%s salva %s!" % [nome(q), nome(p)])
				await mostra("gioca", {"p": q, "a": p, "c": c, "t": "%s salva %s" % [nome(q), nome(p)]})
				_molly(q, 1)
	if n > 0:
		g["vita"] -= n
		if da >= 0 and da != p:
			S["stat"][da]["danni"] += n
			if gold():
				S["g"][da]["pep"] += n
		if gold() and ab(p, "simeon"):
			g["pep"] += n
		dico("%s perde %d punt%s vita." % [nome(p), n, "o" if n == 1 else "i"])
		await mostra("danno", {"p": p, "n": n, "da": da, "t": "%s perde %d punt%s vita" % [nome(p), n, "o" if n == 1 else "i"]}, 1.4)
		while g["vita"] <= 0:
			var o := []
			if in_gioco().size() > 2 and not evento("reverendo"):
				for c in g["mano"]:
					if Dati.tipo(c) == "birra":
						o.append({"k": "c%d" % c, "t": "Birra", "c": c})
			if ab(p, "sid") and g["mano"].size() >= 2:
				o.append({"k": "sid", "t": "Sid Ketchum: scarta 2 carte"})
			if eq(p, "zaino") and g["pep"] >= 2:
				o.append({"k": "zaino", "t": "Zaino: paga 2 pepite"})
			if o.is_empty():
				break
			o.append({"k": "no", "t": "Muoio con gli stivali ai piedi", "sola": true})
			var r := await chiedi(p, "morte", "Stai morendo!", "Ti %s %d punt%s vita per restare in gioco." % ["serve" if 1 - g["vita"] == 1 else "servono", 1 - g["vita"], "o" if 1 - g["vita"] == 1 else "i"], o)
			if r[0] == "no":
				break
			if r[0] == "sid":
				var rr := await chiedi(p, "scarta", "Sid Ketchum", "Scarta 2 carte per recuperare 1 punto vita.", _opz_mano(p), 2, 2, "p_sid")
				for x in rr:
					butta(p, int(x.substr(1)))
				g["vita"] += 1
			elif r[0] == "zaino":
				g["pep"] -= 2
				g["vita"] += 1
			else:
				var c := int(r[0].substr(1))
				butta(p, c)
				g["vita"] += 2 if ab(p, "joe") else 1
				S["stat"][p]["birre"] += 1
				dico("%s si attacca alla Birra all'ultimo momento." % nome(p))
				await mostra("gioca", {"p": p, "c": c, "t": "%s beve una Birra e resiste" % nome(p)})
				await _birra_bevuta(p)
				if S["turno"] != p:
					_molly(p, 1)
		g["vita"] = min(g["vita"], g["max"])
		if g["vita"] <= 0 and ab(p, "teren"):
			var c := await estrai(p, "Teren Kill", func(x): return seme(x) != "P")
			if c >= 0 and seme(c) != "P":
				g["vita"] = 1
				pesca(p, 1)
		if g["vita"] <= 0:
			await elimina(p, da)
			return
		if ab(p, "bart"):
			pesca(p, n)
		if le(p, "bart"):
			pesca(p, 2 * n)
		if le(p, "gringo") and da >= 0 and da != p:
			var m: Array = S["g"][da]["mano"]
			if not m.is_empty():
				var c: int = m[rng.randi_range(0, m.size() - 1)]
				togli(da, c)
				g["mano"].append(c)
			if S["carta_colpo"] >= 0:
				riprendi_carta(p, S["carta_colpo"])
		if ab(p, "gringo") and da >= 0 and da != p:
			for i in n:
				var m: Array = S["g"][da]["mano"]
				if not m.is_empty():
					var c: int = m[rng.randi_range(0, m.size() - 1)]
					togli(da, c)
					g["mano"].append(c)
		if eq(p, "stivali"):
			pesca(p, n)
		if eq(p, "talismano"):
			g["pep"] += n
		suzy()
		if da >= 0 and da != p and ab(p, "julie") and dentro(da):
			var x := await estrai(p, "Julie Cutter", func(x): return seme(x) in ["C", "Q"], "p_julie")
			if x >= 0 and seme(x) in ["C", "Q"]:
				await colpo(p, da, {"nome": "Julie Cutter", "img": "p_julie"})
	if salvatore >= 0 and dentro(p) and dentro(salvatore):
		var dalla := false
		if not g["mano"].is_empty():
			var r := await chiedi(salvatore, "premio", "Salvo!", "Peschi 2 carte dalla mano di %s o dal mazzo?" % nome(p), [{"k": "mano", "t": "Dalla mano di %s" % nome(p)}, {"k": "mazzo", "t": "Dal mazzo"}])
			dalla = r[0] == "mano"
		if dalla:
			for i in 2:
				if not g["mano"].is_empty():
					var c: int = g["mano"][rng.randi_range(0, g["mano"].size() - 1)]
					togli(p, c)
					S["g"][salvatore]["mano"].append(c)
			suzy()
		else:
			pesca(salvatore, 2)

func _molly(p: int, n: int) -> void:
	if S["turno"] != p and ab(p, "molly"):
		pesca(p, n)

func _birra_bevuta(chi: int) -> void:
	for q in S["n"]:
		if ab(q, "yto"):
			pesca(q, 1)
	for q in da_qui(chi, false):
		if ab(q, "lemonade") and carne(q) and S["g"][q]["vita"] < S["g"][q]["max"] and S["g"][q]["vita"] > 0 and not S["g"][q]["mano"].is_empty():
			var o := _opz_mano(q)
			o.append({"k": "no", "t": "No", "sola": true})
			var r := await chiedi(q, "lemonade", "Lemonade Jim", "%s beve una Birra: scarti una carta per recuperare anche tu 1 punto vita?" % nome(chi), o, 1, 1, "p_lemonade")
			if r[0] != "no":
				butta(q, int(r[0].substr(1)))
				await cura(q, 1)
				suzy()

func elimina(p: int, da: int) -> void:
	var g: Dictionary = S["g"][p]
	if le(p, "sam"):
		g["leg"] = false
		g["fama"] = 0
		g["vita"] = min(4, g["max"])
		dico("Vulture Sam (%s) non muore: torna sul lato normale con %d punti vita." % [nome(p), g["vita"]])
		await mostra("torna", {"p": p, "img": "p_sam", "t": "Vulture Sam si rialza!"}, 2.4)
		return
	if in_campo(p, "vfantasma") >= 0:
		g["vivo"] = false
		g["fant"] = true
		g["vita"] = 0
		g["car"] = 0
		dico("%s dovrebbe uscire, ma il Vagone fantasma lo tiene in gioco." % nome(p))
		await mostra("torna", {"p": p, "c": in_campo(p, "vfantasma"), "t": "%s resta in gioco come fantasma" % nome(p)}, 2.6)
		await controlla_fine(-1, -1)
		return
	g["vivo"] = false
	g["ombra"] = false
	g["vita"] = 0
	g["scoperto"] = true
	if S["primo_morto"] < 0:
		S["primo_morto"] = p
	dico("%s è eliminato: era %s." % [nome(p), _il_ruolo(g["ruolo"])])
	if da >= 0 and da != p:
		S["stat"][da]["uccisi"] += 1
	await mostra("morte", {"p": p, "da": da, "img": "r_" + g["ruolo"], "t": "%s è eliminato: era %s" % [nome(p), _il_ruolo(g["ruolo"])]}, 3.4)
	var ricercato := eq(p, "ricercato")
	var sam := -1
	for q in da_qui(p, false):
		if ab(q, "sam"):
			sam = q
			break
	if sam >= 0:
		var l: Array = g["mano"] + g["gioco"]
		g["mano"] = []
		g["gioco"] = []
		S["g"][sam]["mano"].append_array(l)
		if not l.is_empty():
			dico("Vulture Sam (%s) prende le %d carte di %s." % [nome(sam), l.size(), nome(p)])
	_svuota(p)
	if not ombre():
		g["pep"] = 0
	g["car"] = 0
	sistema()
	await controlla_fine(p, da)
	for q in da_qui(p, false):
		if ab(q, "greg"):
			await cura(q, 2)
		if ab(q, "herb"):
			pesca(q, 2)
	if da >= 0 and da != p and dentro(da):
		if ricercato:
			pesca(da, 2)
			S["g"][da]["pep"] += 1
			dico("%s riscuote la ricompensa del Ricercato." % nome(da))
		if g["ruolo"] == "fuorilegge" or S["tre"]:
			pesca(da, 3)
			dico("%s pesca 3 carte di ricompensa." % nome(da))
			await mostra("pesca", {"p": da, "n": 3, "t": "%s pesca 3 carte di ricompensa" % nome(da)}, 1.5)
		elif g["ruolo"] == "vice" and S["g"][da]["ruolo"] == "sceriffo":
			dico("Lo Sceriffo ha ucciso un suo Vice: scarta tutte le sue carte!")
			for c in S["g"][da]["mano"] + S["g"][da]["gioco"]:
				scarta(c)
			S["g"][da]["mano"] = []
			S["g"][da]["gioco"] = []
			await mostra("testo", {"p": da, "t": "Lo Sceriffo ha ucciso un Vice: scarta tutte le sue carte"}, 2.6)
	suzy()

func controlla_fine(morto: int, da: int) -> void:
	var vivi := []
	var c := {"sceriffo": 0, "vice": 0, "fuorilegge": 0, "rinnegato": 0}
	for p in S["n"]:
		if S["g"][p]["vivo"] or S["g"][p]["fant"]:
			vivi.append(p)
			c[S["g"][p]["ruolo"]] += 1
	if S["wws"] == "wildwest" or S["tre"]:
		if S["tre"] and S["wws"] != "wildwest" and morto >= 0 and da >= 0 and da != morto:
			var preda: String = {"vice": "rinnegato", "rinnegato": "fuorilegge", "fuorilegge": "vice"}[S["g"][da]["ruolo"]]
			if S["g"][morto]["ruolo"] == preda and vivi.size() == 2:
				await _fine("uno", [da], "%s ha eliminato la sua preda, %s." % [nome(da), _il_ruolo(preda)])
		if vivi.size() == 1:
			await _fine("uno", vivi, "%s è l'ultimo rimasto in gioco." % nome(vivi[0]))
		elif vivi.is_empty():
			await _fine("nessuno", [], "Sono morti tutti.")
		return
	if c["sceriffo"] == 0:
		if vivi.size() == 1 and c["rinnegato"] == 1:
			await _fine("rinnegato", vivi, "Il Rinnegato è rimasto solo: è lui il nuovo Sceriffo.")
		await _fine("fuorilegge", _con_ruolo(["fuorilegge"]), "Lo Sceriffo è morto.")
	elif c["fuorilegge"] == 0 and c["rinnegato"] == 0:
		await _fine("legge", _con_ruolo(["sceriffo", "vice"]), "Tutti i Fuorilegge e il Rinnegato sono stati eliminati.")

func _con_ruolo(r: Array) -> Array:
	var l := []
	for p in S["n"]:
		if S["g"][p]["ruolo"] in r:
			l.append(p)
	return l

func _fine(chi: String, l: Array, perche: String) -> void:
	S["vince"] = chi
	if chi in ["legge", "fuorilegge"]:        # il Rinnegato ombra vince con la parte in cui sta
		for p in S["n"]:
			if not S["g"][p]["vivo"] and S["g"][p]["lato"] == ("vice" if chi == "legge" else "fuorilegge") and not (p in l):
				l.append(p)
	S["vincono"] = l
	S["motivo"] = perche
	S["fase"] = "fine"
	S["dom"] = vuoto(S["n"], null)
	for p in S["n"]:
		S["g"][p]["scoperto"] = true
	var t: String = {"legge": "Vince la Legge!", "fuorilegge": "Vincono i Fuorilegge!", "rinnegato": "Vince il Rinnegato!", "nessuno": "Non vince nessuno."}.get(chi, "")
	if chi == "uno":
		t = "Vince %s!" % nome(l[0])
	S["titolo_fine"] = t
	dico(t + " " + perche)
	cambiato.emit()
	await mai

# ================================================================== colpi e difese
## carte con cui p puo' annullare un colpo
func _mancati(p: int, bang := true) -> Array:
	var o := []
	var g: Dictionary = S["g"][p]
	var coda := ha(p, "vcoda")
	for c in g["mano"]:
		var t := Dati.tipo(c)
		var ok := false
		if t in ["mancato", "schivata", "ritorno", "giulatesta", "scansato", "cactus"]:
			ok = not (t == "mancato" and ab(p, "spencer"))
		if t == "bang" and (ab(p, "janet") or evento("resa")):
			ok = true
		if ab(p, "elena") or le(p, "janet") or (coda and Dati.bordo(t) == "b"):
			ok = true
		if ok:
			o.append({"k": "c%d" % c, "t": Dati.nome(t), "c": c})
	if eff(p):
		for c in g["gioco"]:
			var t := Dati.tipo(c)
			if (t in ["placca", "sombrero", "cappello", "bibbia"] and not (c in g["nuove"])) or t == "vbagagli" or (t == "cassa" and int(S["car"].get(c, 0)) >= 2) or (coda and Dati.bordo(t) == "b" and not (t in ["vcoda", "vfantasma", "fantasma"])):
				o.append({"k": "c%d" % c, "t": Dati.nome(t), "c": c})
	return o

func _usa_mancato(p: int, k: String, da: int, colpo_c: int, vero_bang: bool) -> void:
	var c := int(k.substr(1))
	var t := Dati.tipo(c)
	var dalla_mano: bool = c in S["g"][p]["mano"]
	if t == "cassa" and not dalla_mano:
		usa_carica(p, c, 2)
	else:
		butta(p, c)
	dico("%s annulla con %s." % [nome(p), Dati.nome(t)])
	await mostra("mancato", {"p": p, "da": da, "c": c, "t": "Mancato!" if t != "bang" else "%s usa un BANG! come Mancato!" % nome(p)}, 1.5)
	if t in ["schivata", "bibbia"]:
		pesca(p, 1)
	if t == "scansato" and colpo_c >= 0:
		riprendi_carta(p, colpo_c)
	if t == "giulatesta" and await _potenzia(p, c, 2, "la riprendi in mano"):
		riprendi_carta(p, c)
	if t == "cactus" and carne(p):
		var x := await estrai(p, "Cactus", func(x): return seme(x) in ["C", "Q"], Dati.img(c))
		if x >= 0 and seme(x) in ["C", "Q"]:
			await cura(p, 1)
	if dalla_mano:
		_molly(p, 1)
	if vero_bang and t == "mancato" and da >= 0 and ab(da, "emiliano"):
		riprendi_carta(da, c)
	suzy()
	await fantasmi()
	if t == "ritorno" and da >= 0 and dentro(da) and carne(da):
		await colpo(p, da, {"nome": "Ritorno di fiamma"})

## le carte di Quadri degli altri non toccano Apache Kid e chi ha il Calumet
func immune(a: int, da: int, c: int) -> bool:
	return c >= 0 and da != a and seme(c) == "Q" and (ab(a, "apache") or eq(a, "calumet"))

## carte marroni (non BANG!, non colpi): Fuga e Mick Defender possono evitarle
func evita(a: int, da: int, c: int, t: String, solo := false) -> bool:
	if a == da:
		return false
	if t in ["indiani", "duello"] and ha(a, "vprigionieri"):
		dico("%s è al sicuro nel Vagone prigione." % nome(a))
		await mostra("testo", {"p": a, "c": in_campo(a, "vprigionieri"), "t": "%s è al sicuro nel Vagone prigione" % nome(a)})
		return true
	if await _ignora(a, da, c, solo):
		return true
	if immune(a, da, c):
		dico("%s non fa effetto su %s (Quadri)." % [Dati.nome(t), nome(a)])
		await mostra("testo", {"p": a, "t": "Le carte di Quadri non toccano %s" % nome(a)})
		return true
	var o := []
	for x in S["g"][a]["mano"]:
		if Dati.tipo(x) == "fuga":
			o.append({"k": "c%d" % x, "t": "Fuga", "c": x})
	if ab(a, "mick"):
		o.append_array(_mancati(a))
	if o.is_empty():
		return false
	o.append({"k": "no", "t": "Subisco", "sola": true})
	var r := await chiedi(a, "evita", Dati.nome(t), "%s gioca %s. Vuoi evitarne l'effetto?" % [nome(da), Dati.nome(t)], o, 1, 1, Dati.img(c) if c >= 0 else "")
	if r[0] == "no":
		return false
	var x := int(r[0].substr(1))
	butta(a, x)
	dico("%s evita %s con %s." % [nome(a), Dati.nome(t), Dati.nome(Dati.tipo(x))])
	await mostra("mancato", {"p": a, "da": da, "c": x, "t": "%s la scampa" % nome(a)}, 1.5)
	_molly(a, 1)
	suzy()
	return true

## Ms. Abigail e Jourdonnais leggendario: carte marroni che non li toccano
func _ignora(a: int, da: int, c: int, solo: bool) -> bool:
	if c < 0 or da == a or da < 0:
		return false
	var figura: bool = Dati.MAZZO[c][1] in ["J", "Q", "K", "A"]
	if solo and figura and ab(a, "abigail"):
		dico("Ms. Abigail (%s) ignora la carta." % nome(a))
		await mostra("testo", {"p": a, "img": "p_abigail", "t": "Ms. Abigail non fa una piega"})
		return true
	if le(a, "jourdonnais"):
		var x := await estrai(a, "Jourdonnais", func(x): return Dati.MAZZO[x][1] in ["J", "Q", "K", "A"], "l_jourdonnais")
		return x >= 0 and Dati.MAZZO[x][1] in ["J", "Q", "K", "A"]
	return false

## Henry Block: chi gli tocca una carta e' bersaglio di un BANG!. Falso se il ladro non puo' continuare.
func _henry(da: int, a: int) -> bool:
	if ab(a, "henry") and da != a:
		dico("Henry Block (%s) spara a chi gli tocca le carte." % nome(a))
		await colpo(a, da, {"nome": "Henry Block"})
		return dentro(da) and dentro(a)
	return true

## Un colpo contro a. o: carta (numero o -1), bang (e' una vera carta BANG!), serve (quanti Mancato!), danno, marrone, nome. Vero se colpisce.
func colpo(da: int, a: int, o: Dictionary) -> bool:
	if not dentro(a):
		return false
	var cc: int = o.get("carta", -1)
	var vero: bool = o.get("bang", false)
	if o.get("marrone", true) and not o.get("deviato", false) and await _ignora(a, da, cc, o.get("solo", vero)):
		return false
	if vero and cc >= 0 and not o.get("deviato", false) and ab(a, "evan"):
		var l := da_qui(a, false).filter(func(q): return q != da and dist(a, q) <= 1)
		var m: Array = S["g"][a]["mano"].filter(func(x): return seme(x) == seme(cc))
		if not l.is_empty() and not m.is_empty():
			var oo := _opz_carte(m)
			oo.append({"k": "no", "t": "Lo affronto io", "sola": true})
			var r := await chiedi(a, "devia", "Evan Babbit", "Vuoi scartare una carta di %s per deviare il BANG! su un altro?" % Dati.SEMI[seme(cc)], oo, 1, 1, Dati.img(cc))
			if r[0] != "no":
				var q := await _chi(a, l, "Evan Babbit", "Su chi lo devii?", "p_evan")
				butta(a, int(r[0].substr(1)))
				_ostile(a, q, .7)
				dico("Evan Babbit (%s) devia il BANG! su %s." % [nome(a), nome(q)])
				await mostra("bang", {"p": a, "a": q, "c": cc, "t": "Evan Babbit devia il colpo su %s" % nome(q)}, 1.5)
				_molly(a, 1)
				suzy()
				o["deviato"] = true
				return await colpo(da, q, o)
	var piena: bool = S["g"][a]["vita"] == S["g"][a]["max"]
	if o.get("big", false):
		S["zitto"] = a
	S["carta_colpo"] = cc
	var preso := await _colpo(da, a, o)
	S["zitto"] = -1
	S["carta_colpo"] = -1
	var mio: bool = da >= 0 and da == S["turno"]
	if preso and mio and a != da:
		S["t"]["colpiti"][a] = true
		if S["t"]["colpiti"].size() >= 2:
			S["t"]["fatti"]["banda"] = true
		if vero and piena:
			S["t"]["fatti"]["rapida"] = true
	if vero and o.get("salvo", false) and da >= 0 and dentro(da):
		if mio:
			S["t"]["fatti"]["orgoglio"] = true
		if ab(da, "mary"):
			pesca(da, 1)
			dico("Bloody Mary (%s) pesca 1 carta." % nome(da))
		if o.get("buntline", false) and dentro(a) and not S["g"][a]["mano"].is_empty():
			var r := await chiedi(a, "scarta", "Buntline Special", "Il colpo è annullato, ma devi scartare una carta dalla mano.", _opz_mano(a), 1, 1)
			butta(a, int(r[0].substr(1)))
			suzy()
	return preso

func _colpo(da: int, a: int, o: Dictionary) -> bool:
	var c: int = o.get("carta", -1)
	var bang: bool = o.get("bang", false)
	if o.has("ostile"):
		_ostile(da, a, o["ostile"])
	if c >= 0 and o.get("marrone", true) and immune(a, da, c):
		dico("%s: il colpo è di Quadri e non lo tocca." % nome(a))
		await mostra("testo", {"p": a, "t": "Le carte di Quadri non toccano %s" % nome(a)})
		return false
	var serve: int = o.get("serve", 1)
	if o.get("inevitabile", false):
		serve = 0
	var salvo := false
	if serve > 0:
		var barili := []
		if ab(a, "jourdonnais"):
			barili.append("")
		if ha(a, "barile"):
			barili.append(Dati.img(in_campo(a, "barile")))
		for b in barili:
			if serve <= 0:
				break
			var x := await estrai(a, "Barile" if b != "" else "Jourdonnais", func(x): return seme(x) == "C", b)
			if x >= 0 and seme(x) == "C":
				serve -= 1
		if serve > 0:
			var l := _mancati(a)
			if o.get("fuga", false):
				for x in S["g"][a]["mano"]:
					if Dati.tipo(x) == "fuga":
						l.append({"k": "c%d" % x, "t": "Fuga", "c": x, "sola": serve > 1})
			if l.size() >= serve or (serve > 1 and l.any(func(q): return q.get("sola", false))):
				var da_chi: String = nome(da) if da >= 0 else ""
				var img: String = Dati.img(c) if c >= 0 else o.get("img", "")
				l.append({"k": "no", "t": "Incasso il colpo", "sola": true})
				var tt: String = "%s ti spara%s." % [da_chi, "" if bang else " (%s)" % o.get("nome", "colpo")] if da >= 0 else "Sei bersaglio di un BANG! (%s)." % o.get("nome", "")
				if serve > 1:
					tt += " Servono %d Mancato!." % serve
				var r := await chiedi(a, "difesa", "Ti sparano!", tt, l, min(serve, l.size() - 1), serve, img)
				if r[0] != "no":
					serve = 0
					for x in r:
						if Dati.tipo(int(x.substr(1))) == "fuga":
							butta(a, int(x.substr(1)))
							await mostra("mancato", {"p": a, "da": da, "c": int(x.substr(1)), "t": "%s se la dà a gambe" % nome(a)}, 1.5)
							_molly(a, 1)
						else:
							await _usa_mancato(a, x, da, c, bang)
		salvo = serve <= 0
	if salvo:
		o["salvo"] = true
		dico("Colpo mancato: %s si salva." % nome(a))
		if bang and ab(a, "emiliano"):
			riprendi_carta(a, c)
		return false
	if not dentro(a):
		return false
	var taglia := bang and ha(a, "taglia")
	if da >= 0:
		S["stat"][da]["colpi"] += 1
	await danno(a, o.get("danno", 1), da)
	if da >= 0 and dentro(da):
		if taglia:
			pesca(da, 1)
			dico("%s riscuote la Taglia." % nome(da))
		if o.get("arma", false) and ha(da, "shotgun") and dentro(a) and not S["g"][a]["mano"].is_empty():
			var r := await chiedi(a, "scarta", "Shotgun", "Il fucile di %s ti fa scartare una carta." % nome(da), _opz_mano(a), 1, 1, Dati.img(in_campo(da, "shotgun")))
			butta(a, int(r[0].substr(1)))
			suzy()
	return true

# ================================================================== fase 2: giocare
func puo_bang(p: int) -> bool:
	if evento("sermone"):
		return false
	var mx: int = (2 if evento("sparatoria") else 1) + (1 if ha(p, "dragoon") else 0) + usato("bandoliera")
	return S["t"]["bang"] < mx or ab(p, "willy") or ha(p, "volcanic")

func usato(k: String) -> int:
	return S["t"]["ab"].get(k, 0)

func segna(k: String) -> void:
	S["t"]["ab"][k] = usato(k) + 1

## A chi si puo' giocare una carta: null = non si puo', [] = senza bersaglio, altrimenti i bersagli.
func bersagli(p: int, t: String):
	var g: Dictionary = S["g"][p]
	var altri := da_qui(p, false)
	var l := []
	match t:
		"bang", "sventagliata", "colporapido", "flintlock", "coltello":
			for q in a_tiro(p):
				if t == "bang" and ha(q, "vprivato") and S["g"][q]["mano"].is_empty():
					continue
				if t == "bang" and le(q, "paul") and g["mano"].size() < 2:
					continue
				l.append(q)
		"squaw", "frusta", "rapinatreno":
			for q in altri:
				if not S["g"][q]["gioco"].is_empty():
					l.append(q)
		"grimaldello":
			for q in altri:
				if not S["g"][q]["mano"].is_empty():
					l.append(q)
		"freccia":
			l = altri
		"bomba":
			if riserva() < 3:
				return null
			for q in altri:
				if in_campo(q, "bomba") < 0:
					l.append(q)
		"scambio":
			for q in altri:
				if not _scambi(p, q).is_empty():
					l.append(q)
		"carovana", "ricarica", "prossima", "ricercatissimi", "tuttovapore":
			return []
		"ruggine":
			for q in altri:
				if S["g"][q]["car"] > 0 or S["g"][q]["gioco"].any(func(c): return S["car"].has(c)):
					return []
			return null
		"serbatoio":
			return [] if treno() and not S["tr"]["vag"].is_empty() else null
		"saccosoldi":
			if S["scarti"].is_empty():
				return null
			var x := Dati.tipo(S["scarti"][-1])
			if Dati.bordo(x) != "m" or x == "saccosoldi" or (x in ["bang", "sventagliata", "coltello", "rapinatreno"] and not puo_bang(p)):
				return null
			return bersagli(p, x)
		"panico":
			for q in altri:
				if dist(p, q) <= 1 and ncarte(q) > 0:
					l.append(q)
		"catbalou", "ragtime", "conestoga", "cancan":
			for q in altri:
				if ncarte(q) > 0:
					l.append(q)
		"pugno", "derringer", "pugnale":
			for q in altri:
				if dist(p, q) <= 1:
					l.append(q)
		"tomahawk":
			for q in altri:
				if dist(p, q) <= 2:
					l.append(q)
		"pepperbox":
			l = a_tiro(p)
		"springfield", "fucile", "duello":
			l = altri
		"diligenza", "wellsfargo", "gatling", "indiani", "emporio", "ponyexpress", "howitzer", "tornado", "banditi":
			return []
		"poker":
			for q in altri:
				if not S["g"][q]["mano"].is_empty():
					return []
			return null
		"rissa":
			for q in altri:
				if ncarte(q) > 0:
					return []
			return null
		"birra":
			return [] if carne(p) and g["vita"] < g["max"] and in_gioco().size() > 2 and not evento("reverendo") else null
		"whisky", "borraccia", "ultimogiro", "goccetto":
			return [] if carne(p) and g["vita"] < g["max"] else null
		"saloon":
			for q in da_qui(p):
				if carne(q) and S["g"][q]["vita"] < S["g"][q]["max"]:
					return []
			return null
		"tequila", "bicchierino":
			for q in da_qui(p):
				if carne(q) and S["g"][q]["vita"] < S["g"][q]["max"]:
					l.append(q)
		"prigione":
			for q in altri:
				if S["g"][q]["ruolo"] != "sceriffo" and in_campo(q, "prigione") < 0:
					l.append(q)
		"serpente", "taglia":
			for q in altri:
				if in_campo(q, t) < 0:
					l.append(q)
		"fantasma":
			for q in S["n"]:
				if not dentro(q):
					l.append(q)
		"mancato", "schivata", "ritorno", "salvo", "fuga", "mira", "giulatesta", "scansato", "cactus":
			return null
		_:
			if Dati.bordo(t) == "a" and riserva() < 3:
				return null
			return [] if in_campo(p, t) < 0 else null     # carte blu e verdi davanti a se'
	return null if l.is_empty() else l

## come sopra, ma giocando la carta dalla mano: le verdi e le arancioni si mettono davanti a se' e si usano dopo
func da_mano(p: int, t: String):
	if Dati.bordo(t) == "v":
		return [] if in_campo(p, t) < 0 else null
	if Dati.bordo(t) == "a" and t != "bomba":
		return [] if in_campo(p, t) < 0 and riserva() >= 3 else null
	return bersagli(p, t)

const CON_SCARTO := ["springfield", "ragtime", "rissa", "whisky", "tequila"]

func _voce(k: String, t: String, b, altro := {}) -> Dictionary:
	var o := {"k": k, "t": t}
	if b != null and not b.is_empty():
		o["b"] = b
	o.merge(altro)
	return o

## tutto quello che p puo' fare adesso nella fase 2
func azioni(p: int) -> Array:
	var g: Dictionary = S["g"][p]
	var o := []
	var pb := puo_bang(p)
	var tiro = bersagli(p, "bang")
	var veri := []         # carte che valgono come BANG! per Mira, Cecchino, Rimbalzo...
	for c in g["mano"]:
		if S["seme"] != "" and seme(c) != S["seme"]:
			continue
		var t := Dati.tipo(c)
		var come_bang := t == "bang"
		if not come_bang and ((t == "mancato" and ab(p, "janet")) or ab(p, "annie") or evento("resa") or ha(p, "lemat") or le(p, "janet")):
			come_bang = true
		if come_bang:
			veri.append(c)
			if pb and tiro != null:
				o.append(_voce(("c%d" if t == "bang" else "b%d") % c, "Spara" if t == "bang" else "Usala come BANG!", tiro, {"c": c}))
			elif t == "bang" and false:
				pass
		if not evento("sermone") and tiro != null and seme(c) == "F" and ab(p, "flower") and usato("flower") == 0:
			o.append(_voce("f%d" % c, "BANG! in più di Black Flower", tiro, {"c": c}))
		if t == "bang":
			if ab(p, "ringer") and usato("ringer") == 0 and not evento("sermone"):
				o.append(_voce("r%d" % c, "Usala come Gatling", null, {"c": c}))
			continue
		if t in ["sventagliata", "coltello", "rapinatreno"] and not pb:
			continue
		if evento("giudice") and Dati.bordo(t) != "m":
			continue
		if t in CON_SCARTO and g["mano"].size() < 2:
			continue
		if t == "birra" and gold() and not evento("reverendo"):
			o.append(_voce("p%d" % c, "Prendi 1 pepita", null, {"c": c}))
		var b = da_mano(p, t)
		if b != null:
			var et := "Gioca"
			if Dati.bordo(t) != "m" and b.is_empty():
				et = "Metti in gioco"
			o.append(_voce("c%d" % c, et, b, {"c": c}))
	if pb and tiro != null:
		for c in g["mano"]:
			if Dati.tipo(c) == "mira" and (S["seme"] == "" or seme(c) == S["seme"]) and veri.any(func(x): return x != c):
				o.append(_voce("m%d" % c, "Gioca con un BANG!", tiro, {"c": c}))
		if evento("cecchino") and veri.size() >= 2:
			o.append(_voce("cecchino", "Cecchino: 2 BANG! insieme", tiro, {"img": "e_cecchino"}))
	if evento("rimbalzo") and not veri.is_empty() and not evento("sermone"):
		var l := []
		for q in da_qui(p, false):
			if not S["g"][q]["gioco"].is_empty():
				l.append(q)
		if not l.is_empty():
			o.append(_voce("rimbalzo", "Rimbalzo: BANG! contro una carta", l, {"img": "e_rimbalzo"}))
	if eff(p):
		for c in g["gioco"]:
			var t := Dati.tipo(c)
			if Dati.bordo(t) == "v" and not (c in g["nuove"]) and not (t in ["placca", "sombrero", "cappello", "bibbia"]):
				var b = null
				match t:
					"ponyexpress", "howitzer":
						b = []
					_:
						b = bersagli(p, t)
				if b != null:
					o.append(_voce("v%d" % c, "Usa", b, {"c": c}))
	# abilita'
	var ferito: bool = carne(p) and g["vita"] < g["max"]
	_azioni_nuove(p, o, tiro, ferito)
	if ab(p, "sid") and ferito and g["mano"].size() >= 2:
		o.append(_voce("sid", "Scarta 2 carte: +1 punto vita", null, {"img": "p_sid"}))
	if ab(p, "chuck") and carne(p) and g["vita"] > 1:
		o.append(_voce("chuck", "Perdi 1 punto vita: pesca 2 carte", null, {"img": "p_chuck"}))
	if ab(p, "jose") and usato("jose") < 2 and g["mano"].any(func(c): return Dati.bordo(Dati.tipo(c)) == "b"):
		o.append(_voce("jose", "Scarta una carta blu: pesca 2 carte", null, {"img": "p_jose"}))
	if ab(p, "doc") and usato("doc") == 0 and g["mano"].size() >= 2 and tiro != null:
		o.append(_voce("doc", "Scarta 2 carte: spara un BANG!", tiro, {"img": "p_doc"}))
	if ab(p, "will") and usato("will") == 0 and not g["mano"].is_empty():
		o.append(_voce("will", "Usa una carta come Emporio", null, {"img": "p_will"}))
	if ab(p, "flint") and usato("flint") == 0 and not g["mano"].is_empty():
		var l := []
		for q in da_qui(p, false):
			if not S["g"][q]["mano"].is_empty():
				l.append(q)
		if not l.is_empty():
			o.append(_voce("flint", "Scambia 1 carta con 2 a caso", l, {"img": "p_flint"}))
	if ab(p, "lee") and S["ultima"] != "" and g["mano"].any(func(c): return Dati.tipo(c) == "bang" or evento("resa")):
		var b = bersagli(p, S["ultima"])
		if b != null:
			o.append(_voce("lee", "Scarta un BANG!: ripeti %s" % Dati.nome(S["ultima"]), b, {"img": "p_lee"}))
	if gold():
		if ab(p, "jacky") and g["pep"] >= 2 and tiro != null:
			o.append(_voce("jacky", "Paga 2 pepite: spara un BANG!", tiro, {"img": "p_jacky"}))
		if ab(p, "raddie") and g["pep"] >= 1 and usato("raddie") < 2:
			o.append(_voce("raddie", "Paga 1 pepita: pesca 1 carta", null, {"img": "p_raddie"}))
		if ab(p, "josh") and g["pep"] >= 2:
			o.append(_voce("josh", "Paga 2 pepite: equipaggiamento a sorpresa", null, {"img": "p_josh"}))
		if eq(p, "setaccio") and g["pep"] >= 1 and usato("setaccio") < 2:
			o.append(_voce("setaccio", "Paga 1 pepita: pesca 1 carta", null, {"img": "g_setaccio"}))
		if eq(p, "zaino") and g["pep"] >= 2 and ferito:
			o.append(_voce("zaino", "Paga 2 pepite: +1 punto vita", null, {"img": "g_zaino"}))
		for i in S["eqf"].size():
			var e: String = S["eqf"][i]
			if g["pep"] >= costo(p, e):
				for v in _usi(p, e):
					o.append(_voce("e%d%s" % [i, v[0]], v[1], v[2], {"img": "g_" + e, "costo": costo(p, e)}))
		for q in da_qui(p, false):
			for e in S["g"][q]["equip"]:
				if g["pep"] > int(Dati.J["equip"][e]["c"]):
					o.append(_voce("x%d_%s" % [q, e], "Fai scartare a %s (%d pepite)" % [nome(q), int(Dati.J["equip"][e]["c"]) + 1], null, {"img": "g_" + e, "costo": int(Dati.J["equip"][e]["c"]) + 1}))
	if evento("dorothy") and usato("dorothy") == 0:
		var l := []
		for q in da_qui(p, false):
			if not S["g"][q]["mano"].is_empty():
				l.append(q)
		if not l.is_empty():
			o.append(_voce("dorothy", "Obbliga qualcuno a giocare una carta", l, {"img": "e_dorothy"}))
	if evento("rosa") and usato("rosa") == 0:
		o.append(_voce("rosa", "Scambia il posto con chi sta alla tua destra", null, {"img": "e_rosa"}))
	if evento("gag"):
		var l := []
		for q in da_qui(p, false):
			if not S["g"][q]["bot"] and carne(q):
				l.append(q)
		if not l.is_empty():
			o.append(_voce("gag", "Ha parlato! Perde 1 punto vita", l, {"img": "e_gag"}))
	var fine := {"k": "fine", "t": "FINE DEL TURNO"}
	if S["legge"] >= 0 and S["legge"] in g["mano"] and o.any(func(x): return x.get("c", -1) == S["legge"]):
		fine = {}
	if not fine.is_empty():
		o.append(fine)
	return o

func costo(p: int, e: String) -> int:
	return max(0, int(Dati.J["equip"][e]["c"]) - (1 if ab(p, "luzena") and usato("luzena") == 0 else 0))

## modi di usare un equipaggiamento: [suffisso, etichetta, bersagli]
func _usi(p: int, e: String) -> Array:
	var l := []
	match e:
		"complice":
			for t in ["emporio", "duello", "catbalou"]:
				var b = bersagli(p, t)
				if b != null:
					l.append([":" + t, "Compra: vale %s" % Dati.nome(t), b])
		"bottiglia":
			for t in ["panico", "birra", "bang"]:
				var b = bersagli(p, t)
				if b != null:
					l.append([":" + t, "Compra: vale %s" % Dati.nome(t), b])
		"bicchierino":
			var b = bersagli(p, "bicchierino")
			if b != null:
				l.append(["", "Compra", b])
		"ricercato":
			var b := []
			for q in da_qui(p, false):
				if not eq(q, "ricercato"):
					b.append(q)
			if not b.is_empty():
				l.append(["", "Compra", b])
		"union", "corsaoro", "rhum":
			if e != "rhum" or (carne(p) and S["g"][p]["vita"] < S["g"][p]["max"]):
				l.append(["", "Compra", []])
		_:
			if not eq(p, e):
				l.append(["", "Compra", []])
	return l

func _fase_gioca(p: int) -> void:
	while dentro(p) and not S["t"].get("corsaoro", false) and not S["t"].get("espresso", false):
		var o := azioni(p)
		var r := await chiedi(p, "turno", "Tocca a te", "", o)
		if r[0] == "fine":
			return
		await esegui(p, r[0])
		suzy()
		await fantasmi()

func _scegli_bang(p: int, titolo: String, n: int, img := "", escluse := []) -> Array:
	var o := []
	for c in S["g"][p]["mano"]:
		var t := Dati.tipo(c)
		if c in escluse or (S["seme"] != "" and seme(c) != S["seme"]):
			continue
		if t == "bang" or (t == "mancato" and ab(p, "janet")) or ab(p, "annie") or evento("resa") or ha(p, "lemat") or le(p, "janet"):
			o.append({"k": "c%d" % c, "t": Dati.nome(t), "c": c})
	if o.size() <= n:
		return o.map(func(x): return int(x["k"].substr(1)))
	var r := await chiedi(p, "scarta", titolo, "Scegli %s da usare." % ("il BANG!" if n == 1 else "%d BANG!" % n), o, n, n, img)
	return r.map(func(x): return int(x.substr(1)))

func esegui(p: int, scelta: String) -> void:
	var kk := scelta.split(">")
	var k := kk[0]
	var b := int(kk[1]) if kk.size() > 1 else -1
	var g: Dictionary = S["g"][p]
	var ini := k.substr(0, 1)
	var num := k.substr(1)
	if num.is_valid_int() and ini in ["c", "b", "f", "r", "m", "v", "p"]:
		var c := int(num)
		var t := Dati.tipo(c)
		match ini:
			"b", "c":
				if ini == "b" or t == "bang":
					S["t"]["bang"] += 1
					S["t"]["giocate"] += 1
					await _spara_bang(p, c, b, {})
				elif Dati.bordo(t) == "m":
					await _gioca_marrone(p, c, b)
				else:
					await _metti(p, c, b)
			"f":
				segna("flower")
				S["t"]["giocate"] += 1
				await _spara_bang(p, c, b, {})
			"r":
				segna("ringer")
				S["t"]["giocate"] += 1
				butta(p, c)
				dico("%s usa un BANG! come Gatling." % nome(p))
				await mostra("gioca", {"p": p, "c": c, "t": "%s: BANG! come Gatling" % nome(p)})
				await effetto(p, "gatling", c, -1)
			"m":
				var l := await _scegli_bang(p, "Mira", 1, "", [c])
				if l.is_empty():
					return
				butta(p, c)
				S["t"]["bang"] += 1
				S["t"]["giocate"] += 2
				await mostra("gioca", {"p": p, "a": b, "c": c, "t": "%s prende la Mira" % nome(p)}, 1.2)
				await _spara_bang(p, l[0], b, {"danno": 2})
			"v":
				butta(p, c)
				S["t"]["giocate"] += 1
				dico("%s usa %s%s." % [nome(p), Dati.nome(t), " su " + nome(b) if b >= 0 else ""])
				await mostra("gioca", {"p": p, "a": b, "c": c, "t": _frase(p, t, b)})
				await effetto(p, t, c, b)
			"p":
				butta(p, c)
				g["pep"] += 1
				S["t"]["giocate"] += 1
				dico("%s gioca una Birra per una pepita." % nome(p))
				await mostra("gioca", {"p": p, "c": c, "t": "%s prende 1 pepita" % nome(p)}, 1.3)
				await _birra_bevuta(p)
		S["t"]["camp"] = false
		if not (Dati.tipo(c) in S["t"]["tipi"]):
			S["t"]["tipi"].append(Dati.tipo(c))
		return
	if await _esegui_nuove(p, k, ini, num, b):
		return
	if ini == "e" and num.substr(0, 1).is_valid_int():
		await _compra(p, int(num.substr(0, 1)), num.split(":")[1] if ":" in num else "", b)
		return
	if ini == "x" and "_" in num:
		var pz := num.split("_")
		var q := int(pz[0])
		var e := pz[1]
		g["pep"] -= int(Dati.J["equip"][e]["c"]) + 1
		S["g"][q]["equip"].erase(e)
		S["eqs"].append(e)
		_ostile(p, q, .6)
		dico("%s fa scartare %s a %s." % [nome(p), Dati.J["equip"][e]["n"], nome(q)])
		await mostra("testo", {"p": p, "a": q, "img": "g_" + e, "t": "%s perde %s" % [nome(q), Dati.J["equip"][e]["n"]]})
		return
	match k:
		"cecchino":
			var l := await _scegli_bang(p, "Cecchino", 2, "e_cecchino")
			butta(p, l[1])
			S["t"]["bang"] += 1
			S["t"]["giocate"] += 2
			await _spara_bang(p, l[0], b, {"serve": 2})
		"rimbalzo":
			var l := await _scegli_bang(p, "Rimbalzo", 1, "e_rimbalzo")
			butta(p, l[0])
			S["t"]["giocate"] += 1
			_ostile(p, b, .6)
			var c := await _quale(p, b, "Rimbalzo", "Contro quale carta spari?", true)
			await mostra("gioca", {"p": p, "a": b, "c": l[0], "t": "Rimbalzo contro %s" % Dati.nome(Dati.tipo(c))})
			var o := _mancati(b)
			if not o.is_empty():
				o.append({"k": "no", "t": "Lascio perdere la carta", "sola": true})
				var r := await chiedi(b, "rimbalzo", "Rimbalzo", "Vuoi giocare un Mancato! per salvare %s?" % Dati.nome(Dati.tipo(c)), o, 1, 1, Dati.img(c))
				if r[0] != "no":
					await _usa_mancato(b, r[0], p, l[0], true)
					return
			if c in S["g"][b]["gioco"]:
				butta(b, c)
				dico("%s perde %s di rimbalzo." % [nome(b), Dati.nome(Dati.tipo(c))])
		"sid", "doc":
			var r := await chiedi(p, "scarta", Dati.pers(k)["n"], "Scegli 2 carte da scartare.", _opz_mano(p), 2, 2, "p_" + k)
			var tutte_quadri := true
			for x in r:
				if seme(int(x.substr(1))) != "Q":
					tutte_quadri = false
				butta(p, int(x.substr(1)))
			if k == "sid":
				await cura(p, 1)
			else:
				segna("doc")
				dico("Doc Holyday (%s) spara a %s." % [nome(p), nome(b)])
				await mostra("gioca", {"p": p, "a": b, "img": "p_doc", "t": "Doc Holyday spara a %s" % nome(b)})
				if tutte_quadri and immune(b, p, int(r[0].substr(1))):
					await mostra("testo", {"p": b, "t": "Le carte di Quadri non toccano %s" % nome(b)})
				else:
					await colpo(p, b, {"nome": "Doc Holyday", "ostile": 1.0, "arma": true})
		"chuck":
			await danno(p, 1, -1)
			if dentro(p):
				pesca(p, 2)
				dico("Chuck Wengam (%s) pesca 2 carte." % nome(p))
		"jose":
			segna("jose")
			var o := []
			for c in g["mano"]:
				if Dati.bordo(Dati.tipo(c)) == "b":
					o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "c": c})
			var r := await chiedi(p, "scarta", "José Delgado", "Quale carta blu scarti?", o, 1, 1, "p_jose")
			butta(p, int(r[0].substr(1)))
			pesca(p, 2)
			dico("José Delgado (%s) scarta una carta blu e ne pesca 2." % nome(p))
		"will":
			segna("will")
			var r := await chiedi(p, "scarta", "Uncle Will", "Quale carta usi come Emporio?", _opz_mano(p), 1, 1, "p_will")
			var c := int(r[0].substr(1))
			butta(p, c)
			S["t"]["giocate"] += 1
			await mostra("gioca", {"p": p, "c": c, "t": "Uncle Will apre l'Emporio"})
			await effetto(p, "emporio", -1, -1)
		"flint":
			segna("flint")
			var r := await chiedi(p, "dai", "Flint Westwood", "Quale carta dai a %s?" % nome(b), _opz_mano(p), 1, 1, "p_flint")
			if not await _henry(p, b):
				return
			var c := int(r[0].substr(1))
			togli(p, c)
			for i in 2:
				var m: Array = S["g"][b]["mano"]
				if not m.is_empty():
					var x: int = m[rng.randi_range(0, m.size() - 1)]
					togli(b, x)
					g["mano"].append(x)
					_rimborso(p, b, x)
			S["g"][b]["mano"].append(c)
			_ostile(p, b, .5)
			dico("Flint Westwood (%s) scambia carte con %s." % [nome(p), nome(b)])
			await mostra("ruba", {"p": p, "a": b, "t": "Flint Westwood scambia con %s" % nome(b)})
		"lee":
			var t: String = S["ultima"]
			S["ultima"] = ""
			var o := []
			for c in g["mano"]:
				if Dati.tipo(c) == "bang" or evento("resa"):
					o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "c": c})
			var c := int(o[0]["k"].substr(1))
			if o.size() > 1:
				var r := await chiedi(p, "scarta", "Lee Van Kliff", "Quale carta scarti per ripetere %s?" % Dati.nome(t), o, 1, 1, "p_lee")
				c = int(r[0].substr(1))
			butta(p, c)
			S["t"]["giocate"] += 1
			dico("Lee Van Kliff (%s) ripete %s." % [nome(p), Dati.nome(t)])
			await mostra("gioca", {"p": p, "a": b, "c": c, "t": "Lee Van Kliff ripete %s" % Dati.nome(t)})
			if t == "bang":
				await colpo(p, b, {"carta": c, "nome": "Lee Van Kliff", "ostile": 1.0, "arma": true})
			else:
				S["t"]["ripete"] = true
				await effetto(p, t, c, b)
				S["t"]["ripete"] = false
		"jacky":
			g["pep"] -= 2
			dico("Jacky Murieta (%s) paga 2 pepite e spara a %s." % [nome(p), nome(b)])
			await mostra("gioca", {"p": p, "a": b, "img": "p_jacky", "t": "Jacky Murieta spara a %s" % nome(b)})
			await colpo(p, b, {"nome": "Jacky Murieta", "ostile": 1.0, "arma": true})
		"raddie", "setaccio":
			g["pep"] -= 1
			segna(k)
			pesca(p, 1)
			dico("%s paga 1 pepita e pesca 1 carta." % nome(p))
		"zaino":
			g["pep"] -= 2
			await cura(p, 1)
		"josh":
			g["pep"] -= 2
			var e := _equip_cima()
			if e == "":
				return
			dico("Josh McCloud (%s) trova %s." % [nome(p), Dati.J["equip"][e]["n"]])
			await mostra("testo", {"p": p, "img": "g_" + e, "t": "Josh McCloud trova: %s" % Dati.J["equip"][e]["n"]}, 2.2)
			var u := _usi(p, e)
			if u.is_empty():
				S["eqs"].append(e)
				return
			var v = u[0]
			if u.size() > 1:
				var r := await chiedi(p, "josh", Dati.J["equip"][e]["n"], "Come lo usi?", u.map(func(x): return {"k": x[0], "t": x[1]}), 1, 1, "g_" + e)
				for x in u:
					if x[0] == r[0]:
						v = x
			var a := -1
			if not v[2].is_empty():
				var r := await chiedi(p, "bersaglio", Dati.J["equip"][e]["n"], "Su chi?", opz_g(v[2]), 1, 1, "g_" + e)
				a = int(r[0].substr(1))
			await _usa_equip(p, e, v[0].trim_prefix(":"), a)
		"dorothy":
			await _dorothy(p, b)
		"rosa":
			segna("rosa")
			var o: Array = S["ordine"]
			var i := o.find(p)
			var j := i
			for x in o.size():       # chi sta a destra: il giocatore precedente in senso orario
				j = (j - 1 + o.size()) % o.size()
				if dentro(o[j]):
					break
			var q: int = o[j]
			o[j] = p
			o[i] = q
			S["g"][q]["salta"] = true
			dico("%s scambia il posto con %s, che salterà il prossimo turno." % [nome(p), nome(q)])
			await mostra("testo", {"p": p, "a": q, "img": "e_rosa", "t": "%s e %s si scambiano il posto" % [nome(p), nome(q)]}, 2.2)
		"gag":
			dico("%s ha parlato!" % nome(b))
			await danno(b, 1, -1)

func _dorothy(p: int, b: int) -> void:
	segna("dorothy")
	var tipi := []
	for c in S["mazzo"] + S["scarti"] + S["g"][b]["mano"]:
		var t := Dati.tipo(c)
		if not (t in tipi) and not (t in ["mancato", "schivata", "ritorno", "salvo", "fuga", "mira", "giulatesta", "scansato", "cactus", "coltello", "rapinatreno", "saccosoldi", "serbatoio", "tuttovapore"]):
			tipi.append(t)
	tipi.sort()
	var o := []
	for t in tipi:
		o.append({"k": t, "t": Dati.nome(t)})
	var r := await chiedi(p, "dorothy", "Dorothy Rage", "Quale carta deve giocare %s?" % nome(b), o, 1, 1, "e_dorothy")
	var t: String = r[0]
	var c := -1
	for x in S["g"][b]["mano"]:
		if Dati.tipo(x) == t:
			c = x
			break
	if c < 0:
		dico("%s non ha %s e mostra la mano." % [nome(b), Dati.nome(t)])
		await mostra("carte", {"p": b, "l": S["g"][b]["mano"].duplicate(), "t": "%s non ha %s: ecco la sua mano" % [nome(b), Dati.nome(t)]}, 3.5)
		return
	var bb = da_mano(b, t)
	if bb == null or (t in CON_SCARTO and S["g"][b]["mano"].size() < 2):
		dico("%s non può giocare %s." % [nome(b), Dati.nome(t)])
		await mostra("testo", {"p": b, "c": c, "t": "%s non può giocarla" % nome(b)})
		return
	var a := -1
	if not bb.is_empty():
		var rr := await chiedi(p, "bersaglio", "Dorothy Rage", "%s gioca %s: contro chi?" % [nome(b), Dati.nome(t)], opz_g(bb), 1, 1, Dati.img(c))
		a = int(rr[0].substr(1))
	dico("Dorothy Rage: %s obbliga %s a giocare %s." % [nome(p), nome(b), Dati.nome(t)])
	if t == "bang":
		await _spara_bang(b, c, a, {})
	elif Dati.bordo(t) == "m":
		await _gioca_marrone(b, c, a)
	else:
		await _metti(b, c, a)

# ------------------------------------------------------------------ equipaggiamenti
func _equip_cima() -> String:
	if S["eqm"].is_empty():
		S["eqm"] = mescola(S["eqs"])
		S["eqs"] = []
	return S["eqm"].pop_back() if not S["eqm"].is_empty() else ""

func _compra(p: int, i: int, uso: String, b: int) -> void:
	var g: Dictionary = S["g"][p]
	var e: String = S["eqf"][i]
	g["pep"] -= costo(p, e)
	if ab(p, "luzena"):
		segna("luzena")
	var nuovo := _equip_cima()
	if nuovo != "":
		S["eqf"][i] = nuovo
	else:
		S["eqf"].remove_at(i)
	dico("%s compra %s." % [nome(p), Dati.J["equip"][e]["n"]])
	await mostra("gioca", {"p": p, "a": b, "img": "g_" + e, "t": "%s compra %s" % [nome(p), Dati.J["equip"][e]["n"]]})
	await _usa_equip(p, e, uso, b)

func _usa_equip(p: int, e: String, uso: String, b: int) -> void:
	var g: Dictionary = S["g"][p]
	if Dati.J["equip"][e]["b"] == "n":
		var a := b if e == "ricercato" else p
		S["g"][a]["equip"].append(e)
		if a != p:
			_ostile(p, a, .5)
		return
	S["eqs"].append(e)
	match e:
		"union":
			pesca(p, 4)
		"bicchierino":
			await cura(b, 1)
		"corsaoro":
			g["vita"] = g["max"] if carne(p) else 0
			S["t"]["corsaoro"] = true
		"rhum":
			var s := {}
			var l := []
			for i in 4:
				var c := cima()
				if c >= 0:
					l.append(c)
					s[seme(c)] = true
			for c in l:
				scarta(c)
			await mostra("carte", {"p": p, "l": l, "t": "Rhum: %d semi diversi" % s.size()}, 2.6)
			await cura(p, s.size())
		_:
			if uso == "birra":
				await cura(p, 1)
			elif uso == "bang":
				await colpo(p, b, {"nome": "Bottiglia", "ostile": 1.0})
			else:
				await effetto(p, uso, -1, b)

# ------------------------------------------------------------------ carte
func _frase(p: int, t: String, b: int) -> String:
	if b >= 0:
		return "%s gioca %s su %s" % [nome(p), Dati.nome(t), nome(b)] if b != p else "%s gioca %s" % [nome(p), Dati.nome(t)]
	return "%s gioca %s" % [nome(p), Dati.nome(t)]

func _spara_bang(p: int, c: int, b: int, extra: Dictionary) -> void:
	var o := {"carta": c, "bang": true, "serve": 2 if ab(p, "slab") else 1, "ostile": 1.0, "arma": true}
	o.merge(extra, true)
	butta(p, c)
	S["ultima"] = "bang"
	if le(b, "paul") and not S["g"][p]["mano"].is_empty():
		var r := await chiedi(p, "scarta", "Paul Regret", "Per sparare a Paul Regret devi scartare un'altra carta.", _opz_mano(p), 1, 1, "l_paul")
		butta(p, int(r[0].substr(1)))
	if le(p, "slab"):
		o["inevitabile"] = true
	if dist(p, b) >= 2 and S["turno"] == p:
		S["t"]["fatti"]["wilhelm"] = true
	# armi arancioni: una carica per l'effetto speciale
	var w := arma(p)
	var wc := in_campo(p, w) if w != "" else -1
	if w in ["doppietta", "bigfifty", "buntline", "thunderer"] and eff(p) and int(S["car"].get(wc, 0)) >= 1 and (w != "doppietta" or seme(c) == "Q"):
		var r := await chiedi(p, "arma", Dati.nome(w), Dati.J["tipi"][w]["d"], [{"k": "si", "t": "Paga 1 carica"}, {"k": "no", "t": "BANG! normale"}], 1, 1, Dati.img(wc))
		if r[0] == "si":
			usa_carica(p, wc, 1)
			dico("%s usa l'effetto di %s." % [nome(p), Dati.nome(w)])
			o[{"doppietta": "inevitabile", "bigfifty": "big", "buntline": "buntline", "thunderer": "riprendi"}[w]] = true
	dico("%s spara a %s." % [nome(p), nome(b)])
	await mostra("bang", {"p": p, "a": b, "c": c, "t": "%s spara a %s" % [nome(p), nome(b)]}, 1.5)
	if ab(p, "colorado"):
		var x := await estrai(p, "Colorado Bill", func(x): return seme(x) == "P")
		if x >= 0 and seme(x) == "P":
			o["inevitabile"] = true
	await colpo(p, b, o)
	if o.get("riprendi", false) and dentro(p):
		riprendi_carta(p, c)

func _gioca_marrone(p: int, c: int, b: int) -> void:
	var t := Dati.tipo(c)
	S["t"]["giocate"] += 1
	if t in CON_SCARTO:
		var r := await chiedi(p, "scarta", Dati.nome(t), "Scegli l'altra carta da scartare.", _opz_mano(p, [c]), 1, 1, Dati.img(c))
		butta(p, int(r[0].substr(1)))
	if t == "saccosoldi":
		S["t"]["copia"] = Dati.tipo(S["scarti"][-1]) if not S["scarti"].is_empty() else ""
	butta(p, c)
	S["ultima"] = t if not (t in ["saccosoldi", "coltello", "rapinatreno", "flintlock"]) else ""
	if t in ["sventagliata", "coltello", "rapinatreno"] or (t == "saccosoldi" and S["t"]["copia"] in ["bang", "sventagliata", "coltello", "rapinatreno"]):
		S["t"]["bang"] += 1
	dico(_frase(p, t, b) + ".")
	await mostra("gioca", {"p": p, "a": b, "c": c, "t": _frase(p, t, b)})
	await effetto(p, t, c, b)

## mette in gioco una carta blu o verde
func _metti(p: int, c: int, b: int) -> void:
	var t := Dati.tipo(c)
	S["t"]["giocate"] += 1
	S["ultima"] = ""
	var a := b if b >= 0 else p
	togli(p, c)
	var g: Dictionary = S["g"][a]
	if Dati.J["armi"].has(t):
		for x in g["gioco"].duplicate():
			if Dati.J["armi"].has(Dati.tipo(x)):
				butta(a, x)
	if t == "fantasma":
		g["fant"] = true
		g["vita"] = 0
	g["gioco"].append(c)
	if Dati.bordo(t) == "v":
		g["nuove"].append(c)
	if Dati.bordo(t) == "a":
		S["car"][c] = 3
	if a != p and t != "fantasma":
		_ostile(p, a, .8)
	if ab(p, "johnny"):
		for q in S["n"]:
			for x in S["g"][q]["gioco"].duplicate():
				if x != c and Dati.tipo(x) == t:
					butta(q, x)
					dico("Johnny Kisch: %s perde %s." % [nome(q), Dati.nome(t)])
	dico("%s mette in gioco %s%s." % [nome(p), Dati.nome(t), " davanti a " + nome(a) if a != p else ""])
	await mostra("gioca", {"p": p, "a": a if a != p else -1, "c": c, "t": _frase(p, t, b)}, 1.4)
	if armed() and Dati.bordo(t) == "b":
		await carica(p, 1, "Hai giocato una carta blu")
	if Dati.bordo(t) in ["a", "b"]:
		for q in da_qui(p, false):
			if ab(q, "preacher") and cariche(q) >= 2:
				var r := await chiedi(q, "preacher", "Al Preacher", "Paghi 2 cariche per pescare 1 carta?", [{"k": "si", "t": "Pago e pesco"}, {"k": "no", "t": "No"}], 1, 1, "p_preacher")
				if r[0] == "si":
					await paga(q, 2)
					pesca(q, 1)
					dico("Al Preacher (%s) paga 2 cariche e pesca 1 carta." % nome(q))

## sceglie una carta di b: dalla mano a caso o una precisa in gioco
func _quale(p: int, b: int, titolo: String, testo: String, solo_gioco := false) -> int:
	var g: Dictionary = S["g"][b]
	var o := []
	if not solo_gioco and not g["mano"].is_empty():
		o.append({"k": "mano", "t": "A caso dalla mano (%d)" % g["mano"].size(), "img": "d_gioco"})
	for c in g["gioco"]:
		o.append({"k": "c%d" % c, "t": Dati.nome(Dati.tipo(c)), "img": Dati.img(c)})
	if o.is_empty():
		return -1
	var k: String = o[0]["k"]
	if o.size() > 1:
		var r := await chiedi(p, "quale", titolo, testo, o)
		k = r[0]
	if k == "mano":
		return g["mano"][rng.randi_range(0, g["mano"].size() - 1)]
	return int(k.substr(1))

func _ruba(p: int, b: int, t: String) -> void:
	await tocca(p, b, Dati.nome(t), true)

func _fai_scartare(p: int, b: int, t: String) -> void:
	await tocca(p, b, Dati.nome(t), false)

## p prende o fa scartare una carta di b. dove: "" dappertutto, "gioco" o "mano"
func tocca(p: int, b: int, titolo: String, prende: bool, dove := "") -> void:
	if not await _henry(p, b):
		return
	var c := -1
	if dove == "mano":
		var m: Array = S["g"][b]["mano"]
		c = m[rng.randi_range(0, m.size() - 1)] if not m.is_empty() else -1
	else:
		c = await _quale(p, b, titolo, ("Quale carta prendi a %s?" if prende else "Quale carta fai scartare a %s?") % nome(b), dove == "gioco")
	if c < 0:
		return
	var vista: bool = c in S["g"][b]["gioco"]
	if Dati.J["armi"].has(Dati.tipo(c)) and p == S["turno"]:
		S["t"]["fatti"]["cinquanta"] = true
	if prende:
		togli(b, c)
		S["g"][p]["mano"].append(c)
		var che: String = Dati.nome(Dati.tipo(c)) if vista else "una carta"
		dico("%s prende %s a %s." % [nome(p), che, nome(b)])
		_rimborso(p, b, c)
		await mostra("ruba", {"p": p, "a": b, "c": c if vista else -1, "t": "%s prende %s a %s" % [nome(p), che, nome(b)]})
	else:
		butta(b, c)
		dico("%s scarta %s." % [nome(b), Dati.nome(Dati.tipo(c))])
		_rimborso(p, b, c)
		await mostra("scarta", {"p": b, "c": c, "t": "%s scarta %s" % [nome(b), Dati.nome(Dati.tipo(c))]})
	await fantasmi()
	suzy()

func _rimborso(da: int, a: int, c: int) -> void:
	if da != a and ha(a, "rimborso") and Dati.tipo(c) != "rimborso":
		pesca(a, 1)
		dico("%s pesca 1 carta di Rimborso." % nome(a))

## l'effetto di una carta marrone o verde (gia' scartata). c = -1 se non c'e' una carta (Complice, Uncle Will...)
func effetto(p: int, t: String, c: int, b: int) -> void:
	var g: Dictionary = S["g"][p]
	var altri := da_qui(p, false)
	var tutti := da_qui(p)
	if ab(p, "blaze") and t in ["gatling", "howitzer", "indiani", "banditi", "rissa", "poker", "tornado", "emporio", "saloon", "ruggine", "ricercatissimi", "vcirco"] and not altri.is_empty():
		var x := await _risparmia(p, altri, Dati.nome(t))
		altri.erase(x)
		tutti.erase(x)
	if await _effetto_nuove(p, t, c, b, altri, tutti):
		return
	match t:
		"birra":
			S["stat"][p]["birre"] += 1
			await cura(p, 2 if ab(p, "joe") else 1)
			await _birra_bevuta(p)
		"ultimogiro", "borraccia":
			await cura(p, 1)
		"whisky":
			await cura(p, 2)
		"tequila":
			if b != p:
				S["sosp"][p] += clamp(S["sosp"][b], -1.0, 1.0) * .4 if S["g"][b]["ruolo"] != "sceriffo" else -.8
			await cura(b, 1)
		"saloon":
			for q in tutti:
				await cura(q, 1)
		"diligenza", "wellsfargo", "ponyexpress":
			var n := 2 if t == "diligenza" else 3
			pesca(p, n)
			dico("%s pesca %d carte." % [nome(p), n])
			if t != "ponyexpress" and "wws" in S["esp"] and not S["t"].get("ripete", false):
				await _nuovo_wws(p)
		"panico", "ragtime", "conestoga":
			_ostile(p, b, .6)
			if t != "conestoga" and await evita(b, p, c, t, true):
				return
			await _ruba(p, b, t)
		"catbalou", "cancan":
			_ostile(p, b, .6)
			if t != "cancan" and await evita(b, p, c, t, true):
				return
			await _fai_scartare(p, b, t)
		"rissa":
			for q in altri:
				if dentro(p) and dentro(q) and ncarte(q) > 0:
					if not await evita(q, p, c, t):
						await _fai_scartare(p, q, t)
		"pugno", "springfield", "tomahawk", "derringer", "pugnale", "fucile", "pepperbox":
			await colpo(p, b, {"carta": c, "nome": Dati.nome(t), "ostile": 1.0, "solo": true, "fuga": Dati.bordo(t) == "m", "marrone": Dati.bordo(t) == "m"})
			if t == "derringer" and dentro(p):
				pesca(p, 1)
		"gatling", "howitzer":
			for q in altri:
				if dentro(q) and dentro(p):
					await colpo(p, q, {"carta": c, "nome": Dati.nome(t), "ostile": .25, "fuga": t == "gatling", "marrone": t == "gatling"})
		"sventagliata":
			var secondi := []
			for q in altri:
				if q != b and dist(b, q) <= 1:
					secondi.append(q)
			var s := -1
			if not secondi.is_empty():
				s = secondi[0]
				if secondi.size() > 1:
					var r := await chiedi(p, "bersaglio", "Sventagliata", "Chi altro colpisci?", opz_g(secondi), 1, 1, Dati.img(c) if c >= 0 else "")
					s = int(r[0].substr(1))
			await colpo(p, b, {"carta": c, "nome": "Sventagliata", "ostile": 1.0, "fuga": true})
			if s >= 0 and dentro(s) and dentro(p):
				await colpo(p, s, {"carta": c, "nome": "Sventagliata", "ostile": .8, "fuga": true})
		"indiani":
			for q in altri:
				if not dentro(q) or not dentro(p):
					continue
				if await evita(q, p, c, t):
					continue
				if not await _rispondi_bang(q, p, "Indiani!", "Scarta un BANG! o perdi 1 punto vita.", c):
					_ostile(p, q, .25)
					await danno(q, 1, p)
		"duello":
			_ostile(p, b, 1.0)
			if await evita(b, p, c if not (c >= 0 and immune(b, p, c)) else -1, t, true):
				return
			var usati := {}
			var tocca := b
			var altro := p
			while dentro(tocca) and dentro(altro):
				if await _rispondi_bang(tocca, altro, "Duello", "Scarta un BANG! o perdi 1 punto vita.", c, false):
					usati[tocca] = usati.get(tocca, 0) + 1
					var x := tocca
					tocca = altro
					altro = x
				else:
					if tocca == S["turno"]:
						S["t"]["fatti"]["scrugs"] = true
					await danno(tocca, 1, altro)
					break
			for q in usati:
				if dentro(q):
					_molly(q, usati[q])
		"emporio":
			var chi := tutti
			S["banco"] = []
			for i in chi.size():
				var x := cima()
				if x >= 0:
					S["banco"].append(x)
			await mostra("banco", {"p": p, "t": "Emporio"}, 1.2)
			for q in chi:
				if S["banco"].is_empty():
					break
				var x: int = S["banco"][0]
				if S["banco"].size() > 1:
					var r := await chiedi(q, "emporio", "Emporio", "Scegli una carta.", _opz_img(S["banco"]))
					x = int(r[0].substr(1))
				S["banco"].erase(x)
				S["g"][q]["mano"].append(x)
				dico("%s prende %s dall'Emporio." % [nome(q), Dati.nome(Dati.tipo(x))])
			S["banco"] = []
		"banditi":
			for q in altri:
				if not dentro(q) or not dentro(p) or await evita(q, p, c, t):
					continue
				var m: Array = S["g"][q]["mano"]
				var n: int = min(2, m.size())
				if n > 0:
					var o := _opz_mano(q)
					o.append({"k": "no", "t": "Perdo 1 punto vita", "sola": true})
					var r := await chiedi(q, "banditi", "Banditi", "Scarta %d cart%s dalla mano o perdi 1 punto vita." % [n, "a" if n == 1 else "e"], o, n, n, Dati.img(c) if c >= 0 else "")
					if r[0] != "no":
						for x in r:
							butta(q, int(x.substr(1)))
						dico("%s dà %d cart%s ai Banditi." % [nome(q), n, "a" if n == 1 else "e"])
						suzy()
						continue
				await danno(q, 1, p)
		"poker":
			var d := {}
			for q in altri:
				if not S["g"][q]["mano"].is_empty() and not await evita(q, p, c, t):
					d[q] = {"tipo": "poker", "tit": "Poker", "t": "Scarta una carta. Se nessuno scarta un Asso, %s ne prende fino a 2." % nome(p), "opz": _opz_mano(q), "min": 1, "max": 1, "img": Dati.img(c) if c >= 0 else ""}
			if d.is_empty():
				return
			var r := await chiedi_molti(d)
			var l := []
			var asso := false
			for q in r:
				var x := int(r[q][0].substr(1))
				butta(q, x)
				l.append(x)
				if Dati.MAZZO[x][1] == "A":
					asso = true
			await mostra("carte", {"p": p, "l": l, "t": "Poker: c'è un Asso!" if asso else "Poker: nessun Asso"}, 2.8)
			if not asso:
				var rr := await chiedi(p, "poker2", "Poker", "Prendi fino a 2 carte.", _opz_img(l), 1, min(2, l.size()))
				for x in rr:
					riprendi_carta(p, int(x.substr(1)))
				dico("%s vince la mano di Poker." % nome(p))
			else:
				dico("Poker: con un Asso sul tavolo %s non prende nulla." % nome(p))
			suzy()
		"tornado":
			for q in tutti:
				if await evita(q, p, c, t):
					continue
				if not S["g"][q]["mano"].is_empty():
					var r := await chiedi(q, "scarta", "Tornado", "Scarta una carta, poi ne peschi 2.", _opz_mano(q), 1, 1, Dati.img(c) if c >= 0 else "")
					butta(q, int(r[0].substr(1)))
				pesca(q, 2)

## Indiani e Duello: scartare un BANG!
func _rispondi_bang(q: int, da: int, titolo: String, testo: String, c: int, molly := true) -> bool:
	var o := []
	for x in S["g"][q]["mano"]:
		var t := Dati.tipo(x)
		if t == "bang" or (t == "mancato" and ab(q, "janet")) or ab(q, "annie") or evento("resa") or (S["turno"] == q and ha(q, "lemat")) or le(q, "janet"):
			if t == "bang" and S["turno"] == q and evento("sermone"):
				continue
			o.append({"k": "c%d" % x, "t": Dati.nome(t), "c": x})
	var letto := false
	if ha(q, "vletto") and usato("letto%d" % q) == 0:
		for x in S["g"][q]["mano"] + S["g"][q]["gioco"]:
			if Dati.bordo(Dati.tipo(x)) == "b" and not (Dati.tipo(x) in ["vletto", "fantasma", "vfantasma"]) and not o.any(func(y): return y.get("c", -1) == x):
				o.append({"k": "c%d" % x, "t": Dati.nome(Dati.tipo(x)), "c": x})
				letto = true
	if o.is_empty():
		return false
	o.append({"k": "no", "t": "Perdo 1 punto vita", "sola": true})
	var r := await chiedi(q, "rispondi", titolo, testo + (" (contro %s)" % nome(da) if titolo == "Duello" else ""), o, 1, 1, Dati.img(c) if c >= 0 else "")
	if r[0] == "no":
		return false
	var x := int(r[0].substr(1))
	if letto and Dati.bordo(Dati.tipo(x)) == "b":
		segna("letto%d" % q)
	butta(q, x)
	dico("%s risponde con un BANG!." % nome(q))
	await mostra("risponde", {"p": q, "da": da, "c": x, "t": "%s risponde" % nome(q)}, 1.2)
	if molly:
		_molly(q, 1)
	suzy()
	return true

# ================================================================== seconda parte: cariche, treno, Leggende
func armed() -> bool:
	return "armed" in S["esp"]

func treno() -> bool:
	return "rapina" in S["esp"]

func leggende() -> bool:
	return "leggende" in S["esp"]

## variante dei pistoleri ombra (in 3 non si usa: i ruoli sono gia' scoperti)
func ombre() -> bool:
	return "ombre" in S["esp"] and not S["tre"]

func ruolo_visto(p: int) -> String:
	var g: Dictionary = S["g"][p]
	if g["lato"] != "" and not g["vivo"]:
		return "ombra_v" if g["lato"] == "vice" else "ombra_f"
	return g["ruolo"]

## sceglie un giocatore fra quelli di l
func _chi(p: int, l: Array, titolo: String, testo: String, img := "", amico := false) -> int:
	if l.size() == 1:
		return l[0]
	var r := await chiedi(p, "regala" if amico else "bersaglio", titolo, testo, opz_g(l), 1, 1, img)
	return int(r[0].substr(1))

## Sgt. Blaze: uno solo dei bersagli viene risparmiato (-1 = nessuno)
func _risparmia(p: int, l: Array, che: String) -> int:
	var o := opz_g(l)
	o.append({"k": "no", "t": "Nessuno"})
	var r := await chiedi(p, "risparmia", "Sgt. Blaze", "%s: vuoi risparmiare un giocatore?" % che, o, 1, 1, "p_blaze")
	return -1 if r[0] == "no" else int(r[0].substr(1))

# ------------------------------------------------------------------ cariche (Armed & Dangerous)
func riserva() -> int:
	var n := 32
	for p in S["n"]:
		n -= S["g"][p]["car"]
	for c in S["car"]:
		n -= S["car"][c]
	return n

## le mie carte da cui si possono togliere cariche (la Bomba no)
func _fonti(p: int) -> Array:
	return S["g"][p]["gioco"].filter(func(c): return int(S["car"].get(c, 0)) > 0 and Dati.tipo(c) != "bomba")

func cariche(p: int) -> int:
	var n: int = S["g"][p]["car"]
	for c in _fonti(p):
		n += S["car"][c]
	return n

func usa_carica(p: int, c: int, n: int) -> void:
	S["car"][c] = int(S["car"].get(c, 0)) - n
	if S["car"][c] <= 0:
		S["car"].erase(c)
		butta(p, c)
		dico("%s è scarica: si scarta." % Dati.nome(Dati.tipo(c)))

## paga n cariche: prima quelle sul personaggio, poi dalle carte
func paga(p: int, n: int) -> void:
	var g: Dictionary = S["g"][p]
	var x: int = min(n, g["car"])
	g["car"] -= x
	n -= x
	while n > 0:
		var l := _fonti(p)
		if l.is_empty():
			return
		var c: int = l[0]
		if l.size() > 1:
			var r := await chiedi(p, "paga", "Paga le cariche", "Da quale carta togli una carica? Ne %s ancora %d." % ["manca" if n == 1 else "mancano", n], l.map(func(q): return {"k": "c%d" % q, "t": "%s: %d" % [Dati.nome(Dati.tipo(q)), S["car"][q]], "img": Dati.img(q)}))
			c = int(r[0].substr(1))
		usa_carica(p, c, 1)
		n -= 1

## potenziare una carta: si o no, prima di vedere come va
func _potenzia(p: int, c: int, n: int, che: String) -> bool:
	if not armed() or cariche(p) < n:
		return false
	var r := await chiedi(p, "potenzia", Dati.nome(Dati.tipo(c)), "Vuoi pagare %d %s? %s." % [n, "carica" if n == 1 else "cariche", che.substr(0, 1).to_upper() + che.substr(1)], [{"k": "no", "t": "No, la gioco così"}, {"k": "si", "t": "Pago %d" % n}], 1, 1, Dati.img(c))
	if r[0] != "si":
		return false
	await paga(p, n)
	return true

## quante volte potenziare (Carovana, Un goccetto)
func _quante_volte(p: int, c: int, n: int, tetto: int, che: String) -> int:
	var mx: int = min(tetto, int(cariche(p) / float(n)))
	if mx <= 0 or c < 0:
		return 0
	var o := []
	for i in mx + 1:
		o.append({"k": str(i), "t": "Niente cariche" if i == 0 else "Pago %d: +%d %s" % [i * n, i, che]})
	var r := await chiedi(p, "potenzia_n", Dati.nome(Dati.tipo(c)), "Vuoi potenziarla con le cariche?", o, 1, 1, Dati.img(c))
	if int(r[0]) > 0:
		await paga(p, int(r[0]) * n)
	return int(r[0])

## aggiunge n cariche a scelta. solo_carte: non sul personaggio
func carica(p: int, n: int, perche: String, solo_carte := false) -> void:
	var g: Dictionary = S["g"][p]
	while n > 0 and riserva() > 0 and dentro(p):
		var o := []
		if not solo_carte and g["car"] < 4 and g["vivo"]:
			o.append({"k": "pg", "t": "Personaggio: %d" % g["car"], "img": "p_" + g["pers"]})
		for c in g["gioco"]:
			if Dati.bordo(Dati.tipo(c)) == "a" and int(S["car"].get(c, 0)) < 4:
				o.append({"k": "c%d" % c, "t": "%s: %d" % [Dati.nome(Dati.tipo(c)), int(S["car"].get(c, 0))], "img": Dati.img(c)})
		if o.is_empty():
			return
		var k := "pg"
		if o.size() == 1:
			k = o[0]["k"]
		else:
			var r := await chiedi(p, "carica", "Ricarica", "%s: dove metti la carica?%s" % [perche, " Ne hai %d." % n if n > 1 else ""], o)
			k = r[0]
		if k == "pg":
			g["car"] += 1
		else:
			S["car"][int(k.substr(1))] = int(S["car"].get(int(k.substr(1)), 0)) + 1
		n -= 1
	dico("%s ricarica." % nome(p))

## toglie n cariche alla Bomba davanti a p: se finiscono, esplode
func _bomba(p: int, c: int, n: int) -> void:
	S["car"][c] = int(S["car"].get(c, 0)) - n
	if S["car"][c] > 0:
		dico("Alla Bomba di %s %s %d." % [nome(p), "resta la carica numero" if S["car"][c] == 1 else "restano cariche:", S["car"][c]])
		return
	S["car"].erase(c)
	butta(p, c)
	dico("La Bomba esplode in faccia a %s!" % nome(p))
	await mostra("esplode", {"p": p, "c": c, "t": "BOOM! La Bomba esplode"}, 2.2)
	await danno(p, 2, -1)
	await fantasmi()

# ------------------------------------------------------------------ scambio di carte in gioco
const NON_SCAMBIO := ["fantasma", "vfantasma"]

func _puo_stare(p: int, c: int, al_posto: int) -> bool:
	var t := Dati.tipo(c)
	if t == "prigione" and S["g"][p]["ruolo"] == "sceriffo":
		return false
	for x in S["g"][p]["gioco"]:
		if x != al_posto and Dati.tipo(x) == t:
			return false
	return true

## coppie [mia, sua] che si possono scambiare
func _scambi(p: int, q: int) -> Array:
	var l := []
	for a in S["g"][p]["gioco"]:
		for b in S["g"][q]["gioco"]:
			if not (Dati.tipo(a) in NON_SCAMBIO or Dati.tipo(b) in NON_SCAMBIO) and _puo_stare(p, b, a) and _puo_stare(q, a, b):
				l.append([a, b])
	return l

func _scambia(p: int, q: int, a: int, b: int) -> void:
	for z in [[p, a, b], [q, b, a]]:
		var g: Dictionary = S["g"][z[0]]
		g["gioco"][g["gioco"].find(z[1])] = z[2]
		g["nuove"].erase(z[1])
		if Dati.J["armi"].has(Dati.tipo(z[2])):
			for x in g["gioco"].duplicate():
				if x != z[2] and Dati.J["armi"].has(Dati.tipo(x)):
					butta(z[0], x)
	if Dati.J["armi"].has(Dati.tipo(b)):
		S["t"]["fatti"]["cinquanta"] = true

# ------------------------------------------------------------------ il treno
func _nuovo_treno() -> void:
	var tr: Dictionary = S["tr"]
	tr["mz"].append_array(tr["vag"])
	mescola(tr["mz"])
	tr["vag"] = []
	var l: Array = mescola(Dati.J["staz"].keys())
	tr["st"] = l.slice(0, S["n"])
	tr["pos"] = 0
	tr["loco"] = "leland" if tr["loco"] == "ironhorse" else "ironhorse"
	for i in 3:
		_aggancia()

func _aggancia() -> void:
	if not S["tr"]["mz"].is_empty() and S["tr"]["vag"].size() < 3:
		S["tr"]["vag"].append(S["tr"]["mz"].pop_back())

## la stazione davanti a cui si trova il vagone i ("" se nessuna)
func stazione(i: int, avanti_di := 0) -> String:
	var j: int = S["tr"]["pos"] + avanti_di - 1 - i
	return S["tr"]["st"][j] if j >= 0 and j < S["tr"]["st"].size() else ""

## carte con cui p puo' pagare una stazione
func _pagabili(p: int, st: String) -> Array:
	var g: Dictionary = S["g"][p]
	return (g["mano"] + g["gioco"]).filter(func(c):
		var t := Dati.tipo(c)
		if t in NON_SCAMBIO:
			return false
		var v := Dati.valore(c)
		match st:
			"boomtown": return t == "bang"
			"catico": return t in ["catbalou", "panico"]
			"dodgeville": return t == "mancato"
			"crowns": return t == "birra"
			"deathwood": return Dati.bordo(t) == "b"
			"creepy": return not vagone(c) and seme(c) == "P"
			"miners": return not vagone(c) and seme(c) == "Q"
			"santafe": return not vagone(c) and seme(c) == "C"
			"frisco": return not vagone(c) and seme(c) == "F"
			"wroth": return v >= 10
			"yooma": return v >= 2 and v <= 9
			"virginia": return true
		return false)

func _puo_vagone(p: int, i: int, avanti_di := 0) -> bool:
	if not treno() or i >= S["tr"]["vag"].size() or (usato("vagone") > 0 and not ab(p, "benny")):
		return false
	var st := stazione(i, avanti_di)
	if st == "":
		return false
	if st == "tombrock":
		return carne(p) and S["g"][p]["vita"] > 1
	return _pagabili(p, st).size() >= (2 if st == "virginia" else 1)

## fa avanzare il treno di una stazione. Vero se e' arrivato al capolinea
func _muovi_treno() -> bool:
	var tr: Dictionary = S["tr"]
	tr["pos"] += 1
	var fine: bool = tr["pos"] >= tr["st"].size()
	dico("Il treno arriva al capolinea!" if fine else "Il treno avanza: la Locomotiva è a %s." % Dati.J["staz"][tr["st"][tr["pos"]]]["n"])
	await mostra("treno", {"t": "Il treno arriva al capolinea!" if fine else "Il treno avanza"}, 1.5)
	for q in da_qui(S["turno"], false):
		if ab(q, "shade") and not S["g"][q]["mano"].is_empty():
			var o := _opz_mano(q)
			o.append({"k": "no", "t": "Tengo la mia mano", "sola": true})
			var r := await chiedi(q, "cambia", "Shade O'Connor", "Il treno avanza: vuoi scartare una carta per pescarne un'altra?", o, 1, 1, "p_shade")
			if r[0] != "no":
				butta(q, int(r[0].substr(1)))
				pesca(q, 1)
	return fine

func _treno_avanza(p: int) -> void:
	if await _muovi_treno():
		await _capolinea(p, 1, true)

## capolinea: prima chi e' di turno puo' prendere un vagone, poi la Locomotiva, poi un treno nuovo
func _capolinea(p: int, volte: int, prende: bool) -> void:
	var tr: Dictionary = S["tr"]
	for q in da_qui(p):
		if ab(q, "manuelita"):
			pesca(q, 2)
			dico("Manuelita (%s) pesca 2 carte." % nome(q))
	if prende and dentro(p):
		var o := []
		for i in tr["vag"].size():
			if _puo_vagone(p, i):
				o.append({"k": "t%d" % i, "t": "%s: %s" % [Dati.J["staz"][stazione(i)]["n"], Dati.J["staz"][stazione(i)]["d"]], "img": Dati.img(tr["vag"][i])})
		if not o.is_empty():
			o.append({"k": "no", "t": "Lascio stare"})
			var r := await chiedi(p, "vagone", "Capolinea", "Prima che il treno riparta puoi prendere un Vagone.", o)
			if r[0] != "no":
				await _compra_vagone(p, int(r[0].substr(1)))
	for v in volte:
		if not dentro(p) and S["vince"] != "":
			return
		var l: String = tr["loco"]
		await mostra("evento", {"img": "o_" + l, "t": "Capolinea: %s" % Dati.J["loco"][l]["n"]}, 2.8)
		if l == "leland":
			await effetto(p, "emporio", -1, -1)
		else:
			var chi := da_qui(p)
			if ab(p, "blaze"):
				chi.erase(await _risparmia(p, da_qui(p, false), "Ironhorse"))
			for q in chi:
				if dentro(q):
					await colpo(-1, q, {"nome": "Ironhorse", "img": "o_ironhorse"})
	_nuovo_treno()
	dico("Parte un treno nuovo, trainato da %s." % Dati.J["loco"][tr["loco"]]["n"])

func _compra_vagone(p: int, i: int) -> void:
	var st := stazione(i)
	segna("vagone")
	if st == "tombrock":
		await danno(p, 1, -1, true)
	elif st != "":
		var l := _pagabili(p, st)
		var n := 2 if st == "virginia" else 1
		var via := l
		if l.size() > n:
			var r := await chiedi(p, "scarta", Dati.J["staz"][st]["n"], Dati.J["staz"][st]["d"], _opz_carte(l), n, n, "s_" + st)
			via = r.map(func(x): return int(x.substr(1)))
		for c in via:
			butta(p, c)
	if dentro(p):
		await _prendi_vagone(p, i)
	suzy()

func _prendi_vagone(p: int, i: int) -> void:
	var v: int = S["tr"]["vag"][i]
	S["tr"]["vag"].remove_at(i)
	_aggancia()
	await _metti_vagone(p, v)

func _metti_vagone(p: int, v: int, solo_altri := false) -> void:
	var t := Dati.tipo(v)
	var a := p
	if t == "vfantasma":
		var l := []
		for q in S["ordine"]:
			if S["g"][q]["ruolo"] != "sceriffo" and not S["g"][q]["fant"] and not S["g"][q]["ombra"] and not (solo_altri and q == p):
				l.append(q)
		if l.is_empty():
			scarta(v)
			return
		a = await _chi(p, l, Dati.nome(t), "Davanti a chi lo metti? Chi è eliminato torna in gioco.", Dati.img(v), true)
	elif t == "vlegname" or solo_altri:
		a = await _chi(p, da_qui(p, not solo_altri), Dati.nome(t), "Davanti a chi lo metti?", Dati.img(v), solo_altri and t != "vlegname")
	var g: Dictionary = S["g"][a]
	if t == "vfantasma" and not g["vivo"]:
		g["fant"] = true
		g["vita"] = 0
	g["gioco"].append(v)
	if a != p and t == "vlegname":
		_ostile(p, a, .5)
	dico("%s prende %s%s." % [nome(p), Dati.nome(t), " e lo mette davanti a " + nome(a) if a != p else ""])
	await mostra("gioca", {"p": p, "a": a if a != p else -1, "c": v, "t": "%s: %s" % [nome(a), Dati.nome(t)]}, 1.6)

# ------------------------------------------------------------------ le mosse nuove nel proprio turno
func _blu(p: int, tranne := -1) -> Array:
	return (S["g"][p]["mano"] + S["g"][p]["gioco"]).filter(func(c): return c != tranne and Dati.bordo(Dati.tipo(c)) == "b" and not (Dati.tipo(c) in NON_SCAMBIO))

func _azioni_nuove(p: int, o: Array, tiro, ferito: bool) -> void:
	var g: Dictionary = S["g"][p]
	var puo: bool = not evento("sermone") and tiro != null
	if eff(p):
		for c in g["gioco"]:
			var t := Dati.tipo(c)
			var n := int(S["car"].get(c, 0))
			var d := {"c": c}
			match t:
				"frusta", "grimaldello":
					if n >= 3 and bersagli(p, t) != null:
						o.append(_voce("o%d" % c, "Paga 3 cariche", bersagli(p, t), d))
				"fusto":
					if n >= 3 and ferito:
						o.append(_voce("o%d" % c, "Paga 3 cariche: +1 punto vita", null, d))
				"asso":
					if n >= 2:
						o.append(_voce("o%d" % c, "Paga 2 cariche: pesca 1 carta", null, d))
				"bandoliera":
					if n >= 1 and usato("bandoliera") == 0:
						o.append(_voce("o%d" % c, "Paga 1 carica: un BANG! in più", null, d))
				"campanile":
					if n >= 1 and not S["t"]["camp"]:
						o.append(_voce("o%d" % c, "Paga 1 carica: tutti a distanza 1", null, d))
				"vpasseggeri":
					if bersagli(p, "catbalou") != null:
						o.append(_voce("w%d" % c, "Usa", bersagli(p, "catbalou"), d))
				"vletto":
					if puo and usato("letto%d" % p) == 0 and not _blu(p, c).is_empty():
						o.append(_voce("w%d" % c, "Scarta una carta blu: BANG!", tiro, d))
				"vcarbone", "vposta", "vespresso":
					o.append(_voce("w%d" % c, "Usa", null, d))
				"vcirco":
					if da_qui(p, false).any(func(q): return not S["g"][q]["gioco"].is_empty()):
						o.append(_voce("w%d" % c, "Usa", null, d))
				"vsalotto":
					if S["tr"]["mz"].size() >= 2:
						o.append(_voce("w%d" % c, "Usa", null, d))
				"vbestiame":
					if not S["scarti"].is_empty():
						o.append(_voce("w%d" % c, "Usa", null, d))
				"vbagagli":
					for x in ["panico", "catbalou"]:
						if bersagli(p, x) != null:
							o.append(_voce("w%d:%s" % [c, x], "Usalo come %s" % Dati.nome(x), bersagli(p, x), d))
					if puo:
						o.append(_voce("w%d:bang" % c, "Usalo come BANG!", tiro, d))
	if treno():
		for i in S["tr"]["vag"].size():
			var im := Dati.img(S["tr"]["vag"][i])
			for av in 2:
				if (av == 0 or usato("avanza") == 0) and _puo_vagone(p, i, av):
					var st: Dictionary = Dati.J["staz"][stazione(i, av)]
					o.append({"k": ("t%d" if av == 0 else "u%d") % i, "t": ("%s: %s" if av == 0 else "Fai avanzare il treno. %s: %s") % [st["n"], st["d"]], "img": im, "tr": i,
						"br": ("Paga a %s" if av == 0 else "Avanza: %s") % st["n"]})
			if ab(p, "sancho") and usato("sancho") == 0 and usato("vagone") == 0:
				o.append({"k": "z%d" % i, "t": "Sancho lo prende gratis", "img": im, "tr": i})
		if ab(p, "zippy") and usato("zippy") == 0:
			o.append(_voce("zippy", "Fai avanzare il treno", null, {"img": "p_zippy"}))
	if armed():
		if ab(p, "canton") and usato("canton") == 0 and g["car"] < 4 and in_gioco().any(func(q): return S["g"][q]["gioco"].any(func(c): return S["car"].has(c))):
			o.append(_voce("canton", "Prendi 1 carica da una carta", null, {"img": "p_canton"}))
		if ab(p, "mexicali") and usato("mexicali") == 0 and cariche(p) >= 2 and puo:
			o.append(_voce("mexicali", "Paga 2 cariche: spara un BANG!", tiro, {"img": "p_mexicali"}))
		var mie: Array = g["gioco"].filter(func(c): return Dati.bordo(Dati.tipo(c)) == "a" and int(S["car"].get(c, 0)) < 4)
		if ab(p, "bass") and usato("bass") == 0 and not g["mano"].is_empty() and not mie.is_empty():
			o.append(_voce("bass", "Scarta una carta: +2 cariche a una tua carta", null, {"img": "p_bass"}))
		if ab(p, "ringo") and usato("ringo") == 0 and g["car"] > 0 and not mie.is_empty():
			o.append(_voce("ringo", "Sposta cariche sulle tue carte", null, {"img": "p_ringo"}))
	if leggende():
		if le(p, "rose") and usato("rose") == 0 and not _blu(p).is_empty() and bersagli(p, "panico") != null:
			o.append(_voce("rosel", "Scarta una carta blu: Panico!", bersagli(p, "panico"), {"img": "l_rose"}))
		if le(p, "sid") and usato("curato") > 0 and usato("sidbang") == 0 and puo:
			o.append(_voce("sidbang", "BANG! gratis", tiro, {"img": "l_sid"}))
		for x in S["imp"]:
			if _impresa_utile(p, x["k"]) and _impresa_fatta(p, x["k"]):
				if not g["leg"]:
					o.append(_voce("i_" + x["k"], "Compi l'Impresa", null, {"img": "i_" + x["k"]}))
				else:
					var l := _rivali(p)
					if not l.is_empty():
						o.append(_voce("i_" + x["k"], "Rivendica l'Impresa", l, {"img": "i_" + x["k"]}))
					if le(p, "willy") and puo:
						o.append(_voce("j_" + x["k"], "Invece dell'Impresa: BANG! gratis", tiro, {"img": "i_" + x["k"]}))

func _esegui_nuove(p: int, k: String, ini: String, num: String, b: int) -> bool:
	var g: Dictionary = S["g"][p]
	if ini == "o" and num.is_valid_int():
		var c := int(num)
		var t := Dati.tipo(c)
		usa_carica(p, c, {"frusta": 3, "grimaldello": 3, "fusto": 3, "asso": 2}.get(t, 1))
		dico("%s usa %s%s." % [nome(p), Dati.nome(t), " su " + nome(b) if b >= 0 else ""])
		await mostra("gioca", {"p": p, "a": b, "c": c, "t": "%s usa %s" % [nome(p), Dati.nome(t)]}, 1.4)
		match t:
			"frusta":
				_ostile(p, b, .6)
				await tocca(p, b, "Frusta", false, "gioco")
			"grimaldello":
				_ostile(p, b, .6)
				await tocca(p, b, "Grimaldello", true, "mano")
			"fusto":
				await cura(p, 1)
			"asso":
				pesca(p, 1)
			"bandoliera":
				segna("bandoliera")
			"campanile":
				S["t"]["camp"] = true
		return true
	if ini == "w" and num.split(":")[0].is_valid_int():
		await _usa_vagone(p, int(num.split(":")[0]), num.split(":")[1] if ":" in num else "", b)
		return true
	if ini in ["t", "u", "z"] and num.is_valid_int():
		var i := int(num)
		if ini == "z":
			segna("sancho")
			segna("vagone")
			dico("Sancho (%s) sale sul treno senza biglietto." % nome(p))
			await _prendi_vagone(p, i)
			return true
		var fine := false
		if ini == "u":
			segna("avanza")
			fine = await _muovi_treno()
		if dentro(p):
			if _puo_vagone(p, i):
				await _compra_vagone(p, i)
		if fine:
			await _capolinea(p, 1, false)
		return true
	if ini in ["i", "j"] and num.begins_with("_"):
		await _compi(p, num.substr(1), b, ini == "j")
		return true
	match k:
		"zippy":
			segna("zippy")
			dico("Zippy Roy (%s) fa correre il treno." % nome(p))
			await _treno_avanza(p)
		"canton":
			segna("canton")
			var o := []
			for q in da_qui(p):
				for c in S["g"][q]["gioco"]:
					if S["car"].has(c):
						o.append({"k": "c%d" % c, "t": "%s: %s" % [nome(q), Dati.nome(Dati.tipo(c))], "img": Dati.img(c), "di": q})
			var r := await chiedi(p, "canton", "Frankie Canton", "Da quale carta prendi 1 carica?", o, 1, 1, "p_canton")
			var c := int(r[0].substr(1))
			for q in da_qui(p):
				if c in S["g"][q]["gioco"]:
					_ostile(p, q, .3)
					g["car"] = min(4, g["car"] + 1)
					dico("Frankie Canton (%s) toglie 1 carica a %s." % [nome(p), Dati.nome(Dati.tipo(c))])
					if Dati.tipo(c) == "bomba":
						await _bomba(q, c, 1)
					else:
						usa_carica(q, c, 1)
					break
		"mexicali":
			segna("mexicali")
			await paga(p, 2)
			dico("Mexicali Kid (%s) spara a %s." % [nome(p), nome(b)])
			await mostra("gioca", {"p": p, "a": b, "img": "p_mexicali", "t": "Mexicali Kid spara a %s" % nome(b)})
			await colpo(p, b, {"nome": "Mexicali Kid", "ostile": 1.0, "arma": true, "img": "p_mexicali"})
		"bass":
			segna("bass")
			var r := await chiedi(p, "scarta", "Bass Greeves", "Quale carta scarti per 2 cariche?", _opz_mano(p), 1, 1, "p_bass")
			butta(p, int(r[0].substr(1)))
			var l: Array = g["gioco"].filter(func(c): return Dati.bordo(Dati.tipo(c)) == "a" and int(S["car"].get(c, 0)) < 4)
			var c: int = l[0]
			if l.size() > 1:
				var rr := await chiedi(p, "carica", "Bass Greeves", "A quale carta aggiungi 2 cariche?", l.map(func(x): return {"k": "c%d" % x, "t": "%s: %d" % [Dati.nome(Dati.tipo(x)), int(S["car"].get(x, 0))], "img": Dati.img(x)}))
				c = int(rr[0].substr(1))
			S["car"][c] = min(4, int(S["car"].get(c, 0)) + min(2, riserva()))
			dico("Bass Greeves (%s) ricarica %s." % [nome(p), Dati.nome(Dati.tipo(c))])
		"ringo":
			segna("ringo")
			var n: int = min(2, g["car"])
			for i in n:
				var l: Array = g["gioco"].filter(func(c): return Dati.bordo(Dati.tipo(c)) == "a" and int(S["car"].get(c, 0)) < 4)
				if l.is_empty():
					break
				var o := l.map(func(x): return {"k": "c%d" % x, "t": "%s: %d" % [Dati.nome(Dati.tipo(x)), int(S["car"].get(x, 0))], "img": Dati.img(x)})
				if i > 0:
					o.append({"k": "no", "t": "Basta così"})
				var r := await chiedi(p, "carica", "Red Ringo", "Su quale carta sposti la carica?", o)
				if r[0] == "no":
					break
				g["car"] -= 1
				S["car"][int(r[0].substr(1))] = int(S["car"].get(int(r[0].substr(1)), 0)) + 1
			dico("Red Ringo (%s) sposta le sue cariche." % nome(p))
		"rosel":
			segna("rose")
			var c := await _scegli_blu(p, _blu(p), "Rose Doolan", "Quale carta blu scarti?")
			_ostile(p, b, .6)
			dico("Rose Doolan (%s) usa una carta blu come Panico!." % nome(p))
			await mostra("gioca", {"p": p, "a": b, "c": c, "t": "Rose Doolan: Panico!"})
			await tocca(p, b, "Panico!", true)
		"sidbang":
			segna("sidbang")
			dico("Sid Ketchum (%s) spara a %s." % [nome(p), nome(b)])
			await mostra("gioca", {"p": p, "a": b, "img": "l_sid", "t": "Sid Ketchum spara a %s" % nome(b)})
			await colpo(p, b, {"nome": "Sid Ketchum", "ostile": 1.0, "arma": true, "img": "l_sid"})
		_:
			return false
	return true

func _scegli_blu(p: int, l: Array, titolo: String, testo: String) -> int:
	var c: int = l[0]
	if l.size() > 1:
		var r := await chiedi(p, "scarta", titolo, testo, _opz_carte(l))
		c = int(r[0].substr(1))
	butta(p, c)
	return c

func _usa_vagone(p: int, c: int, uso: String, b: int) -> void:
	var g: Dictionary = S["g"][p]
	var t := Dati.tipo(c)
	if t != "vletto":
		butta(p, c)
		dico("%s scarta %s%s." % [nome(p), Dati.nome(t), " contro " + nome(b) if b >= 0 else ""])
		await mostra("gioca", {"p": p, "a": b, "c": c, "t": "%s usa %s" % [nome(p), Dati.nome(t)]})
	match t:
		"vpasseggeri":
			_ostile(p, b, .6)
			await tocca(p, b, Dati.nome(t), true)
		"vletto":
			segna("letto%d" % p)
			var x := await _scegli_blu(p, _blu(p, c), "Vagone letto", "Quale carta blu usi come BANG!?")
			dico("%s usa %s come BANG! contro %s." % [nome(p), Dati.nome(Dati.tipo(x)), nome(b)])
			await mostra("bang", {"p": p, "a": b, "c": x, "t": "%s spara a %s" % [nome(p), nome(b)]}, 1.5)
			await colpo(p, b, {"nome": "Vagone letto", "ostile": 1.0, "arma": true})
		"vcarbone":
			pesca(p, 1)
			var l := []
			for q in da_qui(p):
				for x in S["g"][q]["gioco"]:
					if vagone(x):
						l.append({"k": "c%d" % x, "t": "%s: %s" % [nome(q), Dati.nome(Dati.tipo(x))], "img": Dati.img(x), "di": q})
			if not l.is_empty():
				l.append({"k": "no", "t": "Nessuno"})
				var r := await chiedi(p, "canton", Dati.nome(t), "Quale Vagone fai scartare?", l, 1, 1, Dati.img(c))
				if r[0] != "no":
					var x := int(r[0].substr(1))
					for q in da_qui(p):
						if x in S["g"][q]["gioco"]:
							_ostile(p, q, .5)
							butta(q, x)
							_rimborso(p, q, x)
							dico("%s perde %s." % [nome(q), Dati.nome(Dati.tipo(x))])
							break
					await fantasmi()
		"vposta":
			var l := pesca(p, 3)
			var tt := da_qui(p, false)
			if not l.is_empty() and not tt.is_empty():
				var r := await chiedi(p, "dai", Dati.nome(t), "Quale carta dai a un altro giocatore?", _opz_carte(l), 1, 1, Dati.img(c))
				var q := await _chi(p, tt, Dati.nome(t), "A chi la dai?", Dati.img(c), true)
				togli(p, int(r[0].substr(1)))
				S["g"][q]["mano"].append(int(r[0].substr(1)))
				dico("%s dà una carta a %s." % [nome(p), nome(q)])
		"vcirco":
			await effetto(p, "vcirco", c, -1)
		"vsalotto":
			var l := []
			for i in 2:
				if not S["tr"]["mz"].is_empty():
					l.append(S["tr"]["mz"].pop_back())
			var o := l.filter(func(x): return not (Dati.tipo(x) == "vfantasma" and g["ruolo"] == "sceriffo"))
			var mia: int = o[0]
			if o.size() > 1:
				var r := await chiedi(p, "emporio", Dati.nome(t), "Quale Vagone tieni? L'altro lo metti davanti a un altro giocatore.", _opz_img(o), 1, 1, Dati.img(c))
				mia = int(r[0].substr(1))
			l.erase(mia)
			g["gioco"].append(mia)
			dico("%s mette in gioco %s." % [nome(p), Dati.nome(Dati.tipo(mia))])
			await mostra("gioca", {"p": p, "c": mia, "t": "%s: %s" % [nome(p), Dati.nome(Dati.tipo(mia))]}, 1.4)
			for x in l:
				if da_qui(p, false).is_empty():
					scarta(x)
				else:
					await _metti_vagone(p, x, true)
		"vespresso":
			for x in g["mano"].duplicate():
				butta(p, x)
			S["t"]["espresso"] = true
			dico("%s chiude il turno e ne comincia subito un altro." % nome(p))
		"vbestiame":
			var r := await chiedi(p, "emporio", Dati.nome(t), "Le ultime carte scartate: prendine una.", _opz_img(S["scarti"].slice(-3)), 1, 1, Dati.img(c))
			riprendi_carta(p, int(r[0].substr(1)))
		"vbagagli":
			if uso == "bang":
				await colpo(p, b, {"nome": "Bagagliaio", "ostile": 1.0, "arma": true})
			else:
				_ostile(p, b, .6)
				await tocca(p, b, Dati.nome(uso), uso == "panico")

# ------------------------------------------------------------------ effetti delle carte nuove
func _effetto_nuove(p: int, t: String, c: int, b: int, altri: Array, tutti: Array) -> bool:
	var img := Dati.img(c) if c >= 0 else ""
	match t:
		"squaw":
			_ostile(p, b, .6)
			var pot := c >= 0 and await _potenzia(p, c, 2, "prendi in mano la carta scartata")
			if not await evita(b, p, c, t, true):
				await tocca(p, b, "Squaw", pot, "gioco")
		"freccia", "colporapido":
			var l := [b]
			while c >= 0 and armed() and cariche(p) >= 1:
				var altro := (da_qui(p, false) if t == "freccia" else a_tiro(p)).filter(func(q): return not (q in l))
				if altro.is_empty():
					break
				var o := opz_g(altro)
				o.append({"k": "no", "t": "Basta così", "sola": true})
				var r := await chiedi(p, "potenzia_g", Dati.nome(t), "Paghi 1 carica per un altro bersaglio?", o, 1, 1, img)
				if r[0] == "no":
					break
				await paga(p, 1)
				l.append(int(r[0].substr(1)))
			for q in l:
				if not dentro(q) or not dentro(p):
					continue
				if t == "colporapido":
					await colpo(p, q, {"carta": c, "nome": Dati.nome(t), "ostile": 1.0, "fuga": true, "solo": l.size() == 1})
				else:
					_ostile(p, q, .9)
					if not await evita(q, p, c, t, l.size() == 1) and not await _rispondi_bang(q, p, "Freccia", "Scarta un BANG! o perdi 1 punto vita.", c):
						S["carta_colpo"] = c
						await danno(q, 1, p)
						S["carta_colpo"] = -1
						S["t"]["colpiti"][q] = true
						if S["t"]["colpiti"].size() >= 2:
							S["t"]["fatti"]["banda"] = true
		"flintlock":
			var pot := c >= 0 and await _potenzia(p, c, 2, "se il colpo è annullato la riprendi in mano")
			var o := {"carta": c, "nome": Dati.nome(t), "ostile": 1.0, "fuga": true, "solo": true}
			await colpo(p, b, o)
			if pot and o.get("salvo", false) and dentro(p):
				riprendi_carta(p, c)
		"carovana":
			pesca(p, 2 + await _quante_volte(p, c, 2, 9, "carta"))
			dico("%s pesca con la Carovana." % nome(p))
		"goccetto":
			await cura(p, 1 + await _quante_volte(p, c, 3, S["g"][p]["max"] - S["g"][p]["vita"] - 1, "punto vita"))
		"ricarica":
			await carica(p, 3, "Ricarica")
		"ruggine":
			for q in altri:
				if not dentro(q) or await evita(q, p, c, t):
					continue
				var n := 0
				_ostile(p, q, .3)
				if S["g"][q]["car"] > 0:
					S["g"][q]["car"] -= 1
					n += 1
				for x in S["g"][q]["gioco"].duplicate():
					if S["car"].has(x):
						n += 1
						if Dati.tipo(x) == "bomba":
							await _bomba(q, x, 1)
						else:
							usa_carica(q, x, 1)
				S["g"][p]["car"] = min(4, S["g"][p]["car"] + n)
			dico("%s raccoglie le cariche degli altri." % nome(p))
			await fantasmi()
		"prossima":
			pesca(p, 1)
			if treno():
				await _treno_avanza(p)
		"tuttovapore":
			if treno():
				S["tr"]["pos"] = S["tr"]["st"].size() - 1
				await _muovi_treno()
				var l: String = Dati.J["loco"][S["tr"]["loco"]]["n"]
				var r := await chiedi(p, "vapore", "A tutto vapore", "L'effetto della Locomotiva %s: lo annulli o lo raddoppi?" % l, [{"k": "0", "t": "Annullato"}, {"k": "2", "t": "Raddoppiato"}], 1, 1, "o_" + S["tr"]["loco"])
				await _capolinea(p, int(r[0]), true)
		"serbatoio":
			if treno() and not S["tr"]["vag"].is_empty():
				var l: Array = S["tr"]["vag"]
				var i := 0
				if l.size() > 1:
					var r := await chiedi(p, "emporio", "Serbatoio", "Quale Vagone prendi?", _opz_img(l), 1, 1, img)
					i = l.find(int(r[0].substr(1)))
				await _prendi_vagone(p, i)
		"ricercatissimi":
			pesca(p, 1)
			for q in tutti:
				if dentro(q) and not await evita(q, p, c, t):
					var x := await estrai(q, "Ricercatissimi", func(x): return seme(x) != "P", img)
					if x >= 0 and seme(x) == "P":
						await danno(q, 1, p if q != p else -1)
		"scambio":
			_ostile(p, b, .4)
			if await evita(b, p, c, t, true):
				return true
			var l := _scambi(p, b)
			if l.is_empty():
				return true
			var mie := []
			for x in l:
				if not (x[0] in mie):
					mie.append(x[0])
			var a: int = mie[0]
			if mie.size() > 1:
				var r := await chiedi(p, "cedi", "Scambio", "Quale tua carta dai a %s?" % nome(b), _opz_img(mie), 1, 1, img)
				a = int(r[0].substr(1))
			var sue := l.filter(func(x): return x[0] == a).map(func(x): return x[1])
			var s: int = sue[0]
			if sue.size() > 1:
				var r := await chiedi(p, "quale", "Scambio", "Quale carta prendi a %s?" % nome(b), _opz_img(sue), 1, 1, img)
				s = int(r[0].substr(1))
			_scambia(p, b, a, s)
			dico("%s scambia %s con %s di %s." % [nome(p), Dati.nome(Dati.tipo(a)), Dati.nome(Dati.tipo(s)), nome(b)])
			await mostra("ruba", {"p": p, "a": b, "c": s, "t": "%s scambia %s con %s" % [nome(p), Dati.nome(Dati.tipo(a)), Dati.nome(Dati.tipo(s))]}, 2.0)
		"saccosoldi":
			var x: String = S["t"].get("copia", "")
			dico("Il Sacco di soldi copia %s." % Dati.nome(x))
			if x == "bang":
				await colpo(p, b, {"carta": c, "nome": "Sacco di soldi", "ostile": 1.0, "fuga": true, "solo": true})
			elif x != "":
				await effetto(p, x, c, b)
		"rapinatreno":
			_ostile(p, b, 1.0)
			if await evita(b, p, c, t, true):
				return true
			for x in S["g"][b]["gioco"].duplicate():
				if not dentro(b) or not dentro(p):
					break
				if not (x in S["g"][b]["gioco"]):
					continue
				var r := await chiedi(b, "rapina", "Rapina al treno", "%s: la scarti o ti fai sparare un BANG!?" % Dati.nome(Dati.tipo(x)), [{"k": "scarto", "t": "La scarto", "x": x}, {"k": "bang", "t": "Mi faccio sparare"}], 1, 1, Dati.img(x))
				if r[0] == "scarto":
					butta(b, x)
					dico("%s lascia %s ai rapinatori." % [nome(b), Dati.nome(Dati.tipo(x))])
					await fantasmi()
				else:
					await colpo(p, b, {"nome": "Rapina al treno", "marrone": false})
		"coltello":
			await colpo(p, b, {"carta": c, "nome": Dati.nome(t), "ostile": 1.0, "fuga": true, "solo": true})
			if dentro(p):
				var x := await estrai(p, "Revolver a coltello", func(x): return Dati.valore(x) >= 11, img)
				if x >= 0 and Dati.valore(x) >= 11:
					riprendi_carta(p, c)
		"vcirco":
			for q in altri:
				var l: Array = S["g"][q]["gioco"].filter(func(x): return not (Dati.tipo(x) in NON_SCAMBIO) or S["g"][q]["gioco"].size() == 1)
				if l.is_empty() or not dentro(q):
					continue
				var x: int = l[0]
				if l.size() > 1:
					var r := await chiedi(q, "cedi", "Vagone del circo", "Scarta una tua carta in gioco.", _opz_img(l), 1, 1, img)
					x = int(r[0].substr(1))
				_ostile(p, q, .3)
				butta(q, x)
				_rimborso(p, q, x)
				dico("%s scarta %s." % [nome(q), Dati.nome(Dati.tipo(x))])
			await fantasmi()
		_:
			return false
	return true

# ------------------------------------------------------------------ Leggende e Imprese
## le altre Leggende a cui si puo' togliere un punto vita
func _rivali(p: int) -> Array:
	return da_qui(p, false).filter(func(q): return S["g"][q]["leg"] and carne(q) and S["g"][q]["vita"] > (0 if le(p, "slab") else 1))

## l'Impresa e' in tavola e p, in questo turno, puo' ancora farla (o rivendicarla)
func _impresa_utile(p: int, k: String) -> bool:
	var g: Dictionary = S["g"][p]
	if not leggende() or not g["vivo"] or S["t"].get("impresa", false):
		return false
	for x in S["imp"]:
		if x["k"] == k:
			return (not _rivali(p).is_empty() or le(p, "willy")) if g["leg"] else (g["fama"] > 0 and not x["s"].has(p))
	return false

func _impresa_fatta(p: int, k: String) -> bool:
	var g: Dictionary = S["g"][p]
	var m: Array = g["mano"]
	match k:
		"compagnia": return m.any(func(c): return Dati.tipo(c) in S["t"]["tipi"])
		"collo": return m.any(func(c): return Dati.tipo(c) == "birra")
		"azzardo": return m.any(func(c): return Dati.tipo(c) == "bang")
		"frontiera": return true
		"mille": return not _coppia_mille(p).is_empty()
		"senzanome": return carne(p) and g["vita"] > 1
		"eroe": return g["gioco"].any(func(c): return Dati.bordo(Dati.tipo(c)) == "b" and not (Dati.tipo(c) in NON_SCAMBIO))
	return S["t"]["fatti"].has(k)

func _coppia_mille(p: int) -> Array:
	var m: Array = S["g"][p]["mano"]
	for a in m:
		if Dati.tipo(a) == "mancato":
			for b in m:
				if b != a and seme(b) == seme(a):
					return [a, b]
	return []

func _compi(p: int, k: String, b: int, sparo := false) -> void:
	var g: Dictionary = S["g"][p]
	var n: String = Dati.J["imp"][k]["n"]
	S["t"]["impresa"] = true
	var via := []
	match k:
		"compagnia": via = g["mano"].filter(func(c): return Dati.tipo(c) in S["t"]["tipi"])
		"collo": via = g["mano"].filter(func(c): return Dati.tipo(c) == "birra")
		"azzardo": via = g["mano"].filter(func(c): return Dati.tipo(c) == "bang")
		"eroe": via = g["gioco"].filter(func(c): return Dati.bordo(Dati.tipo(c)) == "b" and not (Dati.tipo(c) in NON_SCAMBIO))
	if not via.is_empty():
		var c: int = via[0]
		if via.size() > 1:
			var r := await chiedi(p, "scarta", n, "Quale carta scarti?", _opz_carte(via), 1, 1, "i_" + k)
			c = int(r[0].substr(1))
		butta(p, c)
	elif k == "frontiera":
		for c in g["mano"].duplicate():
			butta(p, c)
	elif k == "mille":
		await mostra("carte", {"p": p, "l": _coppia_mille(p), "t": "%s mostra due carte dello stesso seme" % nome(p)}, 2.4)
	elif k == "senzanome":
		await danno(p, 1, -1, true)
	if not dentro(p):
		return
	if g["leg"]:
		dico("%s rivendica l'Impresa «%s»." % [nome(p), n])
		await mostra("evento", {"img": "i_" + k, "t": "%s rivendica un'Impresa" % nome(p)}, 2.2)
		if sparo:
			await colpo(p, b, {"nome": "Willy the Kid", "ostile": 1.0, "arma": true, "img": "l_willy"})
		elif b >= 0:
			_ostile(p, b, 1.0)
			await danno(b, 1, p, true)
	else:
		dico("%s compie l'Impresa «%s»!" % [nome(p), n])
		await mostra("evento", {"img": "i_" + k, "t": "%s compie un'Impresa!" % nome(p)}, 2.4)
		await _fama(p, k, 2)
	suzy()
	await fantasmi()

func _fama(p: int, k: String, n: int) -> void:
	var g: Dictionary = S["g"][p]
	n = min(n, g["fama"])
	g["fama"] -= n
	for x in S["imp"]:
		if x["k"] == k:
			x["s"][p] = n
	if g["fama"] == 0 and not g["leg"] and g["vivo"]:
		g["leg"] = true
		dico("%s diventa una Leggenda!" % nome(p))
		await mostra("evento", {"img": "l_" + g["pers"], "t": "%s diventa una Leggenda!" % nome(p)}, 4.0)

func _nuova_impresa() -> void:
	if S["impm"].is_empty():
		S["impm"] = mescola(S["imps"])
		S["imps"] = []
	if not S["impm"].is_empty():
		S["imp"].append({"k": S["impm"].pop_back(), "s": {}})

## a fine turno: Imprese appena compiute, oppure ci si vanta di una
func _fine_imprese(p: int) -> void:
	var g: Dictionary = S["g"][p]
	if not g["vivo"] or S["t"].get("impresa", false):
		return
	var o := []
	for x in S["imp"]:
		if S["t"]["fatti"].has(x["k"]) and _impresa_utile(p, x["k"]):
			if g["leg"] and _rivali(p).is_empty():
				continue
			o.append({"k": x["k"], "t": Dati.J["imp"][x["k"]]["n"], "img": "i_" + x["k"]})
	if not o.is_empty():
		o.append({"k": "no", "t": "No"})
		var r := await chiedi(p, "impresa", "Fine del turno", "Vuoi %s una di queste Imprese?" % ("rivendicare" if g["leg"] else "compiere"), o)
		if r[0] != "no":
			var b := -1
			if g["leg"]:
				b = await _chi(p, _rivali(p), Dati.J["imp"][r[0]]["n"], "Quale Leggenda perde 1 punto vita?", "i_" + r[0])
			await _compi(p, r[0], b)
			return
	if g["leg"] or g["fama"] <= 0:
		return
	# vantarsi: si scopre un'Impresa nuova e si mette 1 segnalino Fama
	_nuova_impresa()
	if S["imp"].size() > 4:
		var m := -1
		for x in S["imp"]:
			m = max(m, _somma(x["s"]))
		var l: Array = S["imp"].filter(func(x): return _somma(x["s"]) == m)
		var via: String = l[0]["k"]
		if l.size() > 1:
			var r := await chiedi(p, "togli", "Troppe Imprese", "Le più famose sono pari: quale togli?", l.map(func(x): return {"k": x["k"], "t": Dati.J["imp"][x["k"]]["n"], "img": "i_" + x["k"]}))
			via = r[0]
		S["imp"] = S["imp"].filter(func(x): return x["k"] != via)
		S["imps"].append(via)
	o = []
	for x in S["imp"]:
		if not x["s"].has(p):
			o.append({"k": x["k"], "t": Dati.J["imp"][x["k"]]["n"], "img": "i_" + x["k"]})
	if o.is_empty():
		return
	o.append({"k": "no", "t": "Resto modesto"})
	var r := await chiedi(p, "vanta", "Vàntati di un'Impresa", "Non ne hai compiute: scegline una e mettici 1 segnalino Fama.", o)
	if r[0] != "no":
		dico("%s si vanta di «%s»." % [nome(p), Dati.J["imp"][r[0]]["n"]])
		await _fama(p, r[0], 1)

func _somma(s: Dictionary) -> int:
	var n := 0
	for k in s:
		n += s[k]
	return n

# ================================================================== stato per i telefoni
func pubblico() -> Dictionary:
	var gg := []
	for p in S["n"]:
		var g: Dictionary = S["g"][p]
		var d := {"n": g["nome"], "s": g["slot"], "b": 1 if g["bot"] else 0, "p": g["pers"], "v": g["vita"], "m": g["max"], "h": g["mano"].size(), "j": g["gioco"], "e": g["equip"], "o": g["pep"],
			"r": ruolo_visto(p) if g["scoperto"] else "", "w": 1 if dentro(p) else 0, "f": 2 if g["ombra"] and ombre() else (1 if g["fant"] or g["ombra"] else 0)}
		if armed():
			d["k"] = g["car"]
			var cc := {}
			for c in g["gioco"]:
				if S["car"].has(c):
					cc[str(c)] = S["car"][c]
			if not cc.is_empty():
				d["cc"] = cc
		if leggende():
			d["fa"] = g["fama"]
			d["lg"] = 1 if g["leg"] else 0
		if g["pers"] == "vera" and g["copia"] != "":
			d["x"] = [g["copia"]]
		elif not g["extra"].is_empty():
			d["x"] = g["extra"]
		if evento("sacagawea"):
			d["hh"] = g["mano"]
		if g["vivo"] and S["fase"] != "ruoli":
			d["a"] = portata(p)
		gg.append(d)
	var altro := {}
	if treno():
		altro["tr"] = {"st": S["tr"]["st"], "pos": S["tr"]["pos"], "vag": S["tr"]["vag"], "loco": S["tr"]["loco"]}
	if leggende():
		altro["imp"] = S["imp"].map(func(x): return {"k": x["k"], "s": x["s"].keys().map(func(q): return [q, x["s"][q]])})
	var d := {"g": gg, "ord": S["ordine"], "turno": S["turno"], "fase": S["fase"], "ev": S["evento"], "wws": S["wws"], "sc": S["scarti"].slice(-1), "mz": S["mazzo"].size(), "eqf": S["eqf"],
		"scena": S["scena"], "log": S["log"].slice(-14), "att": in_attesa(), "vince": S["vince"], "vincono": S["vincono"], "motivo": S["motivo"], "tf": S.get("titolo_fine", ""), "banco": S["banco"], "esp": S["esp"], "giro": S["giro"], "seme": S["seme"]}
	d.merge(altro)
	return d

func segreto(p: int) -> Dictionary:
	var g: Dictionary = S["g"][p]
	var dd := []
	for q in S["n"]:
		dd.append(dist(p, q) if q != p and dentro(q) and dentro(p) else 0)
	return {"r": g["ruolo"], "h": g["mano"], "q": S["dom"][p] if not in_pausa else null, "p2": g["pers2"], "d": dd}
