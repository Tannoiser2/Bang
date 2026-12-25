class_name TavoloDadi
extends Tavolo
## Il tavolo del Gioco di dadi: i cinque dadi al centro, il mucchio delle frecce, i giocatori attorno.
## Se si gioca da questo schermo i dadi sono i comandi: si toccano quelli da tenere.

func img_ruolo(p: int) -> String:
	return "q_" + M.G(p)["ruolo"]

func img_sceriffo() -> String:
	return "q_sceriffo"

func img_viso(p: int) -> String:
	return "fx_" + M.G(p)["pers"]

func nome_pers(p: int) -> String:
	return Dati.D["pers"][M.G(p)["pers"]]["n"]

func passa(d: float) -> void:
	var prima := qid
	super(d)
	if qid != prima and qid >= 0:
		var q = domanda()
		if q["tipo"] == "dadi":
			scelte = M.S["tenuti"].map(func(i): return "d%d" % i).filter(func(k): return q["opz"].any(func(o): return o["k"] == k))

func _suono(s: Dictionary) -> void:
	var n: String = {"lancio": "dadi", "freccia": "freccia", "indiani": "indiani", "sparo": "sparo", "gatling": "raffica", "danni": "danno", "cura": "cura", "morte": "morte", "esplode": "esplode", "via_freccia": "pesca"}.get(s.get("k", ""), "")
	if s.get("k", "") == "turno":
		n = "turno" if v.main.io < 0 or int(s["p"]) == v.main.io else "tocca"
	if n != "":
		v.main.suono(n)

func disponi() -> void:
	super()
	if v.main.io >= 0:
		C.size.y += 88

func posto_mazzo() -> Vector2:
	return Vector2(C.get_center().x, C.position.y + 50)

func zona_mazzo() -> Rect2:
	return Rect2(C.get_center().x - 260, C.position.y + 12, 520, 84)

func _chiede(q, tipo: String) -> bool:
	return q != null and q["tipo"] == tipo

# ------------------------------------------------------------------ i dadi
func _lato_dado() -> float:
	return min(168.0, (C.size.x - 60) / 5 - 22, C.size.y * .42)

func _posto_dado(i: int) -> Vector2:
	var l := _lato_dado()
	return Vector2(C.get_center().x + (i - 2) * (l + 22), C.position.y + 98 + (C.size.y - 98 - 84) / 2)

