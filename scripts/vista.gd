class_name Vista
extends Control
## Disegno a mano libera di tutte le schermate: niente contenitori, ogni riquadro ha la sua misura.
## Ogni zona toccabile si registra mentre viene disegnata (zona); al tocco vale l'ultima disegnata.

const CREMA := Color("f4e6c8")
const INCH := Color("24150b")
const ROSSO := Color("b8281c")
const ORO := Color("e6b04a")
const LEGNO := Color("3b2012")
const LEGNO2 := Color("5a3219")
const VERDE := Color("4d7a35")

var main
var ft: Font
var fn: Font
var fb: Font
var tex := {}
var zone := []             # [rect, azione, id]
var sopra := ""            # id della zona sotto il mouse
var premuto := Vector2(-1, -1)
var tempo := 0.0
var _ultimo := 0.0
var tavolo: Tavolo
var tav_carte: Tavolo
var tav_dadi: Tavolo
var pagina := 0
var cap := 0
var esp_carte := "base"
var zoom_img := ""         # carta ingrandita
var zoom_txt := ""
var regole: Array:
	get: return regole_dadi if dadi() else regole_carte
var regole_carte := []
var regole_dadi := []
var _imp := {}             # impaginazione del regolamento

func _ready() -> void:
	ft = load("res://assets/font/Rye-Regular.ttf")
	fn = load("res://assets/font/ZillaSlab-SemiBold.ttf")
	fb = load("res://assets/font/ZillaSlab-Bold.ttf")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	tav_carte = Tavolo.new(self)
	tav_dadi = TavoloDadi.new(self)
	tavolo = tav_carte
	regole_dadi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/regolamento_dadi.json"))
	regole_carte = JSON.parse_string(FileAccess.get_file_as_string("res://dati/regolamento.json"))
	resized.connect(func(): _imp.clear(); queue_redraw())

func _process(d: float) -> void:
	tempo += d
	if main.modo == "tavolo":
		tavolo.passa(d)
	if (main.modo == "tavolo" and tavolo.vivo()) or tempo - _ultimo > .12:
		_ultimo = tempo
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var s := _sotto(e.position)
		if s != sopra:
			sopra = s
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if s != "" else Control.CURSOR_ARROW
			queue_redraw()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			premuto = e.position
		elif premuto.x >= 0:
			var p0 := premuto
			premuto = Vector2(-1, -1)
			if p0.distance_to(e.position) < 40:
				for i in range(zone.size() - 1, -1, -1):
					if zone[i][0].has_point(e.position):
						if zone[i][1] is Callable and zone[i][1].is_valid():
							zone[i][1].call()
						queue_redraw()
						return

func _sotto(p: Vector2) -> String:
	for i in range(zone.size() - 1, -1, -1):
		if zone[i][0].has_point(p):
			return zone[i][2]
	return ""

# ------------------------------------------------------------------ attrezzi per disegnare
func T(n: String) -> Texture2D:
	if not tex.has(n):
		var p := "res://assets/carte/%s.webp" % n
		if not ResourceLoader.exists(p):
			p = "res://assets/img/%s.webp" % n
		tex[n] = load(p) if ResourceLoader.exists(p) else null
	return tex[n]

func zona(r: Rect2, id: String, f: Callable) -> bool:
	zone.append([r, f, id])
	return sopra == id

func blocca() -> void:          # quello che sta sotto non si tocca piu'
	zone.append([Rect2(Vector2.ZERO, size), Callable(), ""])

func larg(t: String, f: Font, c: int) -> float:
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x

## una riga: si rimpicciolisce finche' ci sta. a: 0 sinistra, 1 centro, 2 destra. y e' il centro della riga
func riga(t: String, x: float, y: float, w: float, c: int, col := CREMA, f: Font = null, a := 0, ombra := false) -> float:
	if f == null:
		f = fn
	while c > 10 and larg(t, f, c) > w:
		c -= 1
	var l := larg(t, f, c)
	var px := x + (0.0 if a == 0 else ((w - l) / 2 if a == 1 else w - l))
	var by := y + (f.get_ascent(c) - f.get_descent(c)) / 2
	if ombra:
		draw_string(f, Vector2(px + 2, by + 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, c, Color(0, 0, 0, .65 * col.a))
	draw_string(f, Vector2(px, by), t, HORIZONTAL_ALIGNMENT_LEFT, -1, c, col)
	return l

func alt(t: String, w: float, c: int, f: Font = null) -> float:
	return (f if f else fn).get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, c).y

