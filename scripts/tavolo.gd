class_name Tavolo
extends RefCounted
## Il tavolo visto dall'alto: giocatori attorno, mazzo e scarti al centro, scene delle carte giocate.
## Se si gioca da questo schermo (main.io >= 0) in basso c'e' la mano: le carte sono i comandi.

const PW := 440.0
const PH := 244.0

var v: Vista
var M: Motore
var ult := -1
var t := 99.0              # secondi dall'inizio della scena
var pos := {}              # posto -> Rect2
var C := Rect2()           # il centro
var mano_h := 0.0
var sel := {}              # cosa ho toccato: {c} carta, {eq} equipaggiamento, {x} chiave, {op} opzione scelta
var scelte := []           # selezione multipla
var qid := -1
var menu_p := -1           # giocatore toccato dal banco (per farlo giocare al computer)
var esci := false
var rett := {}              # dove sono finite le carte della mano e i pulsanti (serve al tutorial)

func _init(vista: Vista) -> void:
	v = vista

## immagini e nomi che cambiano nel Gioco di dadi
func img_ruolo(p: int) -> String:
	return "r_" + M.ruolo_visto(p)

func img_sceriffo() -> String:
	return "r_sceriffo"

func img_viso(p: int) -> String:
	return "f_" + ("l_" if M.G(p)["leg"] else "") + M.G(p)["pers"]

func nome_pers(p: int) -> String:
	return Dati.pers(M.G(p)["pers"])["n"]

func zona_mazzo() -> Rect2:
	return Rect2(posto_mazzo() - Vector2(66, 92), Vector2(120, 176))

func vivo() -> bool:
	return v.tempo - v._ultimo > .03

func passa(d: float) -> void:
	M = v.main.motore
	if M == null:
		return
	if int(M.S["scena"]["id"]) != ult:
		ult = int(M.S["scena"]["id"])
		t = 0.0
		_suono(M.S["scena"])
	else:
		t += d
	var q = domanda()
	var id: int = int(q["id"]) if q != null else -1
	if id != qid:
		qid = id
		sel = {}
		scelte = []
		if id >= 0 and q["tipo"] != "turno":
			v.main.suono("tocca")

func _suono(s: Dictionary) -> void:
	var n := ""
	match s.get("k", ""):
		"bang": n = "sparo"
		"gioca":
			n = "carta"
			if int(s.get("c", -1)) >= 0:
				var tt := Dati.tipo(int(s["c"]))
				if tt in ["gatling", "howitzer"]:
					n = "raffica"
				elif tt in ["pugno", "springfield", "derringer", "pepperbox", "fucile", "tomahawk", "sventagliata"]:
					n = "sparo"
		"mancato": n = "mancato"
		"risponde": n = "sparo"
		"danno": n = "danno"
		"cura": n = "cura"
		"morte": n = "morte"
		"estrai": n = "buono" if s.get("ok", false) else "male"
		"evento": n = "evento"
		"treno": n = "treno"
		"esplode": n = "esplode"
		"turno": n = "turno" if v.main.io < 0 or int(s["p"]) == v.main.io else "tocca"
		"pesca", "ruba", "scarta", "passa", "carte", "banco": n = "pesca"
	if n != "":
		v.main.suono(n)

## la domanda a cui deve rispondere chi gioca da questo schermo
func domanda():
	var io: int = v.main.io
	if io < 0 or M == null or M.in_pausa:
		return null
	return M.S["dom"][io]

# ------------------------------------------------------------------ disposizione
func disponi() -> void:
	var W := v.size.x
	var H := v.size.y
	pos.clear()
	var io: int = v.main.io
	mano_h = 326.0 if io >= 0 else 0.0
	var o: Array = M.S["ordine"].duplicate()
	if io >= 0:
		while o[0] != io:
			o.append(o.pop_front())
		o.pop_front()
		pos[io] = Rect2(16, H - mano_h + 40, PW, PH + 24)
	var n := o.size()
	var d: Array       # quanti a sinistra, sopra, a destra, sotto (in senso orario)
	if io >= 0:
		d = [[0, 0, 0, 0], [0, 1, 0, 0], [1, 0, 1, 0], [1, 1, 1, 0], [1, 2, 1, 0], [1, 3, 1, 0], [2, 2, 2, 0], [2, 3, 2, 0]][n]
	else:
		d = [[0, 0, 0, 0], [0, 1, 0, 0], [0, 1, 0, 1], [1, 0, 1, 1], [1, 1, 1, 1], [1, 2, 1, 1], [1, 2, 1, 2], [1, 3, 1, 2], [1, 3, 1, 3]][n]
	var alto := 12.0
	var basso := H - mano_h - (100.0 if io >= 0 else 12.0)
	var k := 0
	# le colonne ai lati: se la fila in alto si stringe possono salire fin sotto i pulsanti
	var stretta: bool = d[0] > 1
	var giu := 68.0
	var su: float = H - mano_h + 24 if io >= 0 else basso
	if d[1] > 2 and not stretta:
		giu = alto + PH + 8
	if d[3] > 2:
		su = basso - PH - 8
	var spazio: float = (su - giu) / max(1, d[0])
	for i in d[0]:
		pos[o[k]] = Rect2(14, su - spazio * (i + .5) - PH / 2, PW, PH)
		k += 1
	var larghezza: float = W - 2 * (PW + 28) if stretta else W - 30
	var pw: float = min(PW, larghezza / max(1, d[1]) - 14)
	for i in d[1]:
		pos[o[k]] = Rect2(W / 2 - (pw + 14) * d[1] / 2 + i * (pw + 14) + 7, alto, pw, PH)
		k += 1
	spazio = (su - giu) / max(1, d[2])
	for i in d[2]:
		pos[o[k]] = Rect2(W - PW - 14, giu + spazio * (i + .5) - PH / 2, PW, PH)
		k += 1
	pw = min(PW, (W - 30) / max(1, d[3]) - 14)
	for i in d[3]:
		pos[o[k]] = Rect2(W / 2 + (pw + 14) * d[3] / 2 - (i + 1) * (pw + 14) + 7, basso - PH, pw, PH)
		k += 1
	var cx0 := 14.0 + (PW + 16 if d[0] > 0 else 200.0)
	var cy0 := alto + (PH + 12 if d[1] > 0 else 60.0)
	var cy1 := basso - (PH + 12 if d[3] > 0 else 0.0)
	C = Rect2(cx0, cy0, W - 2 * cx0, cy1 - cy0)

func posto_mazzo() -> Vector2:
	return Vector2(C.position.x + 70, C.position.y + C.size.y * .44)