func _dado(c: Vector2, l: float, f: String, rot := 0.0, tinta := Color.WHITE) -> void:
	v.draw_set_transform(c + Vector2(0, l * .05), rot, Vector2.ONE)
	v.scatola(Rect2(-l / 2, -l / 2, l, l).grow(-3), Color(0, 0, 0, .4 * tinta.a), Color.TRANSPARENT, 0, int(l * .18), int(l * .07))
	v.draw_set_transform(c, rot, Vector2.ONE)
	v.draw_texture_rect(v.T("y_" + f), Rect2(-l / 2, -l / 2, l, l), false, tinta)
	v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _centro(q) -> void:
	var S: Dictionary = M.S
	v.scatola(Rect2(C.position.x - 4, C.position.y + 4, C.size.x + 8, C.size.y - 8), Color(.12, .22, .13, .55), Color(.75, .55, .25, .5), 3, 40)
	# il mucchio delle frecce
	var y := C.position.y + 40
	var poche: bool = S["mucchio"] <= 3
	var a: float = min(46.0, (C.size.x - 40) / 9 - 6)
	var x := C.get_center().x - (a + 6) * 4.5 + 3
	for i in 9:
		v.draw_texture_rect(v.T("t_freccia"), Rect2(x + i * (a + 6), y - a / 2, a, a), false, Color.WHITE if i < S["mucchio"] else Color(0, 0, 0, .3))
	var tx := "Frecce nel mucchio: %d" % S["mucchio"]
	if poche and S["mucchio"] > 0:
		tx += "   Gli Indiani sono vicini!"
	if S["lanci"] > 0 and S["vince"] == "":
		tx = "Lancio %d di %d   -   " % [S["lanci"], S["maxl"]] + tx
	v.riga(tx, C.position.x + 20, y + a / 2 + 18, C.size.x - 40, 22, Color("ff9a78") if poche else v.CREMA, v.fb, 1)
	if S["fase"] == "ruoli" or S["turno"] < 0:
		return
	var l := _lato_dado()
	var sc: Dictionary = S["scena"]
	var lancio: bool = sc.get("k", "") == "lancio" and M.in_pausa
	if S["dadi"].is_empty():
		var tocca := _chiede(q, "lancia")
		for i in 5:
			var c := _posto_dado(i)
			var su := false
			if tocca:
				su = v.zona(Rect2(c - Vector2(l, l) / 2, Vector2(l, l)).grow(10), "dl%d" % i, func(): _manda(["lancia"]))
			_dado(c + Vector2(0, (sin(v.tempo * 5 + i * .7) * 7) if tocca else 0.0), l * (1.05 if su else 1.0), "vuoto", 0.0, Color.WHITE if tocca else Color(1, 1, 1, .35))
		return
	var scelgo := _chiede(q, "dadi")
	for i in 5:
		var f: String = S["dadi"][i]
		var c := _posto_dado(i)
		var inc := (float((i * 37 + S["lanci"] * 53) % 17) / 17.0 - .5) * .16
		var r := Rect2(c - Vector2(l, l) / 2, Vector2(l, l))
		rett["d%d" % i] = r
		if lancio and i in sc["l"]:
			var u: float = clamp((t - i * .07) / .95, 0, 1)
			if u < 1:
				var da: Vector2 = pos[int(sc["p"])].get_center()
				var e: float = ease(u, .45)
				var cc := da.lerp(c, e) - Vector2(0, abs(sin(u * PI * 2.6)) * (1 - u) * 120)
				var ff: String = f if u > .86 else MotoreDadi.FACCE[(int(t * 17) + i * 5) % 6]
				_dado(cc, l * lerpf(.55, 1.0, e), ff, inc + (1 - u) * (8.0 if i % 2 == 0 else -9.0))
				continue
		if scelgo:
			var k := "d%d" % i
			var puo: bool = q["opz"].any(func(o): return o["k"] == k)
			var tengo: bool = k in scelte
			if puo:
				var su := v.zona(r.grow(12), "dd%d" % i, func(): _tieni(k))
				if tengo:
					c.y -= 16
					v.scatola(Rect2(c - Vector2(l, l) / 2, Vector2(l, l)).grow(9), v.ORO, v.ORO, 0, int(l * .22), 10)
				_dado(c, l * (1.04 if su else 1.0), f, 0.0 if tengo else inc)
				v.riga("TENGO" if tengo else "RITIRO", c.x - l / 2, r.end.y + 18, l, 24, v.ORO if tengo else Color(v.CREMA, .75), v.ft, 1, true)
			else:
				_dado(c, l, f, inc, Color(.72, .66, .62))
				v.riga("BLOCCATA", c.x - l / 2, r.end.y + 18, l, 22, Color("ff8a70"), v.ft, 1, true)
			continue
		var ora: bool = S["ora"] == i and S["vince"] == ""
		if ora:
			v.scatola(r.grow(9 + 3 * sin(v.tempo * 6)), v.ORO, v.ORO, 0, int(l * .22), 10)
		var spento: bool = not S["usati"].is_empty() and S["usati"][i] and not ora
		_dado(c, l * (1.06 if ora else 1.0), f, 0.0 if ora else inc, Color(1, 1, 1, .32) if spento else Color.WHITE)
		if not ora and not spento and i in S["tenuti"]:
			v.scatola(r.grow(4), Color.TRANSPARENT, Color(v.ORO, .9), 4, int(l * .2))
		for m in S["mire"]:
			if m[0] == i:
				var b := l * .42
				var rb := Rect2(c.x + l * .22, c.y + l * .2, b, b)
				v.scatola(rb.grow(3), v.ROSSO, v.ROSSO, 0, 8, 6)
				v.draw_texture_rect(v.T(img_viso(m[1])), rb, false)