## un testo a capo dentro r: rimpicciolisce finche' ci sta. Ritorna l'altezza usata
func testo(t: String, r: Rect2, c: int, col := CREMA, f: Font = null, a := HORIZONTAL_ALIGNMENT_LEFT, centro_v := false) -> float:
	if f == null:
		f = fn
	while c > 11 and f.get_multiline_string_size(t, a, r.size.x, c).y > r.size.y:
		c -= 1
	var h := f.get_multiline_string_size(t, a, r.size.x, c).y
	var y := r.position.y + ((r.size.y - h) / 2 if centro_v else 0.0)
	draw_multiline_string(f, Vector2(r.position.x, y + f.get_ascent(c)), t, a, r.size.x, c, -1, col)
	return h

func scatola(r: Rect2, sfondo: Color, bordo := Color.TRANSPARENT, sp := 0, raggio := 12, ombra := 0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = sfondo
	s.set_corner_radius_all(raggio)
	s.set_border_width_all(sp)
	s.border_color = bordo
	s.shadow_size = ombra
	s.shadow_color = Color(0, 0, 0, .45)
	s.anti_aliasing = true
	draw_style_box(s, r)

func pergamena(r: Rect2, tinta := Color(1, 1, 1), ombra := 14) -> void:
	scatola(r.grow(3), INCH, Color(0, 0, 0, 0), 0, 10, ombra)
	var t := T("pergamena")
	var k: float = min(1.0, r.size.x / 1100.0)
	var sr := Rect2(0, 0, 1100 * k, min(475, 1100 * k * r.size.y / r.size.x))
	draw_texture_rect_region(t, r, sr, tinta)
	draw_rect(r.grow(-6), Color(.35, .2, .1, .55), false, 2)

func legno(r: Rect2, chiaro := false, bordo := Color("8a5a2b"), ombra := 10) -> void:
	scatola(r, LEGNO2 if chiaro else LEGNO, bordo, 3, 10, ombra)

func bottone(r: Rect2, t: String, id: String, f: Callable, stile := "", attivo := true, corpo := 34) -> void:
	var su := attivo and zona(r, id, f)
	var col := {"": LEGNO2, "rosso": ROSSO, "verde": VERDE, "chiaro": Color("caa56c")}[stile] as Color
	if su:
		col = col.lightened(.14)
	if not attivo:
		col = Color("4a4038")
	scatola(r, col, ORO if attivo else Color("6b6058"), 3, 10, 8)
	for x in [r.position.x + 12, r.end.x - 12]:       # chiodi
		draw_circle(Vector2(x, r.position.y + r.size.y / 2), 3.5, Color(0, 0, 0, .4), true, -1, true)
	riga(t, r.position.x + 22, r.position.y + r.size.y / 2, r.size.x - 44, corpo, (CREMA if stile != "chiaro" else INCH) if attivo else Color("a89c8c"), ft, 1, stile != "chiaro" and attivo)

func carta(r: Rect2, img: String, tinta := Color.WHITE, ombra := true, rot := 0.0) -> void:
	var t := T(img)
	if t == null:
		scatola(r, CREMA, INCH, 2)
		return
	if rot != 0.0:
		draw_set_transform(r.get_center(), rot, Vector2.ONE)
		r = Rect2(-r.size / 2, r.size)
	if ombra:
		scatola(r.grow(-2), Color(0, 0, 0, .3 * tinta.a), Color.TRANSPARENT, 0, int(r.size.x * .06), int(max(3, r.size.x * .045)))
	draw_texture_rect(t, r, false, tinta)
	if rot != 0.0:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func fondo(n: String, scuro := 0.0) -> void:
	var t := T(n)
	var s := t.get_size()
	var k: float = max(size.x / s.x, size.y / s.y)
	draw_texture_rect(t, Rect2((size - s * k) / 2, s * k), false)
	if scuro > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(.07, .03, .01, scuro))

func dadi() -> bool:
	return main.gioco == "dadi"

## i due giochi della scatola: quello scelto e' acceso
func scelta_gioco(r: Rect2) -> void:
	scatola(r.grow(5), Color(.1, .04, .02, .8), ORO, 2, 12, 8)
	var w := (r.size.x - 8) / 2
	for i in 2:
		var g: String = ["carte", "dadi"][i]
		var q := Rect2(r.position.x + i * (w + 8), r.position.y, w, r.size.y)
		var si: bool = main.gioco == g
		var su := zona(q, "gioco" + g, func(): main.cambia_gioco(g))
		scatola(q, Color("caa56c") if si else (LEGNO2 if su else LEGNO), Color.TRANSPARENT, 0, 9)
		var t := T("d_gioco" if i == 0 else "y_gatling")
		var h := r.size.y - 12
		var iw := h * t.get_width() / t.get_height()
		draw_texture_rect(t, Rect2(q.position + Vector2(14, 6), Vector2(iw, h)), false, Color(1, 1, 1, 1.0 if si else .55))
		riga(["GIOCO DI CARTE", "GIOCO DI DADI"][i], q.position.x + 24 + iw, q.get_center().y, w - iw - 36, 28, INCH if si else Color(CREMA, .75), ft, 1)