# ------------------------------------------------------------------ disegno
func disegna() -> void:
	M = v.main.motore
	v.fondo("tavolo")
	if M == null:
		return
	disponi()
	var q = domanda()
	_centro(q)
	for p in M.S["ordine"]:
		_giocatore(p, q)
	_angoli()
	_scena()
	if v.main.io >= 0:
		_mano(q)
		if q != null:
			_finestra(q)
	if menu_p >= 0:
		_menu_giocatore()
	if M.S["vince"] != "":
		_fine()
	if esci:
		_conferma_uscita()
	if v.main.tut != null:
		v.main.tut.disegna(v, self)

func _angoli() -> void:
	var W := v.size.x
	v.bottone(Rect2(12, 12, 128, 46), "MENU", "esci", func(): esci = true, "", true, 20)
	v.bottone(Rect2(148, 12, 128, 46), "REGOLE", "regt", func(): v.main.vai("regole"), "", true, 20)
	v.bottone(Rect2(W - 276, 12, 128, 46), "SUONI NO" if v.main.muto else "SUONI SÌ", "mut", v.main.cambia_suoni, "", true, 17)
	v.bottone(Rect2(W - 140, 12, 128, 46), "INTERO", "fst", func(): v.main.rete.schermo_intero(), "", true, 18)
	if v.main.io < 0:
		var H := v.size.y
		if v.main.rete.codice != "":
			v.riga("Stanza", W - 276, H - 72, 260, 22, Color(v.CREMA, .7), v.fn, 2)
			v.riga(v.main.rete.codice, W - 276, H - 36, 260, 46, v.ORO, v.ft, 2)
		_diario(Rect2(16, H - 190, 258, 176), 5, 17)