func _tieni(k: String) -> void:
	v.main.suono("tocca")
	if k in scelte:
		scelte.erase(k)
	else:
		scelte.append(k)

func _da_ritirare(q) -> Array:
	return q["opz"].filter(func(o): return o.has("d") and not (o["k"] in scelte)).map(func(o): return o["k"])

# ------------------------------------------------------------------ i giocatori
func _giocatore(p: int, q) -> void:
	var g: Dictionary = M.G(p)
	var r: Rect2 = pos[p]
	var S: Dictionary = M.S
	var io: int = v.main.io
	var sc: Dictionary = S["scena"]
	var k: String = sc.get("k", "")
	var viva: bool = M.in_pausa
	var mia: bool = p == io and (v.main.tut == null or v.main.tut.passo() == null)
	var ferito := 0
	if k == "danni":
		for x in sc["l"]:
			if int(x[0]) == p:
				ferito = int(x[1])
	if t < .45 and (ferito > 0 or (k == "esplode" and int(sc["p"]) == p)):
		r.position.x += sin(t * 70) * 9 * (1 - t / .45)
	var az := Callable()
	if q != null:
		for o in q["opz"]:
			if o.get("g", -1) == p:
				var kk: String = o["k"]
				az = func(): _manda([kk])
	var turno: bool = S["turno"] == p and S["fase"] != "ruoli" and S["vince"] == ""
	var pulsa := .6 + .4 * sin(v.tempo * 6)
	var bere: bool = _chiede(q, "birra") or _chiede(q, "kit")
	var luce: Color = Color("6fae45") if bere else v.ROSSO
	if az.is_valid():
		v.scatola(r.grow(8), Color(luce, .35 + .35 * pulsa), luce, 4, 16)
	elif turno:
		v.scatola(r.grow(6), Color(v.ORO, .28), v.ORO, 4, 15)
	v.legno(r, turno, v.ORO if turno else Color("7a5028"), 12)
	var scuro := Color.WHITE if g["vivo"] else Color(.42, .38, .36)
	var rr := Rect2(r.position + Vector2(10, 10), Vector2(116, 116))
	v.scatola(rr.grow(3), v.INCH, v.ORO if turno else Color("9a7040"), 3, 8)
	v.draw_texture_rect(v.T(img_viso(p)), rr, false, scuro)
	var nx: String = "x_" + g["pers"]
	v.zona(rr, "f%d" % p, func(): v.ingrandisci(nx))
	var rw := 52.0
	var ruolo := Rect2(r.end.x - rw - 10, r.position.y + 10, rw, rw * 775 / 560)
	var noto: bool = g["scoperto"] or p == io
	if noto:
		var ri := img_ruolo(p)
		v.zona(ruolo, "r%d" % p, func(): v.ingrandisci(ri))
	v.carta(ruolo, img_ruolo(p) if noto else "d_dadi", scuro)
	var x := r.position.x + 140
	var w := r.size.x - 140 - rw - 20
	v.riga(g["nome"], x, r.position.y + 26, w, 31, v.CREMA if g["vivo"] else Color("a09080"), v.ft)
	v.riga(nome_pers(p), x, r.position.y + 56, w, 21, Color(v.ORO, .95 if g["vivo"] else .5), v.fb)
	if not g["vivo"]:
		v.riga("ELIMINATO", x, r.position.y + 108, r.end.x - x - 12, 32, Color("d05a48"), v.ft)
	elif S["fase"] != "ruoli":
		var tot := r.end.x - x - 12
		var b: float = min(27.0, tot / g["max"] - 2)
		for i in g["max"]:
			v.draw_texture_rect(v.T("t_vita" if i < g["vita"] else "t_vuota"), Rect2(x + i * (b + 2), r.position.y + 102 - b / 2, b, b), false)
		if io >= 0 and p != io and M.G(io)["vivo"]:
			var dd: int = M.posti(io, p)
			v.riga("a 1 posto" if dd == 1 else "a %d posti" % dd, x, r.position.y + 78, w, 17, Color(v.CREMA, .7), v.fb)
		var nf: int = g["frecce"]
		var fx := x if not mia else r.position.x + 14
		var fy := r.position.y + (136.0 if not mia else 196.0)
		var ft: float = tot if not mia else r.size.x - 28
		var fa: float = min(36.0 if not mia else 74.0, ft / max(1, nf) - 2)
		for i in nf:
			v.draw_texture_rect(v.T("t_freccia"), Rect2(fx + i * (fa + 2), fy - fa / 2, fa, fa), false)
		if nf == 0:
			v.riga("Nessuna freccia", fx, fy, ft, 18 if not mia else 24, Color(v.CREMA, .45), v.fn, 0 if not mia else 1)
	if not mia:          # la mia carta e' gia' accanto al pannello
		v.testo(Dati.D["pers"][g["pers"]]["d"], Rect2(r.position + Vector2(14, 158), Vector2(r.size.x - 28, min(r.size.y - 176, 68))), 21, Color(v.CREMA, .85 if g["vivo"] else .35), v.fn, HORIZONTAL_ALIGNMENT_LEFT, true)
	if az.is_valid():
		v.zona(r, "b%d" % p, az)
		v.riga("SCEGLI" if bere else "BERSAGLIO", r.position.x, r.end.y + 3, r.size.x, 25, v.CREMA, v.ft, 1, true)
	elif io < 0 and S["vince"] == "":
		v.zona(Rect2(x, r.position.y + 6, w, 60), "n%d" % p, func(): menu_p = p)
	if S["dom"][p] != null and p != io and not viva:
		var n := int(v.tempo * 3) % 3
		for i in 3:
			v.draw_circle(Vector2(r.end.x - 52 + i * 16, r.end.y - 10), 5 if i == n else 3.5, v.ORO if i == n else Color(v.CREMA, .6), true, -1, true)
	if t < 1.3:
		var al: float = clamp(1.3 - t, 0, 1)
		if ferito > 0:
			v.scatola(r, Color(v.ROSSO, .45 * al), Color(v.ROSSO, al), 5, 10)
			v.riga("-%d" % ferito, r.position.x, r.get_center().y - t * 40, r.size.x, 120, Color(1, .92, .85, al), v.ft, 1, true)
		elif k == "cura" and int(sc["p"]) == p:
			v.scatola(r, Color(.3, .6, .2, .35 * al), Color(.5, .8, .3, al), 5, 10)
			v.riga("+%d" % int(sc["n"]), r.position.x, r.get_center().y - t * 40, r.size.x, 110, Color(.9, 1, .8, al), v.ft, 1, true)