func logo(cx: float, y: float, h: float) -> void:
	var t := T("logo_dadi" if dadi() else "logo")
	var w := h * t.get_width() / t.get_height()
	draw_texture_rect(t, Rect2(cx - w / 2, y, w, h), false)

func ingrandisci(img: String, txt := "") -> void:
	zoom_img = img
	zoom_txt = txt

# ------------------------------------------------------------------ schermate
func _draw() -> void:
	zone.clear()
	match main.modo:
		"menu":
			_menu()
		"sala":
			_sala()
		"tavolo":
			tavolo.disegna()
		"regole":
			_regole()
		"carte":
			_carte()
	if zoom_img != "":
		_zoom()

func _zoom() -> void:
	blocca()
	zone[-1][1] = func(): zoom_img = ""
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .72))
	var h: float = min(size.y * .86, 860)
	var tt := T(zoom_img)
	var w := h * tt.get_width() / tt.get_height()
	var wm := size.x - 740
	if zoom_img.begins_with("y_"):
		wm = 420
	if w > wm:
		h *= wm / w
		w = wm
	var d := descrizione(zoom_img)
	var x := (size.x - w - (620 if d != "" else 0)) / 2
	carta(Rect2(x, (size.y - h) / 2, w, h), zoom_img)
	if d != "":
		var r := Rect2(x + w + 40, size.y / 2 - 220, 580, 440)
		pergamena(r)
		riga(nome_img(zoom_img), r.position.x + 30, r.position.y + 54, 520, 44, INCH, ft)
		testo(d, Rect2(r.position + Vector2(30, 100), Vector2(520, 270)), 31, INCH)
		riga(zoom_txt if zoom_txt != "" else "Tocca per chiudere", r.position.x + 30, r.end.y - 34, 520, 22, Color(INCH, .65))

func nome_img(i: String) -> String:
	var k := i.substr(2)
	match i.substr(0, 2):
		"x_": return Dati.D["pers"][k]["n"]
		"q_": return Dati.D["ruoli"][k]["n"]
		"y_": return Dati.D["facce"][k]["n"]
		"p_": return Dati.J["pers"][k]["n"]
		"e_": return Dati.J["eventi"][k]["n"]
		"g_": return Dati.J["equip"][k]["n"]
		"r_": return Dati.J["ruoli"][k]["n"]
		"s_": return Dati.J["staz"][k]["n"]
		"o_": return Dati.J["loco"][k]["n"]
		"i_": return Dati.J["imp"][k]["n"]
		"l_": return Dati.J["pers"][k]["n"] + ", la Leggenda"
		"d_": return ""
	return Dati.nome(Dati.tipo(int(i.substr(1))))

func descrizione(i: String) -> String:
	var k := i.substr(2)
	match i.substr(0, 2):
		"x_": return Dati.D["pers"][k]["d"] + "\n\n" + Dati.D["pers"][k]["nota"]
		"q_": return Dati.D["ruoli"][k]["d"]
		"y_": return Dati.D["facce"][k]["d"]
		"p_": return Dati.J["pers"][k]["d"] + "\n\nPunti vita: %d" % int(Dati.J["pers"][k]["v"])
		"e_": return Dati.J["eventi"][k]["d"]
		"g_": return Dati.J["equip"][k]["d"] + "\n\nCosto: %d pepite" % int(Dati.J["equip"][k]["c"])
		"r_": return Dati.J["ruoli"][k]["d"]
		"s_": return "Per prendere il Vagone che si trova qui: " + Dati.J["staz"][k]["d"].substr(0, 1).to_lower() + Dati.J["staz"][k]["d"].substr(1)
		"o_": return Dati.J["loco"][k]["d"]
		"i_": return "Impresa. " + Dati.J["imp"][k]["d"]
		"l_": return Dati.J["leg"][k]
		"d_": return ""
	var t := Dati.tipo(int(i.substr(1)))
	return Dati.J["tipi"][t]["d"] + {"m": "", "b": "\n\nCarta blu: resta in gioco davanti a te.", "v": "\n\nCarta verde: resta in gioco e si usa a partire dal turno seguente.", "a": "\n\nCarta arancione: resta in gioco con 3 cariche. Quando finiscono si scarta."}[Dati.bordo(t)] if not t.begins_with("v") or Dati.MAZZO[int(i.substr(1))][3] != "vagoni" else Dati.J["tipi"][t]["d"] + "\n\nVagone: vale come carta blu, ma non va mai in mano."