func _diario(r: Rect2, n: int, c: int) -> void:
	var l: Array = M.S["log"].slice(-n)
	var y := r.end.y
	for i in range(l.size() - 1, -1, -1):
		var h := v.alt(l[i], r.size.x, c)
		y -= h + 4
		if y < r.position.y:
			break
		v.draw_multiline_string(v.fn, Vector2(r.position.x, y + v.fn.get_ascent(c)), l[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x, c, -1, Color(v.CREMA, .95 if i == l.size() - 1 else .6))

func _centro(q) -> void:
	var S: Dictionary = M.S
	# un panno al centro del tavolo
	v.scatola(Rect2(C.position.x - 4, C.position.y + 4, C.size.x + 8, C.size.y - 8), Color(.12, .22, .13, .55), Color(.75, .55, .25, .5), 3, 40)
	var su := 0.0
	if M.treno():
		su = _treno(q)
	var alto := C.size.y - su
	var ch: float = min(176.0, alto * .42 if su == 0 else alto - 130)
	var cw := ch * 420 / 653
	var cy: float = C.position.y + C.size.y * .44 if su == 0 else C.position.y + su + 8 + ch / 2
	var y := cy - ch / 2
	var x := C.position.x + 8 + (12.0 if su > 0 else 0.0)
	for i in min(4, 1 + int(S["mazzo"].size() / 20.0)):
		v.carta(Rect2(x - i * 2, y - i * 3, cw, ch), "d_gioco", Color.WHITE, i == 0)
	v.riga("Mazzo %d" % S["mazzo"].size(), x - 10, y + ch + 16, cw + 20, 20, v.CREMA, v.fb, 1)
	x += cw + 18
	if S["scarti"].is_empty():
		v.scatola(Rect2(x, y, cw, ch), Color(0, 0, 0, .2), Color(1, 1, 1, .25), 2, 8)
	else:
		var n := Dati.img(S["scarti"][-1])
		v.zona(Rect2(x, y, cw, ch), "scarti", func(): v.ingrandisci(n))
		v.carta(Rect2(x, y, cw, ch), n)
	v.riga("Scarti %d" % S["scarti"].size(), x - 10, y + ch + 16, cw + 20, 20, v.CREMA, v.fb, 1)
	var sx := x + cw + 22
	# eventi, a destra
	var ev := []
	if "noon" in S["esp"] or "pugno" in S["esp"]:
		ev.append(["e_" + S["evento"] if S["evento"] != "" else ("d_noon" if "noon" in S["esp"] else "d_pugno"), "Evento" if S["evento"] != "" else "Dal 2º giro"])
	if "wws" in S["esp"]:
		ev.append(["e_" + S["wws"] if S["wws"] != "" else "d_wws", "Wild West Show"])
	x = C.end.x - 8 - ev.size() * (cw + 14) + 14
	var dx := x - 22
	for e in ev:
		var n: String = e[0]
		var r := Rect2(x, y, cw, ch)
		if n.begins_with("e_"):
			v.zona(r, "ev" + n, func(): v.ingrandisci(n))
			v.scatola(r.grow(4), v.ORO, v.ORO, 0, 10)
		v.carta(r, n)
		v.riga(e[1], x - 14, y + ch + 16, cw + 28, 18, v.CREMA, v.fb, 1)
		x += cw + 14
	# in mezzo: il mercato di Gold Rush e le Imprese
	var l := []
	for i in S["eqf"].size():
		l.append(["g_" + S["eqf"][i], i, {}])
	for z in S["imp"]:
		l.append(["i_" + z["k"], -1, z["s"]])
	if l.is_empty():
		return
	var gh: float = min(210.0, alto * .5 if su == 0 else ch + 16)
	var gw := gh * 420 / 653
	var spazio := dx - sx
	if l.size() * (gw + 12) > spazio:
		gw = spazio / l.size() - 10
		gh = gw * 653 / 420
	var righe := 1
	var ng: int = S["eqf"].size()
	if su > 0 and ng > 0 and not S["imp"].is_empty() and min(190.0, (alto - 104) / 2) > gh:       # due file: mercato sopra, Imprese sotto
		righe = 2
		gh = min(190.0, (alto - 104) / 2)
		gw = min(gh * 420 / 653, spazio / max(ng, S["imp"].size()) - 10)
		gh = gw * 653 / 420
	var gx := (sx + dx) / 2 - (l.size() * (gw + 12) - 12) / 2
	for i in l.size():
		var n: String = l[i][0]
		var e: int = l[i][1]
		var r := Rect2(gx + i * (gw + 12), cy - gh / 2, gw, gh)
		if righe == 2:
			var nr: int = ng if e >= 0 else l.size() - ng
			var j: int = i if e >= 0 else i - ng
			r.position = Vector2((sx + dx) / 2 - (nr * (gw + 12) - 12) / 2 + j * (gw + 12), C.position.y + su + 6 + (0.0 if e >= 0 else gh + 10))
		var att := false
		if q != null and q["tipo"] == "turno":
			for o in q["opz"]:
				if (e >= 0 and o["k"].begins_with("e%d" % e) and o.has("costo")) or (e < 0 and o.get("img", "") == n):
					att = true
		if att:
			var sc := {"eq": e} if e >= 0 else {"im": n}
			var sopra := v.zona(r, "eq%d" % i, func(): sel = sc)
			v.scatola(r.grow(6), v.ORO if sel == sc or sopra else Color(v.ORO, .55 + .3 * sin(v.tempo * 5)), v.ORO, 0, 12)
		else:
			v.zona(r, "eqz%d" % i, func(): v.ingrandisci(n))
		v.carta(r, n)
		# segnalini Fama
		var k := 0
		for p in l[i][2]:
			for z in l[i][2][p]:
				var b := gw * .24
				v.draw_texture_rect(v.T("t_fama%d" % (p % 8)), Rect2(r.position.x + 4 + (k % 4) * (b + 1), r.position.y + 4 + int(k / 4.0) * (b + 1), b, b), false)
				k += 1

## il binario: le stazioni in fila, sotto il treno che le attraversa. Ritorna l'altezza usata
func _treno(q) -> float:
	var tr: Dictionary = M.S["tr"]
	var n: int = tr["st"].size()
	var posti := n + 1              # un posto prima della prima stazione
	var w: float = min(132.0, (C.size.x - 40) / posti - 6)
	var hs := w * .74
	var hv := w * .40
	var x0 := C.get_center().x - posti * (w + 6) / 2 + 3
	var y := C.position.y + 14
	var sc: Dictionary = M.S["scena"]
	var u: float = ease(clamp(t / .9, 0, 1), -2.0) if sc.get("k", "") == "treno" and M.in_pausa else 1.0
	for i in n:
		var st: String = tr["st"][i]
		var r := Rect2(x0 + (i + 1) * (w + 6), y, w, hs)
		var nn := "s_" + st
		v.zona(r, "st%d" % i, func(): v.ingrandisci(nn))
		v.scatola(r.grow(2), v.INCH, Color("8a5a2b"), 2, 6)
		v.draw_texture_rect_region(v.T(nn), r, Rect2(0, 58, 420, 311))
		v.scatola(Rect2(r.position.x, r.end.y - 19, w, 19), Color(.1, .04, .02, .82))
		v.riga(Dati.J["staz"][st]["n"], r.position.x + 3, r.end.y - 9, w - 6, 16, v.CREMA, v.fb, 1)
	var yb := y + hs + 6
	for k in 2:
		v.draw_line(Vector2(x0, yb + hv + 1 + k * 5), Vector2(x0 + posti * (w + 6) - 6, yb + hv + 1 + k * 5), Color(.08, .04, .02, .9) if k == 0 else Color(.35, .2, .1, .9), 3)
	var lx: float = x0 + (tr["pos"] + 1 - (1 - u)) * (w + 6)
	for i in range(tr["vag"].size(), -1, -1):
		var im: String = "o_" + tr["loco"] if i == 0 else Dati.img(tr["vag"][i - 1])
		var r := Rect2(lx - i * (w + 6), yb, w, hv)
		if r.position.x < x0 - 4 or r.position.x > x0 + posti * (w + 6) - w:
			continue
		var att := false
		if i > 0 and q != null and q["tipo"] == "turno":
			att = q["opz"].any(func(o): return o.has("tr") and o["img"] == im)
		if att:
			var su := v.zona(r, "vg%d" % i, func(): sel = {"im": im})
			v.scatola(r.grow(5), v.ORO if su or sel.get("im", "") == im else Color(v.ORO, .55 + .3 * sin(v.tempo * 5)), v.ORO, 0, 8)
		else:
			v.zona(r, "vz%d" % i, func(): v.ingrandisci(im))
		v.scatola(r.grow(1), Color("e9b765"), v.INCH, 2, 5)
		v.draw_texture_rect_region(v.T(im), r, Rect2(0, 398, 420, 146) if i > 0 else Rect2(0, 350, 420, 168))
	return hs + hv + 34

func _attesa() -> String:
	var l := M.in_attesa()
	if M.S["vince"] != "":
		return ""
	if M.S["fase"] == "ruoli":
		return "Tutti guardano il proprio ruolo in segreto"
	if l.is_empty():
		return ""
	if l.size() > 2:
		return "%d giocatori stanno decidendo" % l.size()
	var nn := l.map(func(p): return M.nome(p))
	var tipo: String = M.S["dom"][l[0]]["tipo"]
	if l.size() == 1 and tipo == "turno":
		return "Tocca a %s" % nn[0]
	return "%s deve rispondere: %s" % [nn[0], M.S["dom"][l[0]]["tit"]] if l.size() == 1 else "Decidono %s e %s" % nn

func _giocatore(p: int, q) -> void:
	var g: Dictionary = M.G(p)
	var r: Rect2 = pos[p]
	var S: Dictionary = M.S
	var io: int = v.main.io
	var sc: Dictionary = S["scena"]
	var den := M.dentro(p)
	if t < .45 and sc.get("k", "") in ["danno", "esplode"] and int(sc.get("p", -1)) == p:
		r.position.x += sin(t * 70) * 9 * (1 - t / .45)
	# bersaglio?
	var az := Callable()
	var ops := _ops(q)
	if q != null:
		if q["tipo"] == "turno":
			for o in ops:
				if o.has("b") and p in o["b"] and (ops.size() == 1 or sel.get("op", "") == o["k"]):
					var k: String = o["k"]
					az = func(): _manda([k + ">%d" % p])
		else:
			for o in q["opz"]:
				if o.get("g", -1) == p:
					var k: String = o["k"]
					az = func(): _manda([k])
	var turno: bool = S["turno"] == p and S["fase"] != "ruoli" and S["vince"] == ""
	var pulsa := .6 + .4 * sin(v.tempo * 6)
	if az.is_valid():
		v.scatola(r.grow(8), Color(v.ROSSO, .35 + .35 * pulsa), v.ROSSO, 4, 16)
	elif turno:
		v.scatola(r.grow(6), Color(v.ORO, .28), v.ORO, 4, 15)
	v.legno(r, turno, v.ORO if turno else Color("7a5028"), 12)
	var scuro := Color.WHITE if den else Color(.42, .38, .36)
	# ritratto
	var rr := Rect2(r.position + Vector2(10, 10), Vector2(104, 104))
	v.scatola(rr.grow(3), v.INCH, v.ORO if turno else Color("9a7040"), 3, 8)
	var pn: String = ("l_" if g["leg"] else "") + g["pers"]
	v.draw_texture_rect(v.T("f_" + pn), rr, false, scuro)
	v.zona(rr, "f%d" % p, func(): v.ingrandisci("p_" + pn if not pn.begins_with("l_") else pn))
	# ruolo
	var rw := 48.0
	var ruolo := Rect2(r.end.x - rw - 10, r.position.y + 10, rw, rw * 653 / 420)
	var noto: bool = g["scoperto"] or p == io
	var ri: String = "r_" + M.ruolo_visto(p) if noto else "d_ruolo"
	if noto:
		v.zona(ruolo, "r%d" % p, func(): v.ingrandisci(ri))
	v.carta(ruolo, ri, scuro)
	# nome, personaggio, vita
	var x := r.position.x + 126
	var w := r.size.x - 126 - rw - 24
	v.riga(g["nome"], x, r.position.y + 25, w, 29, v.CREMA if den else Color("a09080"), v.ft)
	var sotto: String = Dati.pers(g["pers"])["n"]
	if g["pers"] == "vera" and g["copia"] != "":
		sotto += " (%s)" % Dati.pers(g["copia"])["n"]
	elif not g["extra"].is_empty():
		sotto += " (%s, %s)" % [Dati.pers(g["extra"][0])["n"], Dati.pers(g["extra"][1])["n"]]
	v.riga(sotto, x, r.position.y + 52, w, 20, Color(v.ORO, .95 if den else .5), v.fb)
	if S["fase"] != "ruoli" and den:
		var nm: int = max(1, g["max"])
		var b: float = min(33.0, (r.size.x - 200) / nm - 2)
		if g["vivo"]:
			for i in nm:
				v.draw_texture_rect(v.T("t_vita" if i < g["vita"] else "t_vuota"), Rect2(x + i * (b + 2), r.position.y + 81 - b / 2, b, b), false)
		else:
			v.riga("OMBRA" if g["ombra"] and M.ombre() else "FANTASMA", x, r.position.y + 80, w, 24, Color("a8d8e8"), v.ft)
		var info := "Portata %d" % M.portata(p)
		if io >= 0 and p != io and M.dentro(io):
			info = "Distanza %d, portata %d" % [M.dist(io, p), M.portata(p)]
		var gx := x
		var ic := []
		if g["pep"] > 0 or M.gold():
			ic.append(["t_pepita", g["pep"]])
		if M.armed():
			ic.append(["t_carica", g["car"]])
		if M.leggende() and not g["leg"]:
			ic.append(["t_fama%d" % (p % 8), g["fama"]])
		for z in ic:
			v.draw_texture_rect(v.T(z[0]), Rect2(gx, r.position.y + 98, 22, 22), false)
			v.riga(str(z[1]), gx + 25, r.position.y + 109, 22, 21, v.ORO, v.fb)
			gx += 44 if r.size.x > 380 else 38
		if ic.size() > 1:
			info = info.replace("Distanza", "dist.").replace("portata", "port.").replace("Portata", "Port.")
		if ic.size() > 2 and r.size.x < 380:
			info = info.split(",")[0]
		v.riga(info, gx + (4 if gx > x else 0), r.position.y + 109, r.end.x - gx - 14, 18, Color(v.CREMA, .75))
	if not den:
		v.riga("ELIMINATO", r.position.x + 126, r.position.y + 96, w, 30, Color("d05a48"), v.ft)
	# mano coperta e carte in gioco
	var ch := r.size.y - 124 - 10
	var cw := ch * 420 / 653
	var cy := r.position.y + 124
	var cx := r.position.x + 10
	var nmano: int = g["mano"].size()
	if p != io and nmano > 0:
		if M.evento("sacagawea"):
			for i in nmano:
				var n := Dati.img(g["mano"][i])
				var rc := Rect2(cx + i * min(18.0, 100.0 / nmano), cy, cw, ch)
				v.zona(rc, "hs%d_%d" % [p, i], func(): v.ingrandisci(n))
				v.carta(rc, n)
			cx += cw + min(18.0, 100.0 / nmano) * (nmano - 1) + 8
		else:
			var kk: int = min(4, nmano)
			for i in kk:
				v.carta(Rect2(cx + i * 5, cy, cw, ch), "d_gioco", Color.WHITE, i == 0)
			var cc := Vector2(cx + cw / 2 + 8, cy + ch / 2)
			v.draw_circle(cc, 21, v.INCH, true, -1, true)
			v.draw_circle(cc, 18, v.CREMA, true, -1, true)
			v.riga(str(nmano), cc.x - 18, cc.y, 36, 27, v.INCH, v.ft, 1)
			cx += cw + 26
	var lc := []
	for c in g["gioco"]:
		lc.append([Dati.img(c), c])
	for e in g["equip"]:
		lc.append(["g_" + e, -1])
	if not lc.is_empty():
		var av := r.end.x - 10 - cx - cw
		var passo: float = min(cw + 6, av / max(1, lc.size() - 1)) if lc.size() > 1 else 0.0
		for i in lc.size():
			var n: String = lc[i][0]
			var c: int = lc[i][1]
			var rc := Rect2(cx + i * passo, cy, cw, ch)
			var usa := Callable()
			if q != null:
				for o in q["opz"]:
					if p == io and c >= 0 and o.get("c", -1) == c:
						usa = (func(): sel = {"c": c}) if q["tipo"] == "turno" else (func(): _tocca(q, c))
					elif c < 0 and o["k"] == "x%d_%s" % [p, n.substr(2)]:
						var k: String = o["k"]
						usa = func(): sel = {"x": k}
			if usa.is_valid():
				v.scatola(rc.grow(5), Color(v.ORO, .6 + .3 * pulsa), v.ORO, 0, 8)
			if not az.is_valid():
				v.zona(rc, "g%d_%d" % [p, i], usa if usa.is_valid() else func(): v.ingrandisci(n))
			v.carta(rc, n)
			if c >= 0 and S["car"].has(c):
				var bb := Rect2(rc.position.x + 2, rc.end.y - cw * .46, cw * .9, cw * .42)
				v.scatola(bb, Color(.1, .05, .02, .88), v.ORO, 2, 6)
				v.draw_texture_rect(v.T("t_carica"), Rect2(bb.position + Vector2(3, 3), Vector2(bb.size.y - 6, bb.size.y - 6)), false)
				v.riga(str(S["car"][c]), bb.position.x + bb.size.y, bb.get_center().y, bb.size.x - bb.size.y - 4, 24, v.CREMA, v.fb, 1)
			if ("c%d" % c) in scelte:
				v.scatola(rc, Color(v.ROSSO, .35), v.ROSSO, 4, 6)
	if az.is_valid():
		v.zona(r, "b%d" % p, az)
		v.riga("BERSAGLIO" if q["tipo"] == "turno" else "SCEGLI", r.position.x, r.end.y - 4, r.size.x, 25, v.CREMA, v.ft, 1, true)
	elif io < 0 and S["vince"] == "":
		var rn := Rect2(x, r.position.y + 6, w, 54)
		v.zona(rn, "n%d" % p, func(): menu_p = p)
	# sta decidendo
	if S["dom"][p] != null and p != io and not M.in_pausa:
		var n := int(v.tempo * 3) % 3
		for i in 3:
			v.draw_circle(Vector2(r.end.x - 52 + i * 16, r.end.y - 14), 5 if i == n else 3.5, v.ORO if i == n else Color(v.CREMA, .6), true, -1, true)
	# danno e cura
	if int(sc.get("p", -1)) == p and t < 1.3:
		var a: float = clamp(1.3 - t, 0, 1)
		if sc["k"] == "danno":
			v.scatola(r, Color(v.ROSSO, .45 * a), Color(v.ROSSO, a), 5, 10)
			v.riga("-%d" % int(sc["n"]), r.position.x, r.get_center().y - t * 40, r.size.x, 120, Color(1, .92, .85, a), v.ft, 1, true)
		elif sc["k"] == "cura":
			v.scatola(r, Color(.3, .6, .2, .35 * a), Color(.5, .8, .3, a), 5, 10)
			v.riga("+%d" % int(sc["n"]), r.position.x, r.get_center().y - t * 40, r.size.x, 110, Color(.9, 1, .8, a), v.ft, 1, true)

# ------------------------------------------------------------------ scene
func _bordo(p: int, verso: Vector2) -> Vector2:
	var r: Rect2 = pos[p]
	var c := r.get_center()
	var d := verso - c
	if d.length() < 1:
		return c
	var k: float = min(r.size.x / 2 / max(.01, abs(d.x)), r.size.y / 2 / max(.01, abs(d.y)))
	return c + d * min(1.0, k)

func _freccia(a: Vector2, b: Vector2, k: float, col: Color) -> void:
	var e := a.lerp(b, k)
	v.draw_line(a, e, Color(0, 0, 0, .5), 13, true)
	v.draw_line(a, e, col, 7, true)
	if k > .95:
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		v.draw_colored_polygon(PackedVector2Array([b + d * 10, b - d * 26 + n * 18, b - d * 26 - n * 18]), col)

func _scena() -> void:
	var s: Dictionary = M.S["scena"]
	var k: String = s.get("k", "")
	var durata: float = M.durata * v.main.passo()
	var mc := C.get_center() - Vector2(0, 26)
	var h: float = min(C.size.y - 96, 400.0)
	var w := h * 420 / 653
	var viva: bool = M.in_pausa or (domanda() == null and t < durata * .9)
	var banco: Array = M.S["banco"]
	if not banco.is_empty() and domanda() == null:
		_fila(banco.map(func(c): return Dati.img(c)), mc, min(h, 300))
	var txt := ""
	if viva and k != "":
		txt = s.get("t", "")
		var p := int(s.get("p", -1))
		var a := int(s.get("a", -1))
		var img: String = Dati.img(int(s["c"])) if int(s.get("c", -1)) >= 0 else s.get("img", "")
		var da: Vector2 = pos[p].get_center() if pos.has(p) else posto_mazzo()
		var e: float = ease(clamp(t / .32, 0, 1), .4)
		match k:
			"bang", "gioca", "mancato", "risponde", "scarta":
				if img != "":
					var c := da.lerp(mc, e)
					var kk := lerpf(.35, 1.0, e)
					v.carta(Rect2(c - Vector2(w, h) * kk / 2, Vector2(w, h) * kk), img)
				if k == "bang" and a >= 0:
					var b := _bordo(a, mc)
					var u: float = clamp((t - .38) / .22, 0, 1)
					if t > .3 and t < .52:
						var o := mc + (b - mc).normalized() * w * .5
						for i in 9:
							var g := i * TAU / 9 + t * 3
							v.draw_line(o, o + Vector2(cos(g), sin(g)) * (50 + 30 * (i % 2)), Color(1, .8, .3, .85), 9, true)
						v.draw_circle(o, 34, Color(1, .95, .7, .9), true, -1, true)
					if u > 0 and u < 1:
						var o := mc.lerp(b, u)
						v.draw_line(mc.lerp(b, max(0, u - .3)), o, Color(1, .85, .4, .8), 8, true)
						v.draw_circle(o, 9, Color(1, .95, .75), true, -1, true)
					elif u >= 1:
						_foro(b.lerp(pos[a].get_center(), .35))
				elif k == "gioca" and a >= 0 and pos.has(a) and t > .3:
					_freccia(mc + (_bordo(a, mc) - mc).normalized() * w * .45, _bordo(a, mc), clamp((t - .3) / .25, 0, 1), v.ORO)
				elif k == "mancato" and t > .25:
					var z := lerpf(2.2, 1.0, ease(clamp((t - .25) / .15, 0, 1), .4))
					v.draw_set_transform(mc, -.2, Vector2(z, z))
					v.scatola(Rect2(-190, -44, 380, 88), Color(.95, .88, .7, .94), v.ROSSO, 6, 8, 8)
					v.riga("MANCATO!", -180, 0, 360, 58, v.ROSSO, v.ft, 1)
					v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"ruba", "passa":
				var b: Vector2 = pos[a].get_center() if pos.has(a) else mc
				var u: float = ease(clamp((t - .7) / .5, 0, 1), -2.0)
				var arr: Vector2 = da if k == "ruba" else b
				var par: Vector2 = b if k == "ruba" else da
				var c := par.lerp(mc, ease(clamp(t / .3, 0, 1), .4)) if t < .7 else mc.lerp(arr, u)
				var kk := lerpf(.4, .75, ease(clamp(t / .3, 0, 1), .4)) if t < .7 else lerpf(.75, .3, u)
				if u < 1:
					v.carta(Rect2(c - Vector2(w, h) * kk / 2, Vector2(w, h) * kk), img if img != "" else "d_gioco")
			"pesca":
				for i in min(5, int(s.get("n", 1))):
					var u: float = ease(clamp((t - i * .16) / .45, 0, 1), -2.0)
					if u > 0 and u < 1:
						var c := posto_mazzo().lerp(da, u)
						v.carta(Rect2(c - Vector2(55, 85), Vector2(110, 171)), "d_gioco")
			"estrai":
				var l: Array = s["l"]
				var cw := w * .82
				var chh := h * .82
				for i in l.size():
					var c := mc + Vector2((i - (l.size() - 1) / 2.0) * (cw + 20), 0)
					var u: float = clamp((t - .15 * i) / .3, 0, 1)
					var giro: float = abs(cos(u * PI))
					var sua: bool = int(l[i]) == int(s["c"])
					if u >= 1 and sua:
						v.scatola(Rect2(c - Vector2(cw, chh) / 2, Vector2(cw, chh)).grow(11), Color("5c9a3c") if s["ok"] else v.ROSSO, Color.TRANSPARENT, 0, 20)
					v.carta(Rect2(c - Vector2(cw * giro, chh) / 2, Vector2(cw * giro, chh)), Dati.img(int(l[i])) if u > .5 else "d_gioco", Color.WHITE if sua or u < 1 else Color(.6, .6, .6))
				if t > .6:
					txt += ": " + ("funziona!" if s["ok"] else "niente da fare")
			"evento":
				var z: float = lerpf(1.5, 1.0, e)
				var hh := h * 1.12 * z
				v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0, 0, 0, .45 * min(1.0, t * 3)))
				v.scatola(Rect2(mc - Vector2(hh * 420 / 653, hh) / 2, Vector2(hh * 420 / 653, hh)).grow(10), v.ORO, Color.TRANSPARENT, 0, 22, 30)
				v.carta(Rect2(mc - Vector2(hh * 420 / 653, hh) / 2, Vector2(hh * 420 / 653, hh)), img)
			"morte":
				var u: float = clamp(t / .7, 0, 1)
				var giro: float = abs(cos(u * PI))
				v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(.15, 0, 0, .4 * min(1.0, t * 2)))
				v.carta(Rect2(mc - Vector2(w * giro, h) / 2, Vector2(w * giro, h)), img if u > .5 else "d_ruolo")
				if t > .8:
					v.draw_set_transform(mc + Vector2(0, h * .06), -.16, Vector2.ONE)
					v.scatola(Rect2(-210, -40, 420, 80), Color(.1, .05, .03, .92), v.ROSSO, 5, 6, 8)
					v.riga("ELIMINATO", -200, 0, 400, 52, v.CREMA, v.ft, 1)
					v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"turno":
				var hw := 330.0 * e
				v.scatola(Rect2(mc.x - hw, mc.y - 84, hw * 2, 168), Color(.12, .05, .02, .94), v.ORO, 5, 14, 20)
				if e > .9:
					v.draw_texture_rect(v.T("f_" + ("l_" if M.G(p)["leg"] else "") + M.G(p)["pers"]), Rect2(mc.x - 300, mc.y - 62, 124, 124), false)
					v.riga("Turno di", mc.x - 150, mc.y - 34, 430, 30, v.ORO, v.fb)
					v.riga(M.nome(p), mc.x - 150, mc.y + 18, 430, 58, v.CREMA, v.ft)
				txt = ""
			"esplode":
				var u: float = clamp(t / .6, 0, 1)
				v.carta(Rect2(mc - Vector2(w, h) * .4, Vector2(w, h) * .8), img)
				for i in 14:
					var g := i * TAU / 14
					v.draw_circle(mc + Vector2(cos(g), sin(g)) * u * 230, (1 - u) * 95 + 8, Color(1, .45 + .04 * i, .1, 1 - u * .85), true, -1, true)
				v.draw_circle(mc, 210 * u, Color(1, .9, .6, .8 * (1 - u)), true, -1, true)
			"carte":
				_fila(s["l"].map(func(c): return Dati.img(int(c))), mc, min(h, 320))
			"danno", "cura", "banco":
				pass
			_:
				if img != "":
					v.carta(Rect2(mc - Vector2(w, h) * .45, Vector2(w, h) * .9), img)
	if txt == "" and (not viva or k != "turno"):
		txt = _attesa()
	if txt != "" and v.main.io < 0 or (txt != "" and domanda() == null):
		var lw: float = min(C.size.x - 40, v.larg(txt, v.ft, 31) + 70)
		var r := Rect2(C.get_center().x - lw / 2, C.end.y - 70, lw, 56)
		v.scatola(r, Color(.13, .06, .03, .94), v.ORO, 3, 10, 10)
		v.riga(txt, r.position.x + 24, r.get_center().y, lw - 48, 31, v.CREMA, v.ft, 1)