# ------------------------------------------------------------------ scene
func _attesa() -> String:
	var l := M.in_attesa()
	if M.S["vince"] != "" or l.is_empty():
		return ""
	if M.S["fase"] == "ruoli":
		return "Tutti guardano il proprio ruolo in segreto"
	var n := M.nome(l[0])
	match M.S["dom"][l[0]]["tipo"]:
		"lancia": return "Tocca a %s" % n
		"dadi": return "%s sceglie i dadi da tenere" % n
		"mira": return "%s prende la mira" % n
		"birra": return "%s ha una Birra: chi beve?" % n if M.S["ora"] >= 0 else "%s sceglie chi curare" % n
	return "%s sta decidendo" % n

func _tracciante(a: Vector2, b: Vector2, u: float) -> void:
	if u <= 0 or u >= 1:
		return
	var o := a.lerp(b, u)
	v.draw_line(a.lerp(b, max(0, u - .3)), o, Color(1, .85, .4, .85), 8, true)
	v.draw_circle(o, 9, Color(1, .95, .75), true, -1, true)

func _lampo(o: Vector2, g := 1.0) -> void:
	for i in 9:
		var a := i * TAU / 9 + t * 3
		v.draw_line(o, o + Vector2(cos(a), sin(a)) * (46 + 26 * (i % 2)) * g, Color(1, .8, .3, .85), 9, true)
	v.draw_circle(o, 32 * g, Color(1, .95, .7, .9), true, -1, true)