func _menu() -> void:
	fondo("deserto", .12)
	var W := size.x
	var H := size.y
	var cx := W * .5
	logo(cx, H * .03, H * .315)
	scelta_gioco(Rect2(cx - 320, H * .365, 640, 58))
	var bw := 640.0
	var bh := 92.0
	var y := H * .445
	var v := [["GIOCA DA SOLO", "solo", main.vai_solo, "rosso"], ["TV E TELEFONI, ONLINE", "tv", main.vai_tv, "rosso"], ["IMPARA A GIOCARE", "tut", main.vai_tutorial, "verde"]]
	if not main.salvato.is_empty():
		v.push_front(["RIPRENDI LA PARTITA", "rip", main.riprendi, "chiaro"])
	for q in v:
		bottone(Rect2(cx - bw / 2, y, bw, bh), q[0], q[1], q[2], q[3], true, 40)
		y += bh + 18
	var w2 := (bw - 18) / 2
	bottone(Rect2(cx - bw / 2, y, w2, 74), "REGOLAMENTO", "reg", func(): main.vai("regole"), "", true, 30)
	bottone(Rect2(cx + 9, y, w2, 74), "PERSONAGGI E DADI" if dadi() else "LE CARTE", "car", func(): main.vai("carte"), "", true, 30)
	_angolo()
	riga("Gioco di Michael Palm e Lukas Zach, dV Giochi. Versione digitale per uso privato." if dadi() else "Gioco di Emiliano Sciarra, dV Giochi. Versione digitale per uso privato.", 40, H - 30, 900, 22, Color(CREMA, .7))
	if main.errore != "":
		riga("Online non disponibile: si può giocare da soli.", W - 940, H - 30, 900, 22, ORO, fn, 2)

func _angolo() -> void:
	var W := size.x
	bottone(Rect2(W - 250, 24, 226, 56), "SCHERMO INTERO", "fs", func(): main.rete.schermo_intero(), "", true, 20)
	bottone(Rect2(W - 420, 24, 158, 56), "SUONI NO" if main.muto else "SUONI SÌ", "mu", main.cambia_suoni, "", true, 20)