func _foro(c: Vector2) -> void:
	v.draw_circle(c, 13, Color(.05, .02, .01, .95), true, -1, true)
	for i in 7:
		var g := i * TAU / 7 + .3
		v.draw_line(c + Vector2(cos(g), sin(g)) * 12, c + Vector2(cos(g), sin(g)) * (22 + 7 * (i % 3)), Color(.05, .02, .01, .8), 3, true)

func _fila(l: Array, c: Vector2, h: float) -> void:
	var w := h * 420 / 653
	var passo: float = min(w + 14, (C.size.x - 40 - w) / max(1, l.size() - 1))
	for i in l.size():
		v.carta(Rect2(c.x - (passo * (l.size() - 1) + w) / 2 + i * passo, c.y - h / 2, w, h), l[i])

# ------------------------------------------------------------------ la mano di chi gioca da qui
func _manda(r: Array) -> void:
	v.main.rispondi_qui(r)

## opzioni legate a cio' che ho toccato
func _ops(q) -> Array:
	var l := []
	if q == null or q["tipo"] != "turno" or sel.is_empty():
		return l
	for o in q["opz"]:
		if sel.has("c") and o.get("c", -1) == sel["c"]:
			l.append(o)
		elif sel.has("eq") and o["k"].begins_with("e%d" % sel["eq"]) and o.has("costo"):
			l.append(o)
		elif sel.has("x") and o["k"] == sel["x"]:
			l.append(o)
		elif sel.has("im") and o.get("img", "") == sel["im"] and not o.has("c"):
			l.append(o)
	return l