func _titolo(s: String, col: Color, z := 1.0) -> void:
	var c := C.get_center()
	v.draw_set_transform(c, -.05, Vector2(z, z))
	var w: float = v.larg(s, v.ft, 74) + 90
	v.scatola(Rect2(-w / 2, -66, w, 132), Color(.1, .04, .02, .94), col, 6, 12, 20)
	v.riga(s, -w / 2 + 20, 0, w - 40, 74, col.lightened(.35), v.ft, 1, true)
	v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _scena() -> void:
	var s: Dictionary = M.S["scena"]
	var k: String = s.get("k", "")
	var durata: float = M.durata * v.main.passo()
	var viva: bool = M.in_pausa or (domanda() == null and t < durata * .9)
	var c := C.get_center()
	var txt := ""
	if viva and k != "":
		txt = s.get("t", "")
		var p := int(s.get("p", -1))
		var e: float = ease(clamp(t / .32, 0, 1), .4)
		match k:
			"turno":
				var hw: float = 330.0 * e
				v.scatola(Rect2(c.x - hw, c.y - 84, hw * 2, 168), Color(.12, .05, .02, .95), v.ORO, 5, 14, 20)
				if e > .9:
					v.draw_texture_rect(v.T(img_viso(p)), Rect2(c.x - 306, c.y - 62, 124, 124), false)
					v.riga("Turno di", c.x - 156, c.y - 34, 440, 30, v.ORO, v.fb)
					v.riga(M.nome(p), c.x - 156, c.y + 18, 440, 58, v.CREMA, v.ft)
				txt = ""
			"freccia", "via_freccia":
				var a: Vector2 = posto_mazzo() if k == "freccia" else pos[p].get_center()
				var b: Vector2 = pos[p].get_center() if k == "freccia" else posto_mazzo()
				for i in int(s.get("n", 1)):
					var u: float = ease(clamp((t - i * .1) / .5, 0, 1), -1.8)
					if u > 0 and u < 1:
						var o: Vector2 = a.lerp(b, u) - Vector2(0, sin(u * PI) * 60)
						v.draw_set_transform(o, (b - a).angle() + PI / 4, Vector2.ONE)
						v.draw_texture_rect(v.T("t_freccia"), Rect2(-55, -55, 110, 110), false)
						v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"indiani":
				v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(.35, .06, 0, .45 * min(1.0, t * 3)))
				for j in s["l"].size():
					var q := int(s["l"][j][0])
					var b: Vector2 = pos[q].get_center()
					for i in int(s["l"][j][1]):
						var u: float = clamp((t - .7 - i * .14 - j * .05) / .4, 0, 1)
						var ang: float = -2.2 + i * .33
						var a := b + Vector2(cos(ang), sin(ang)) * 900
						if u > 0:
							var arrivo := b + Vector2((i % 5 - 2) * 44, (i % 3 - 1) * 36)
							v.draw_set_transform(a.lerp(arrivo, ease(u, 1.6)), (arrivo - a).angle() + PI / 4, Vector2.ONE)
							v.draw_texture_rect(v.T("t_freccia"), Rect2(-75, -75, 150, 150), false)
							v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
				_titolo("GLI INDIANI!", v.ROSSO, lerpf(1.7, 1.0, e))
				txt = "Ognuno perde 1 punto vita per ogni freccia che ha"
			"sparo":
				var a := _posto_dado(int(s["d"]))
				var b := _bordo(int(s["a"]), a)
				if t > .12 and t < .36:
					_lampo(a)
				_tracciante(a, b, (t - .2) / .24)
				if t > .44:
					var o: Vector2 = b.lerp(pos[int(s["a"])].get_center(), .35)
					_foro(o)
					if int(s["n"]) > 1:
						_foro(o + Vector2(44, 18))
			"gatling":
				v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(.1, .04, 0, .35 * min(1.0, t * 4)))
				for i in 14:
					var z: float = t - i * .08
					if s["l"].is_empty():
						break
					var q := int(s["l"][i % s["l"].size()])
					var b := _bordo(q, c) + Vector2((i * 37) % 90 - 45, (i * 53) % 50 - 25)
					if z > 0 and z < .1:
						_lampo(c, .8)
					_tracciante(c, b, z / .22)
					if z > .22:
						_foro(b.lerp(pos[q].get_center(), .3))
				_titolo("GATLING GUN!", v.ORO, lerpf(1.6, 1.0, e))
			"esplode":
				var u: float = clamp(t / .6, 0, 1)
				for i in 14:
					var g := i * TAU / 14
					v.draw_circle(c + Vector2(cos(g), sin(g)) * u * 300, (1 - u) * 105 + 8, Color(1, .45 + .04 * i, .1, 1 - u * .9), true, -1, true)
				v.draw_circle(c, 260 * u, Color(1, .9, .6, .8 * (1 - u)), true, -1, true)
				if t > .3:
					_titolo("DINAMITE!", v.ROSSO, lerpf(1.5, 1.0, clamp((t - .3) * 5, 0, 1)))
			"morte":
				var u: float = clamp(t / .7, 0, 1)
				var giro: float = abs(cos(u * PI))
				var h: float = min(C.size.y - 70, 430.0)
				var w := h * 560 / 775
				var mc := c - Vector2(0, 26)
				v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(.15, 0, 0, .45 * min(1.0, t * 2)))
				v.carta(Rect2(mc - Vector2(w * giro, h) / 2, Vector2(w * giro, h)), s["img"] if u > .5 else "d_dadi")
				if t > .8:
					v.draw_set_transform(mc, -.16, Vector2.ONE)
					v.scatola(Rect2(-210, -40, 420, 80), Color(.1, .05, .03, .92), v.ROSSO, 5, 6, 8)
					v.riga("ELIMINATO", -200, 0, 400, 52, v.CREMA, v.ft, 1)
					v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if txt == "" and not M.in_pausa:
		txt = _attesa()
	if txt != "" and domanda() == null:
		var lw: float = min(C.size.x - 40, v.larg(txt, v.ft, 31) + 70)
		var r := Rect2(C.get_center().x - lw / 2, C.end.y - 70, lw, 56)
		v.scatola(r, Color(.13, .06, .03, .94), v.ORO, 3, 10, 10)
		v.riga(txt, r.position.x + 24, r.get_center().y, lw - 48, 31, v.CREMA, v.ft, 1)