func _sala() -> void:
	fondo("deserto", .42)
	var W := size.x
	var H := size.y
	logo(150, 14, 120)
	riga("La sala del saloon" if main.tv else "Partita contro il computer", 290, 74, W - 1200, 54, CREMA, ft, 0, true)
	scelta_gioco(Rect2(W - 880, 36, 620, 60))
	bottone(Rect2(W - 230, 34, 200, 64), "INDIETRO", "ind", main.vai_menu, "", true, 26)
	var y := 150.0
	var h := H - y - 30
	var lx := 40.0
	var lw := W * .44
	pergamena(Rect2(lx, y, lw, h))
	var x := lx + 36
	var yy := y + 30
	if main.tv:
		var q := 300.0
		if main.qr != "":
			_qr(Rect2(x, yy, q, q))
		else:
			scatola(Rect2(x, yy, q, q), Color.WHITE)
			testo("Collegamento in corso..." if main.errore == "" else "Rete non disponibile", Rect2(x + 20, yy + 20, q - 40, q - 40), 28, INCH, fn, HORIZONTAL_ALIGNMENT_CENTER, true)
		var tx := x + q + 30
		var tw := lw - q - 100
		testo("Inquadra il codice con il telefono, scrivi il tuo nome e sei al tavolo.", Rect2(tx, yy, tw, 110), 29, INCH)
		riga("Codice stanza", tx, yy + 134, tw, 24, Color(INCH, .7))
		riga(main.rete.codice, tx, yy + 186, tw, 78, ROSSO, ft)
		testo("Chi è lontano apre lo stesso indirizzo dal telefono o dal computer.", Rect2(tx, yy + 232, tw, 72), 23, Color(INCH, .8))
		yy += q + 24
	var gg: Array = main.giocatori()
	riga("Giocatori: %d" % gg.size(), x, yy + 18, 300, 36, INCH, ft)
	bottone(Rect2(lx + lw - 330, yy - 8, 60, 54), "-", "bm", func(): main.cambia_bot(-1), "", main.bot > 0, 36)
	riga("Computer: %d" % main.bot, lx + lw - 266, yy + 19, 160, 27, INCH, fb, 1)
	bottone(Rect2(lx + lw - 98, yy - 8, 60, 54), "+", "bp", func(): main.cambia_bot(1), "", gg.size() < 8, 36)
	yy += 62
	var cw := (lw - 72 - 16) / 2
	var ch: float = min(66, (y + h - yy - (100 if main.tv else 20)) / 4 - 8)
	for i in 8:
		var r := Rect2(x + (i % 2) * (cw + 16), yy + int(i / 2.0) * (ch + 8), cw, ch)
		if i < gg.size():
			scatola(r, Color(.98, .93, .8, .75), INCH, 2, 8)
			riga(gg[i]["nome"], r.position.x + 16, r.get_center().y, cw - 150, 30, INCH, fb)
			riga("computer" if gg[i]["bot"] else ("qui" if gg[i]["slot"] == -2 else "telefono"), r.end.x - 130, r.get_center().y, 114, 21, Color(INCH, .65), fn, 2)
		else:
			scatola(r, Color(0, 0, 0, .05), Color(INCH, .3), 2, 8)
			riga("posto libero", r.position.x + 16, r.get_center().y, cw - 32, 24, Color(INCH, .4))
	if main.tv:
		_spunta(Rect2(x, y + h - 78, lw - 72, 54), "Gioco anche da questo schermo (il ruolo si vede qui)" if dadi() else "Gioco anche da questo schermo (la mano si vede qui)", main.qui, "qui", main.cambia_qui)
	# a destra le espansioni
	var rx := lx + lw + 30
	var rw := W - rx - 40
	pergamena(Rect2(rx, y, rw, h))
	if dadi():
		_sala_dadi(Rect2(rx, y, rw, h), gg.size())
		return
	riga("Con quali carte si gioca?", rx + 36, y + 48, rw - 72, 40, INCH, ft)
	riga("Il gioco base c'è sempre. Per la prima partita basta quello.", rx + 36, y + 90, rw - 72, 24, Color(INCH, .75))
	var ey := y + 118
	var bh := 104.0
	var rr := ceili(Dati.ESPANSIONI.size() / 2.0)
	var eh: float = min(104.0, (h - 118 - bh - 100) / rr)
	var ew := (rw - 60 - 12) / 2
	var ii := 0
	var info := {"dodge": ["p_belle", "40 carte e 15 personaggi: carte verdi, 3 e 8 giocatori"], "noon": ["e_mezzogiorno", "Un evento nuovo a ogni giro dello Sceriffo"], "pugno": ["e_pugnodicarte", "Altri 15 eventi, ancora più cattivi"],
		"wws": ["e_wildwest", "Eventi dalle Diligenze e 8 personaggi"], "gold": ["g_setaccio", "Pepite, equipaggiamenti e 8 personaggi"], "valle": ["f_flower", "16 carte e 8 personaggi"], "promo": ["f_johnny", "5 personaggi e 2 eventi speciali"],
		"armed": ["f_ringo", "28 carte, 8 personaggi e le cariche"], "rapina": ["o_ironhorse", "Un treno da assaltare, 16 carte"], "leggende": ["f_l_bart", "Imprese e personaggi leggendari"], "ombre": ["r_ombra_f", "Gli eliminati tornano nel loro turno"]}
	for e in Dati.ESPANSIONI:
		var r := Rect2(rx + 30 + (ii % 2) * (ew + 12), ey + int(ii / 2.0) * eh, ew, eh - 8)
		ii += 1
		var si: bool = e in main.esp
		var su := zona(r, "x" + e, func(): main.cambia_esp(e))
		scatola(r, Color(.98, .9, .7, .95) if si else Color(0, 0, 0, .1 if su else .05), ROSSO if si else Color(INCH, .35), 4 if si else 2, 8)
		var im: String = info[e][0]
		var t := T(im)
		var qh := r.size.y - 12
		if im.begins_with("f_"):
			draw_texture_rect(t, Rect2(r.position + Vector2(10, 6), Vector2(qh, qh)), false)
		else:
			draw_texture_rect_region(t, Rect2(r.position + Vector2(10, 6), Vector2(qh, qh)), Rect2(70, 155, 280, 280) if e != "rapina" else Rect2(70, 330, 230, 230))
		riga(Dati.NOMI_ESP[e], r.position.x + qh + 22, r.position.y + r.size.y * .34, ew - qh - 62, 27, INCH, ft)
		testo(info[e][1], Rect2(r.position.x + qh + 22, r.position.y + r.size.y * .52, ew - qh - 36, r.size.y * .46), 20, Color(INCH, .85))
		var qq := Rect2(r.end.x - 34, r.position.y + 10, 22, 22)
		scatola(qq, CREMA, INCH, 2, 4)
		if si:
			scatola(qq.grow(-5), ROSSO, ROSSO, 0, 2)
	ey += rr * eh
	_spunta(Rect2(rx + 30, ey + 4, (rw - 76) / 2, 54), "Scelta fra 2 personaggi", main.due, "due", main.cambia_due)
	_spunta(Rect2(rx + 46 + (rw - 76) / 2, ey + 4, (rw - 76) / 2, 54), "Ritmo: " + ["calmo", "normale", "veloce"][main.ritmo], true, "rit", main.cambia_ritmo, false)
	var n := gg.size()
	bottone(Rect2(rx + 30, y + h - bh - 8, rw - 60, 84), "SI COMINCIA!" if n >= 3 else "Servono almeno 3 giocatori", "via", main.inizia, "rosso", n >= 3 and n <= 8, 42)