func _tocca(q, c: int) -> void:
	var k := "c%d" % c
	if k in scelte:
		scelte.erase(k)
		return
	if int(q["max"]) == 1:
		scelte = [k]
	elif scelte.size() < int(q["max"]):
		scelte.append(k)

func _mano(q) -> void:
	var W := v.size.x
	var H := v.size.y
	var io: int = v.main.io
	var g: Dictionary = M.G(io)
	var y0 := H - mano_h
	v.scatola(Rect2(-10, y0 + 30, W + 20, mano_h), Color(.09, .04, .02, .8), Color(v.ORO, .55), 3, 0)
	_giocatore(io, q)
	var x0 := 16 + PW + 24
	var rw := 330.0
	var av := W - x0 - rw - 34
	var h := mano_h - 46
	var w := h * 420 / 653
	var m: Array = g["mano"]
	var turno: bool = q != null and q["tipo"] == "turno"
	var passo: float = min(w + 10, (av - w) / max(1, m.size() - 1)) if m.size() > 1 else 0.0
	var ix := x0 + (av - (passo * (m.size() - 1) + w)) / 2
	if m.is_empty():
		v.riga("Nessuna carta in mano" if M.dentro(io) else "Sei stato eliminato: resta a guardare come va a finire", x0, y0 + mano_h / 2 + 20, av, 30, Color(v.CREMA, .6), v.fn, 1)
	for i in m.size():
		var c: int = m[i]
		var k := "c%d" % c
		var puo := false
		if q != null:
			for o in q["opz"]:
				if o.get("c", -1) == c:
					puo = true
		var su: bool = sel.get("c", -1) == c or k in scelte
		var r := Rect2(ix + i * passo, y0 + 38 - (26 if su else 0), w, h)
		rett[k] = r
		var zr := r if i == m.size() - 1 else Rect2(r.position, Vector2(min(passo, w), h))
		var att := false
		if puo and turno:
			att = v.zona(zr, "m%d" % c, func(): _tocca_mano(q, c))
		elif puo:
			att = v.zona(zr, "m%d" % c, func(): _tocca(q, c))
		else:
			var n := Dati.img(c)
			v.zona(zr, "m%d" % c, func(): v.ingrandisci(n))
		if su:
			v.scatola(r.grow(7), v.ROSSO, v.ROSSO, 0, 16)
		elif puo:
			v.scatola(r.grow(5), Color(v.ORO, .9 if att else .5 + .2 * sin(v.tempo * 4)), v.ORO, 0, 14)
		v.carta(r, Dati.img(c), Color.WHITE if puo or q == null else Color(.55, .52, .5))
	_comandi(q, Rect2(W - rw - 16, y0 + 40, rw, mano_h - 50))
	# cosa fare
	if q != null:
		var pr := Rect2(W / 2 - 488, y0 - 92, 976, 98)
		v.pergamena(pr)
		var tit: String = q["tit"]
		var tx: String = q["t"]
		if turno:
			tx = "Tocca una carta per giocarla, oppure chiudi il turno."
			var ops := _ops(q)
			if not ops.is_empty():
				if sel.has("c"):
					tit = Dati.nome(Dati.tipo(sel["c"]))
					tx = Dati.J["tipi"][Dati.tipo(sel["c"])]["d"]
				elif ops[0].has("img"):
					tit = v.nome_img(ops[0]["img"])
					tx = v.descrizione(ops[0]["img"]).split("\n")[0]
					if ops[0].has("tr"):
						tx += "\n" + " ".join(ops.map(func(o): return o["t"]))
			elif sel.has("op"):
				for o in q["opz"]:
					if o["k"] == sel["op"]:
						tx = o["t"]
		var tw: float = min(330.0, v.larg(tit, v.ft, 34))
		v.riga(tit, pr.position.x + 28, pr.get_center().y, 330, 34, v.ROSSO, v.ft)
		v.testo(tx, Rect2(pr.position.x + 50 + tw, pr.position.y + 12, pr.size.x - tw - 78, pr.size.y - 24), 26, v.INCH, v.fn, HORIZONTAL_ALIGNMENT_LEFT, true)