# ------------------------------------------------------------------ chi gioca da qui
func _mano(q) -> void:
	var W := v.size.x
	var H := v.size.y
	var io: int = v.main.io
	var y0 := H - mano_h
	v.scatola(Rect2(-10, y0 + 30, W + 20, mano_h), Color(.09, .04, .02, .8), Color(v.ORO, .55), 3, 0)
	_giocatore(io, q)
	var h := mano_h - 58
	var x := 16 + PW + 22
	var rw := 340.0
	if v.main.tut == null or v.main.tut.passo() == null:
		var cw := h * 840 / 603
		var rc := Rect2(x, y0 + 40, cw, h)
		var n: String = "x_" + M.G(io)["pers"]
		v.zona(rc, "miacarta", func(): v.ingrandisci(n))
		v.carta(rc, n)
		x += cw + 22
		var pr := Rect2(x, y0 + 40, W - rw - 34 - x, h)
		if q != null:
			v.pergamena(pr)
			v.riga(q["tit"], pr.position.x + 28, pr.position.y + 50, pr.size.x - 56, 44, v.ROSSO, v.ft)
			var tx: String = q["t"]
			if q["tipo"] == "lancia":
				tx = "Tira i cinque dadi: li puoi ritirare, tutti o in parte, fino a %d volte." % (M.S["maxl"] - 1)
			elif q["tipo"] == "mira":
				tx += " Tocca un giocatore in rosso."
			elif q["tipo"] == "birra":
				tx += " Tocca un giocatore in verde."
			v.testo(tx, Rect2(pr.position + Vector2(28, 90), Vector2(pr.size.x - 56, h - 116)), 32, v.INCH)
		else:
			_diario(pr.grow(-14), 8, 23)
	_comandi(q, Rect2(W - rw - 14, y0 + 40, rw, h))