func _sala_dadi(r: Rect2, n: int) -> void:
	var x := r.position.x + 36
	var w := r.size.x - 72
	riga("Cinque dadi, sei facce", x, r.position.y + 48, w, 40, INCH, ft)
	riga("Tira fino a tre volte, tieni quello che ti serve, applica tutto.", x, r.position.y + 90, w, 25, Color(INCH, .75))
	var y0 := r.position.y + 122
	var hh := (r.size.y - 122 - 178) / 6
	var i := 0
	for f in ["freccia", "dinamite", "1", "2", "birra", "gatling"]:
		var q := Rect2(x - 6, y0 + i * hh, w + 12, hh - 8)
		scatola(q, Color(.98, .93, .8, .6), Color(INCH, .3), 2, 8)
		var l := q.size.y - 12
		draw_texture_rect(T("y_" + f), Rect2(q.position + Vector2(10, 6), Vector2(l, l)), false)
		riga(Dati.D["facce"][f]["n"], q.position.x + l + 28, q.get_center().y, 150, 30, ROSSO, ft)
		testo(Dati.D["facce"][f]["d"], Rect2(q.position.x + l + 190, q.position.y + 4, q.size.x - l - 206, q.size.y - 8), 24, INCH, fn, HORIZONTAL_ALIGNMENT_LEFT, true)
		i += 1
	var y1 := r.end.y - 166
	_spunta(Rect2(x - 6, y1, (w - 4) / 2, 54), "Scelta fra 2 personaggi", main.due, "due", main.cambia_due)
	_spunta(Rect2(x + 10 + (w - 4) / 2, y1, (w - 4) / 2, 54), "Ritmo: " + ["calmo", "normale", "veloce"][main.ritmo], true, "rit", main.cambia_ritmo, false)
	bottone(Rect2(x - 6, r.end.y - 98, w + 12, 84), "SI COMINCIA!" if n >= 3 else "Servono almeno 3 giocatori", "via", main.inizia, "rosso", n >= 3 and n <= 8, 42)

## misura di un'immagine del regolamento
func _mis(n: String, cw: float) -> Vector2:
	match n.substr(0, 2):
		"x_": return Vector2((cw - 28) / 3, (cw - 28) / 3 * 603 / 840)
		"y_": return Vector2((cw - 70) / 6, (cw - 70) / 6)
		"q_": return Vector2((cw - 42) / 4, (cw - 42) / 4 * 775 / 560)
	return Vector2(158, 246)

func _spunta(r: Rect2, t: String, si: bool, id: String, f: Callable, quadro := true) -> void:
	var su := zona(r, id, f)
	scatola(r, Color(.98, .9, .7, .8) if su else Color(.98, .93, .8, .5), Color(INCH, .5), 2, 8)
	var x := r.position.x + 14
	if quadro:
		var q := Rect2(x, r.get_center().y - 14, 28, 28)
		scatola(q, CREMA, INCH, 3, 4)
		if si:
			scatola(q.grow(-7), ROSSO, ROSSO, 0, 2)
		x += 42
	riga(t, x, r.get_center().y, r.end.x - x - 10, 25, INCH, fb)

func _qr(r: Rect2) -> void:
	draw_rect(r, Color.WHITE)
	var n := int(sqrt(main.qr.length()))
	var q := r.size.x / (n + 4)
	for y in n:
		for x in n:
			if main.qr[y * n + x] == "1":
				draw_rect(Rect2(r.position + Vector2((x + 2) * q, (y + 2) * q), Vector2(q + .6, q + .6)), Color.BLACK)