func _tocca_mano(q, c: int) -> void:
	if sel.get("c", -1) == c:        # secondo tocco: se non c'e' da scegliere altro, si gioca
		var ops := _ops(q)
		if ops.size() == 1 and not ops[0].has("b"):
			_manda([ops[0]["k"]])
			return
		sel = {}
		return
	sel = {"c": c}

func _comandi(q, r: Rect2) -> void:
	if q == null:
		_diario(r, 6, 19)
		return
	var l := []            # [testo, azione, stile]
	if q["tipo"] == "turno":
		var ops := _ops(q)
		if not sel.is_empty() and not (sel.has("op") and ops.is_empty()):
			for o in ops:
				var k: String = o["k"]
				if o.has("b"):
					if ops.size() > 1:
						l.append([o["t"].to_upper(), func(): sel["op"] = k, "rosso" if sel.get("op", "") == k else ""])
				else:
					l.append([o.get("br", o["t"]).to_upper(), func(): _manda([k]), "rosso"])
			if ops.any(func(o): return o.has("b")) and (ops.size() == 1 or sel.has("op")):
				v.testo("Tocca un giocatore evidenziato in rosso", Rect2(r.position.x, r.end.y - 150, r.size.x, 70), 24, v.ORO, v.fb, HORIZONTAL_ALIGNMENT_CENTER, true)
			l.append(["ANNULLA", func(): sel = {}, "chiaro"])
		else:
			for o in q["opz"]:
				if o["k"] == "fine" or o.has("c") or o.has("costo") or o.has("tr") or o.get("img", "").begins_with("i_"):
					continue
				var k: String = o["k"]
				if o.has("b"):
					l.append([o["t"], func(): sel = {"op": k, "k": k}, "rosso" if sel.get("op", "") == k else "verde"])
				else:
					l.append([o["t"], func(): _manda([k]), "verde"])
			for o in q["opz"]:
				if o["k"] == "fine":
					l.append([o["t"], func(): _manda(["fine"]), "rosso"])
	else:
		var molte := _solo_testo(q).size() > 4
		for o in q["opz"]:
			if not o.has("c") and not o.has("img") and not o.has("g") and not molte:
				var k: String = o["k"]
				l.append([o["t"], func(): _manda([k]), "rosso" if o.get("sola", false) else ""])
		if q["opz"].any(func(o): return (o.has("c") or o.has("img")) and not o.get("sola", false)):
			var n := scelte.size()
			var ok: bool = n >= int(q["min"]) and n <= int(q["max"])
			l.append(["CONFERMA" if ok else ("SCEGLI %d CART%s" % [int(q["min"]), "A" if int(q["min"]) == 1 else "E"]), func(): _manda(scelte.duplicate()), "verde" if ok else "spento"])
	if l.is_empty():
		return
	var h: float = min(76.0, r.size.y / l.size() - 8)
	var y := r.end.y - l.size() * (h + 8)
	for i in l.size():
		var b: Array = l[i]
		if b[0] == "FINE DEL TURNO":
			rett["fine"] = Rect2(r.position.x, y, r.size.x, h)
		v.bottone(Rect2(r.position.x, y, r.size.x, h), b[0], "cmd%d%s" % [i, b[0]], b[1], b[2] if b[2] != "spento" else "", b[2] != "spento", 27)
		y += h + 8