func _comandi(q, r: Rect2) -> void:
	if q == null:
		return
	if q["tipo"] != "dadi" and q["tipo"] != "lancia":
		super(q, r)
		return
	var l := []
	if q["tipo"] == "lancia":
		l = [["TIRA I DADI", func(): _manda(["lancia"]), "rosso", true, "lancia"]]
	else:
		var n := _da_ritirare(q)
		l = [["RITIRA %s" % ("1 DADO" if n.size() == 1 else "%d DADI" % n.size()) if n.size() > 0 else "NIENTE DA RITIRARE", func(): _manda(_da_ritirare(q)), "rosso", n.size() > 0, "ritira"], ["BASTA COSÌ", func(): _manda(["tieni"]), "verde", true, "tieni"]]
	var h: float = min(112.0, r.size.y / l.size() - 12)
	var y := r.position.y + (r.size.y - l.size() * (h + 14)) / 2
	for b in l:
		var rr := Rect2(r.position.x, y, r.size.x, h)
		rett[b[4]] = rr
		v.bottone(rr, b[0], "cd" + b[4], b[1], b[2], b[3], 38)
		y += h + 14

func _finestra(q) -> void:
	if not (q["tipo"] in ["visto", "pers"]):
		return
	var r := Rect2(v.size.x / 2 - 700, 20, 1400, v.size.y - mano_h - 20)
	_velo(r)
	var g: Dictionary = M.G(v.main.io)
	var c := r.get_center() + Vector2(0, 34)
	v.riga("Sei %s" % M._il_ruolo(g["ruolo"]) if q["tipo"] == "visto" else q["t"], r.position.x + 30, r.position.y + 50, r.size.x - 60, 48, v.ORO, v.ft, 1)
	if q["tipo"] == "visto":
		var h := r.size.y - 130
		var w := h * 560 / 775
		var cw: float = min(h * 840 / 603, r.size.x - w - 120)
		var x := c.x - (w + 40 + cw) / 2
		v.carta(Rect2(x, c.y - h / 2, w, h), img_ruolo(v.main.io))
		v.carta(Rect2(x + w + 40, c.y - cw * 603 / 840 / 2, cw, cw * 603 / 840), "x_" + g["pers"])
		return
	var cw: float = min((r.size.x - 100) / 2, (r.size.y - 150) * 840 / 603)
	var h := cw * 603 / 840
	for i in 2:
		var o: Dictionary = q["opz"][i]
		var k: String = o["k"]
		var rc := Rect2(c.x - cw - 16 + i * (cw + 32), c.y - h / 2, cw, h)
		var su := v.zona(rc, "sc" + k, func(): _tocca_k(q, k))
		if k in scelte:
			v.scatola(rc.grow(10), v.ROSSO, v.ROSSO, 0, 24)
		elif su:
			v.scatola(rc.grow(7), v.ORO, v.ORO, 0, 22)
		v.carta(rc, o["img"])