# ------------------------------------------------------------------ regolamento
func _regole() -> void:
	fondo("tavolo", .1)
	var W := size.x
	var H := size.y
	logo(120, 14, 104)
	riga("Regolamento", 250 if dadi() else 240, 66, 700, 58, CREMA, ft, 0, true)
	bottone(Rect2(W - 230, 34, 200, 64), "CHIUDI", "ind", main.chiudi_libro, "", true, 26)
	var lx := 30.0
	var lw := 400.0
	var y := 130.0
	var ch: float = min(64.0, (H - y - 24) / regole.size())
	cap = min(cap, regole.size() - 1)
	for i in regole.size():
		var r := Rect2(lx, y + i * ch, lw, ch - 6)
		var su := zona(r, "cap%d" % i, func(): cap = i; pagina = 0)
		scatola(r, ROSSO if i == cap else (LEGNO2 if su else LEGNO), ORO if i == cap else Color("7a5028"), 2, 8)
		riga(regole[i]["t"], r.position.x + 16, r.get_center().y, lw - 28, 26, CREMA, fb)
	var p := Rect2(lx + lw + 24, y, W - lx - lw - 54, H - y - 24)
	pergamena(p)
	var cw := (p.size.x - 120) / 2
	var hh := p.size.y - 190
	if not _imp.has(main.gioco + str(cap)):
		_imp[main.gioco + str(cap)] = _impagina(regole[cap], cw, hh)
	var pp: Array = _imp[main.gioco + str(cap)]
	pagina = clamp(pagina, 0, pp.size() - 1)
	riga(regole[cap]["t"], p.position.x + 40, p.position.y + 54, p.size.x - 80, 48, ROSSO, ft)
	for b in pp[pagina]:
		var ox: float = p.position.x + 40 + b["col"] * (cw + 40)
		var oy: float = p.position.y + 100 + b["y"]
		match b["k"]:
			"h":
				riga(b["t"], ox, oy + 20, cw, 32, INCH, ft)
			"p":
				draw_multiline_string(fn, Vector2(ox, oy + fn.get_ascent(27)), b["t"], HORIZONTAL_ALIGNMENT_LEFT, cw, 27, -1, INCH)
			"l":
				draw_circle(Vector2(ox + 9, oy + 17), 5.5, ROSSO, true, -1, true)
				draw_multiline_string(fn, Vector2(ox + 28, oy + fn.get_ascent(27)), b["t"], HORIZONTAL_ALIGNMENT_LEFT, cw - 28, 27, -1, INCH)
			"c":
				for i in b["c"].size():
					var n: String = b["c"][i]
					var mm := _mis(n, cw)
					var r := Rect2(Vector2(ox + i * (mm.x + 14), oy), mm)
					zona(r, "k%s%d" % [n, b["y"]], func(): ingrandisci(n))
					carta(r, n)
	if pp.size() > 1:
		var by := p.end.y - 76
		bottone(Rect2(p.end.x - 620, by, 190, 56), "PRIMA", "pp", func(): pagina -= 1, "", pagina > 0, 24)
		riga("Pagina %d di %d" % [pagina + 1, pp.size()], p.end.x - 420, by + 28, 180, 25, INCH, fb, 1)
		bottone(Rect2(p.end.x - 230, by, 190, 56), "DOPO", "pd", func(): pagina += 1, "", pagina < pp.size() - 1, 24)

## distribuisce i blocchi di un capitolo su due colonne e su quante pagine servono
func _impagina(c: Dictionary, cw: float, hh: float) -> Array:
	var pp := [[]]
	var col := 0
	var y := 0.0
	var bl: Array = c["b"]
	for i in bl.size():
		var b: Dictionary = bl[i].duplicate()
		var h := 0.0
		if b.has("h"):
			b["k"] = "h"
			b["t"] = b["h"]
			h = 50
		elif b.has("l"):
			b["k"] = "l"
			b["t"] = b["l"]
			h = alt(b["t"], cw - 28, 27) + 8
		elif b.has("c"):
			b["k"] = "c"
			h = _mis(b["c"][0], cw).y + 16
		else:
			b["k"] = "p"
			b["t"] = b["p"]
			h = alt(b["t"], cw, 27) + 14
		var serve := h
		if b["k"] == "h" and i + 1 < bl.size():      # un titolo non resta mai da solo in fondo
			var dopo: Dictionary = bl[i + 1]
			serve += _mis(dopo["c"][0], cw).y + 16 if dopo.has("c") else max(110.0, alt(dopo.get("p", dopo.get("l", dopo.get("h", ""))), cw, 27) + 14)
		if y + serve > hh and y > 0:
			col += 1
			y = 0
			if col > 1:
				col = 0
				pp.append([])
		b["col"] = col
		b["y"] = y
		pp[-1].append(b)
		y += h
	return pp

# ------------------------------------------------------------------ le carte
func _elenco_carte() -> Array:
	var l := []
	var visti := {}
	if esp_carte in ["base", "dodge", "valle", "armed", "rapina"]:
		for i in Dati.MAZZO.size():
			var t := Dati.tipo(i)
			if (Dati.MAZZO[i][3] == esp_carte or (esp_carte == "rapina" and Dati.MAZZO[i][3] == "vagoni")) and not visti.has(t):
				visti[t] = true
				l.append(Dati.img(i))
	for k in Dati.J["pers"]:
		if Dati.J["pers"][k]["e"] == esp_carte:
			l.append("p_" + k)
	for k in Dati.J["eventi"]:
		var promo: bool = k in ["manette", "identita"]
		if (Dati.J["eventi"][k]["m"] == esp_carte and not promo) or (promo and esp_carte == "promo"):
			l.append("e_" + k)
	if esp_carte == "gold":
		for k in Dati.J["equip"]:
			l.append("g_" + k)
	if esp_carte == "rapina":
		for k in Dati.J["staz"]:
			l.append("s_" + k)
		l.append_array(["o_ironhorse", "o_leland"])
	if esp_carte == "leggende":
		for k in Dati.J["leg"]:
			l.append("l_" + k)
		for k in Dati.J["imp"]:
			l.append("i_" + k)
	if esp_carte == "ombre":
		l = ["r_ombra_v", "r_ombra_f"]
	if esp_carte == "base":
		for k in ["sceriffo", "vice", "fuorilegge", "rinnegato"]:
			l.append("r_" + k)
	return l