func _solo_testo(q) -> Array:
	return q["opz"].filter(func(o): return not o.has("c") and not o.has("img") and not o.has("g"))

## carte da scegliere che non sono in mano, ruoli da guardare, elenchi lunghi
func _finestra(q) -> void:
	var W := v.size.x
	var im: Array = q["opz"].filter(func(o): return o.has("img"))
	var tt := _solo_testo(q)
	var r := Rect2(W / 2 - 700, 20, 1400, v.size.y - mano_h - 130)
	if q["tipo"] == "turno":
		return
	if q["tipo"] == "visto":
		_velo(r)
		var g: Dictionary = M.G(v.main.io)
		var h := r.size.y - 110
		var w := h * 420 / 653
		var c := r.get_center() + Vector2(0, 20)
		v.riga("Sei %s" % M._il_ruolo(g["ruolo"]), r.position.x, r.position.y + 46, r.size.x, 48, v.ORO, v.ft, 1)
		v.carta(Rect2(c.x - w - 20, c.y - h / 2, w, h), "r_" + g["ruolo"])
		v.carta(Rect2(c.x + 20, c.y - h / 2, w, h), "p_" + g["pers"])
		return
	if not im.is_empty():
		_velo(r)
		var n := im.size()
		var h: float = min(r.size.y - 90, 470.0)
		var w := h * 420 / 653
		var righe := 1
		if n * (w * .62) > r.size.x - 60:
			righe = 2
			h = (r.size.y - 100) / 2
			w = h * 420 / 653
		var per := int(ceil(n / float(righe)))
		var passo: float = min(w + 16, (r.size.x - 60 - w) / max(1, per - 1))
		for i in n:
			var o: Dictionary = im[i]
			var k: String = o["k"]
			var cr := int(i / float(per))
			var nr: int = min(per, n - cr * per)
			var x := W / 2 - (passo * (nr - 1) + w) / 2 + (i % per) * passo
			var rc := Rect2(x, r.position.y + 20 + cr * (h + 34), w, h)
			var su := v.zona(rc, "sc" + k, func(): _tocca_k(q, k))
			if k in scelte:
				v.scatola(rc.grow(9), v.ROSSO, v.ROSSO, 0, 18)
			elif su:
				v.scatola(rc.grow(6), v.ORO, v.ORO, 0, 16)
			v.carta(rc, o["img"])
			v.riga(o["t"], x - 6, rc.end.y + 18, w + 12, 22, v.CREMA, v.fb, 1)
	elif tt.size() > 4:
		_velo(r)
		var nc := 5
		var bw := (r.size.x - 60) / nc
		var bh: float = min(70.0, (r.size.y - 40) / ceil(tt.size() / float(nc)))
		for i in tt.size():
			var k: String = tt[i]["k"]
			v.bottone(Rect2(r.position.x + 30 + (i % nc) * bw, r.position.y + 20 + int(i / float(nc)) * bh, bw - 10, bh - 10), tt[i]["t"], "tt" + k, func(): _manda([k]), "", true, 25)
	elif q["img"] != "" and q["tipo"] != "eccesso":
		# la carta che ha causato la domanda
		var h: float = min(C.size.y - 40, 330.0)
		v.carta(Rect2(C.get_center().x - h * 420 / 653 / 2, C.get_center().y - h / 2 - 6, h * 420 / 653, h), q["img"])

