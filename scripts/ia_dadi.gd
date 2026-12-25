class_name IaDadi
extends Ia
## I giocatori finti del Gioco di dadi. Sanno solo il proprio ruolo e quello che si vede al tavolo (S.sosp: positivo = sembra un fuorilegge).

func odio(p: int, q: int) -> float:
	var S: Dictionary = M.S
	var io: String = S["g"][p]["ruolo"]
	var g: Dictionary = S["g"][q]
	var debole := .25 if g["vita"] <= 2 else 0.0
	var vivi: Array = M.in_gioco()
	if S["tre"]:
		return (1.5 if g["ruolo"] == MotoreDadi.PREDA[io] and vivi.size() == 3 else .7) + debole
	if vivi.size() == 2:
		return 1.5
	var s: float = clampf(S["sosp"][q], -1, 1)
	var banditi := vivi.filter(func(x): return false).size()
	for x in S["n"]:
		if S["g"][x]["ruolo"] == "fuorilegge" and not S["g"][x]["vivo"]:
			banditi += 1
	var finiti: bool = banditi == Dati.RUOLI[S["n"]].count("fuorilegge")      # tutti i Fuorilegge gia' scoperti: resta chi si nasconde
	var capo: bool = g["ruolo"] == "sceriffo"
	match io:
		"sceriffo":
			return (.6 if finiti else .2) + s + (debole if s > 0 else 0.0)
		"vice":
			return -1.4 if capo else (.5 if finiti else .2) + s + (debole if s > 0 else 0.0)
		"fuorilegge":
			return 1.6 + debole if capo else (.12 - s * .9 if s <= 0 else -s * .7)
	if capo:
		return -.9 if g["vita"] <= 5 else .05
	return .5 + abs(s) * .15 + (.35 * s if S["g"][S["capo"]]["vita"] <= 6 else -.2 * s) + debole

func _migliore(p: int, l: Array) -> int:
	var m: int = l[0]
	var b := -99.0
	for q in l:
		var o := odio(p, q) + rng.randf() * .12
		if o > b:
			b = o
			m = q
	return m

## chi ha piu' bisogno di una Birra, e quanto vale dargliela
func _assetato(p: int, l: Array) -> Array:
	var m := p
	var b := -99.0
	for q in l:
		var g: Dictionary = M.S["g"][q]
		var ferito: int = g["max"] - g["vita"]
		var v := -.02
		if ferito > 0:
			var urg: float = .5 + float(ferito) / g["max"] * .5 + (.5 if g["vita"] <= 3 else 0.0)
			v = urg if q == p else -odio(p, q) * urg * .75
		if v > b:
			b = v
			m = q
	return [m, b]

func _valori(p: int) -> Dictionary:
	var S: Dictionary = M.S
	var MD: MotoreDadi = M
	var r := {"freccia": 0.0, "dinamite": 0.0}
	for f in ["1", "2"]:
		var l := MD.bersagli(p, f)
		var m := -9.0
		for q in l:
			m = max(m, odio(p, q))
		r[f] = m
	r["birra"] = max(0.0, _assetato(p, M.in_gioco())[1])
	var tot: float = S["g"][p]["frecce"] * .4
	for q in M.in_gioco():
		if q != p and S["g"][q]["pers"] != "paul":
			tot += odio(p, q)
	r["tot"] = tot
	var ng := MD.quanti("gatling")
	var serve := MD.soglia_gatling(p)
	r["gatling"] = 0.0 if tot <= 0 else tot * ([.05, .1, .3, .36][min(ng, 3)] if serve == 3 else [.08, .3, .5, .3][min(ng, 3)])
	if S["g"][p]["pers"] == "kit" and S["g"][p]["frecce"] > 0:
		r["gatling"] += .3
	if S["g"][p]["pers"] == "suzy" and S["g"][p]["vita"] <= S["g"][p]["max"] - 2 and MD.quanti("1") + MD.quanti("2") <= 1:
		r["1"] -= .9
		r["2"] -= .9
	return r

func _dadi(p: int) -> Array:
	var S: Dictionary = M.S
	var g: Dictionary = S["g"][p]
	var v := _valori(p)
	var resta: int = S["maxl"] - S["lanci"]
	var nd: int = S["dadi"].count("dinamite")
	var rischio: float = [.08, .3, 1.1, 1.1][min(nd, 3)] * (2.5 if g["vita"] == 1 else 1.0)
	var costo: float = .25 + g["frecce"] * .1 + (.35 if S["mucchio"] <= 3 else 0.0) * g["frecce"]
	if g["vita"] <= g["frecce"] + 1 and S["mucchio"] <= 3:
		costo += 2.0
	var media: float = (max(0.0, v["1"]) + max(0.0, v["2"]) + v["birra"] + v["gatling"]) / 6.0
	var soglia: float = media * (1.15 + .3 * resta) - (rischio + costo) / 6.0
	var l := []
	for i in 5:
		var f: String = S["dadi"][i]
		if f == "dinamite":
			if g["pers"] == "jack":
				l.append("d%d" % i)
			continue
		if v[f] < soglia:
			l.append("d%d" % i)
	return l if not l.is_empty() else ["tieni"]

func _scegli(p: int, d: Dictionary) -> Array:
	var S: Dictionary = M.S
	var g: Dictionary = S["g"][p]
	match d["tipo"]:
		"pers":
			return [d["opz"][rng.randi_range(0, 1)]["k"]]
		"dadi":
			return _dadi(p)
		"mira":
			return ["g%d" % _migliore(p, d["opz"].map(func(o): return o["g"]))]
		"birra":
			return ["g%d" % _assetato(p, d["opz"].map(func(o): return o["g"]))[0]]
		"bart":
			return ["si" if g["vita"] <= 2 or S["mucchio"] >= 4 + g["frecce"] else "no"]
		"slab":
			var k := "no"
			var b := .6 if g["vita"] > 3 else 1.3
			for o in d["opz"]:
				if o["k"] != "no":
					var q := _migliore(p, M.bersagli(p, S["dadi"][int(o["k"].substr(1))]))
					if odio(p, q) > b:
						b = odio(p, q)
						k = o["k"]
			return [k]
		"kit":
			if g["frecce"] > 0:
				return ["g%d" % p]
			var m := "no"
			var b := .3
			for o in d["opz"]:
				if o.has("g") and -odio(p, o["g"]) > b:
					b = -odio(p, o["g"])
					m = o["k"]
			return [m]
	return [d["opz"][0]["k"]]