func _carte_dadi() -> void:
	fondo("tavolo")
	var W := size.x
	var H := size.y
	logo(140, 10, 112)
	riga("Personaggi e dadi", 270, 66, 800, 58, CREMA, ft, 0, true)
	bottone(Rect2(W - 230, 34, 200, 64), "CHIUDI", "ind", main.chiudi_libro, "", true, 26)
	var y := 134.0
	var g := 14.0
	var ch: float = min((H - y - 56 - g * 3) / 4, ((W - 60 - g * 5) / 6) * 603 / 840)
	var cw := ch * 840 / 603
	var pp: Array = Dati.D["pers"].keys()
	var x0 := W / 2 - (6 * cw + 5 * g) / 2
	for i in pp.size():
		_figura(Rect2(x0 + (i % 6) * (cw + g), y + int(i / 6.0) * (ch + g), cw, ch), "x_" + pp[i])
	var rw := ch * 560 / 775
	var xx := x0 + 4 * (cw + g)
	var yy := y + 2 * (ch + g)
	var i := 0
	for k in ["sceriffo", "vice"]:
		_figura(Rect2(xx + cw / 2 - rw / 2 + i * (cw + g), yy, rw, ch), "q_" + k)
		i += 1
	yy += ch + g
	var ff := ["freccia", "dinamite", "1", "2", "birra", "gatling"]
	var l: float = min(ch * .86, 170.0)
	var tot := 2 * (rw + g) + 6 * (l + g) - g
	var x := W / 2 - tot / 2
	for k in ["fuorilegge", "rinnegato"]:
		_figura(Rect2(x, yy, rw, ch), "q_" + k)
		x += rw + g
	for f in ff:
		_figura(Rect2(x, yy + (ch - l) / 2, l, l), "y_" + f)
		x += l + g
	riga("Tocca una carta o un dado per ingrandirlo", 0, H - 26, W, 24, Color(CREMA, .75), fn, 1)

func _figura(r: Rect2, n: String) -> void:
	var su := zona(r, "z" + n, func(): ingrandisci(n))
	if su:
		r = r.grow(5)
	if n.begins_with("y_"):
		draw_texture_rect(T(n), r, false)
	else:
		carta(r, n)

func _carte() -> void:
	if dadi():
		_carte_dadi()
		return
	fondo("tavolo")
	var W := size.x
	var H := size.y
	logo(120, 14, 104)
	riga("Le carte", 240, 66, 500, 58, CREMA, ft, 0, true)
	bottone(Rect2(W - 230, 34, 200, 64), "CHIUDI", "ind", main.chiudi_libro, "", true, 26)
	var tt := ["base"] + Dati.ESPANSIONI
	var tw := (W - 60) / 6
	for i in tt.size():
		var e: String = tt[i]
		bottone(Rect2(30 + (i % 6) * tw, 126 + int(i / 6.0) * 56, tw - 10, 50), "Gioco base" if e == "base" else Dati.NOMI_ESP[e], "t" + e, func(): esp_carte = e; pagina = 0, "rosso" if e == esp_carte else "", true, 22)
	var l := _elenco_carte()
	var area := Rect2(30, 246, W - 60, H - 246 - 90)
	var righe := 2 if area.size.y < 1000 else 3
	var ch := area.size.y / righe - 12
	var cw := ch * 420 / 653
	var nc := int(area.size.x / (cw + 12))
	var per := nc * righe
	var np := int(ceil(l.size() / float(per)))
	pagina = clamp(pagina, 0, np - 1)
	var dx := (area.size.x - nc * (cw + 12)) / 2
	for i in per:
		var j := pagina * per + i
		if j >= l.size():
			break
		var n: String = l[j]
		var r := Rect2(area.position + Vector2(dx + (i % nc) * (cw + 12), int(i / float(nc)) * (ch + 12)), Vector2(cw, ch))
		var su := zona(r, "z" + n, func(): ingrandisci(n))
		carta(r.grow(5) if su else r, n)
	bottone(Rect2(W / 2 - 330, H - 76, 200, 58), "PRIMA", "pp", func(): pagina -= 1, "", pagina > 0, 24)
	riga("Pagina %d di %d" % [pagina + 1, np], W / 2 - 110, H - 47, 220, 28, CREMA, fb, 1)
	bottone(Rect2(W / 2 + 130, H - 76, 200, 58), "DOPO", "pd", func(): pagina += 1, "", pagina < np - 1, 24)
	riga("Tocca una carta per ingrandirla", 40, H - 47, 440, 24, Color(CREMA, .75))