func _tocca_k(q, k: String) -> void:
	if k in scelte:
		scelte.erase(k)
	elif int(q["max"]) == 1:
		scelte = [k]
	elif scelte.size() < int(q["max"]):
		scelte.append(k)

func _velo(r: Rect2) -> void:
	v.zona(r, "", Callable())
	v.scatola(r, Color(.08, .03, .01, .93), v.ORO, 4, 18, 24)

# ------------------------------------------------------------------ finestre
func _conferma_uscita() -> void:
	v.blocca()
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0, 0, 0, .6))
	var r := Rect2(v.size / 2 - Vector2(400, 170), Vector2(800, 340))
	v.pergamena(r)
	v.riga("Torni al menu?", r.position.x, r.position.y + 70, 800, 50, v.INCH, v.ft, 1)
	v.testo("La partita resta salvata: la riprendi dal menu quando vuoi.", Rect2(r.position + Vector2(60, 115), Vector2(680, 80)), 29, v.INCH, v.fn, HORIZONTAL_ALIGNMENT_CENTER)
	v.bottone(Rect2(r.position + Vector2(50, 230), Vector2(340, 78)), "RESTO QUI", "resto", func(): esci = false, "verde")
	v.bottone(Rect2(r.position + Vector2(410, 230), Vector2(340, 78)), "AL MENU", "menu2", func(): esci = false; v.main.vai_menu(), "rosso")

func _menu_giocatore() -> void:
	v.blocca()
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0, 0, 0, .6))
	var r := Rect2(v.size / 2 - Vector2(420, 170), Vector2(840, 340))
	var g: Dictionary = M.G(menu_p)
	v.pergamena(r)
	v.riga(g["nome"], r.position.x, r.position.y + 70, 840, 50, v.INCH, v.ft, 1)
	v.testo("Lo muove il computer." if g["bot"] else "Se si è allontanato, il computer può giocare al posto suo finché non torna.", Rect2(r.position + Vector2(60, 115), Vector2(720, 80)), 29, v.INCH, v.fn, HORIZONTAL_ALIGNMENT_CENTER)
	v.bottone(Rect2(r.position + Vector2(50, 230), Vector2(340, 78)), "CHIUDI", "chm", func(): menu_p = -1, "")
	if g["slot"] >= 0:
		v.bottone(Rect2(r.position + Vector2(410, 230), Vector2(380, 78)), "RIDAI IL POSTO" if g["bot"] else "GIOCHI IL COMPUTER", "pcm", func(): v.main.scambia_bot(menu_p); menu_p = -1, "rosso", true, 28)

func _fine() -> void:
	v.blocca()
	var W := v.size.x
	var H := v.size.y
	var k: float = clamp(t * 2.5, .5, 1)
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(.05, .02, .01, .82 * k))
	var S: Dictionary = M.S
	v.logo(W / 2 - 640, 34, 160)
	v.riga(S["titolo_fine"], W / 2 - 400, 90, 960, 74, v.ORO, v.ft, 1, true)
	v.riga(S["motivo"], W / 2 - 400, 156, 960, 30, v.CREMA, v.fn, 1)
	var n: int = S["n"]
	var gap := 18.0
	var cw: float = min(250.0, (W - 60) / n - gap)
	var ch := cw * v.T(img_ruolo(0)).get_height() / v.T(img_ruolo(0)).get_width()
	var x := W / 2 - (n * (cw + gap) - gap) / 2
	var y: float = 240.0 + max(0.0, (H - 1080) / 3)
	for i in n:
		var p: int = S["ordine"][i]
		var g: Dictionary = M.G(p)
		var r := Rect2(x + i * (cw + gap), y, cw, ch)
		var vv: bool = p in S["vincono"]
		if vv:
			v.scatola(r.grow(10), v.ORO, v.ORO, 0, 18, 24)
		v.carta(r, img_ruolo(p), Color.WHITE if vv else Color(.62, .58, .55))
		v.draw_texture_rect(v.T(img_viso(p)), Rect2(r.position.x + cw / 2 - 48, r.end.y - 40, 96, 96), false)
		v.riga(g["nome"], r.position.x - 6, r.end.y + 78, cw + 12, 31, v.ORO if vv else v.CREMA, v.ft, 1)
		v.riga(nome_pers(p), r.position.x - 6, r.end.y + 108, cw + 12, 21, Color(v.CREMA, .8), v.fb, 1)
		var st: Dictionary = S["stat"][p]
		v.riga("Danni %d, eliminati %d" % [st["danni"], st["uccisi"]], r.position.x - 6, r.end.y + 136, cw + 12, 20, Color(v.CREMA, .7), v.fn, 1)
	v.bottone(Rect2(W / 2 - 620, H - 130, 390, 90), "RIVINCITA", "riv", v.main.rivincita, "rosso", true, 40)
	v.bottone(Rect2(W / 2 - 195, H - 130, 390, 90), "ALLA SALA", "cam", v.main.torna_sala, "", true, 34)
	v.bottone(Rect2(W / 2 + 230, H - 130, 390, 90), "MENU", "men", v.main.vai_menu, "", true, 40)
