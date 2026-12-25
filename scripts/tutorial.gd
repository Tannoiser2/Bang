class_name Tutorial
extends RefCounted
## Partita guidata: quattro giocatori, carte e mazzo decisi prima. Si imparano ruoli, distanza, armi, colpi, Barile, Mancato!,
## Prigione, Cat Balou, Duello, ricompense, Indiani!, Gatling e Birra; poi la partita continua libera.

var main
var M: Motore
var passi := []
var i := 0
var libera := false        # la parte guidata e' finita
var scossa := 0.0
var copione := {}          # mosse dei tre avversari, turno per turno

func _init(m) -> void:
	main = m

func c(t: String, vs: String, salta := 0) -> int:
	for k in Dati.MAZZO.size():
		if Dati.MAZZO[k][0] == t and Dati.MAZZO[k][1] + Dati.MAZZO[k][2] == vs:
			if salta == 0:
				return k
			salta -= 1
	return -1

func prepara() -> Motore:
	Dati.prepara()
	var mani := [
		[c("bang", "6F"), c("mancato", "5P"), c("schofield", "JF"), c("birra", "6C"), c("catbalou", "KC")],
		[c("bang", "5F"), c("volcanic", "10F"), c("saloon", "5C")],
		[c("prigione", "JP"), c("mancato", "4P"), c("bang", "2Q"), c("catbalou", "9Q")],
		[c("indiani", "AQ"), c("gatling", "10C"), c("birra", "7C"), c("remington", "KF")]]
	var mazzo := [c("barile", "QP"), c("diligenza", "9P"), c("bang", "7F"), c("mustang", "8C"),
		c("emporio", "9F"), c("panico", "8Q"), c("bang", "9F"),
		c("bang", "3Q"), c("schofield", "KP"), c("bang", "4F"),
		c("duello", "QQ"), c("bang", "QC"), c("panico", "JC"), c("bang", "10Q"), c("mirino", "AP"),
		c("diligenza", "9P", 1), c("mancato", "6P"),
		c("bang", "5Q"), c("duello", "8F"), c("mancato", "7P"), c("schofield", "QF"),
		c("wellsfargo", "3C"), c("barile", "KP")]
	copione = {
		1: ["c%d" % c("volcanic", "10F"), "c%d>0" % c("bang", "5F"), "fine"],
		2: ["c%d>3" % c("prigione", "JP"), "fine", "c%d>3" % c("bang", "2Q"), "fine"],
		3: ["c%d" % c("indiani", "AQ"), "c%d" % c("gatling", "10C"), "fine"]}
	M = Motore.new()
	M.nuova([{"nome": "Straniero", "slot": -2}, {"nome": "Paco", "slot": -1, "bot": true}, {"nome": "Butch", "slot": -1, "bot": true}, {"nome": "Lizzie", "slot": -1, "bot": true}],
		{"esp": []}, 12345, {"ruoli": ["sceriffo", "fuorilegge", "rinnegato", "fuorilegge"], "pers": ["bart", "paul", "willy", "sid"], "mani": mani, "mazzo": mazzo, "salta_ruoli": true})
	_scrivi()
	return M

# ------------------------------------------------------------------ passi
func _tocca_a_me(giro: int) -> bool:
	return M.S["dom"][0] != null and M.S["dom"][0]["tipo"] == "turno" and M.S["giro"] == giro

func _chiede(tipo: String, tit := "") -> bool:
	var d = M.S["dom"][0]
	return d != null and d["tipo"] == tipo and (tit == "" or d["tit"] == tit)

func dico(quando: Callable, tit: String, t: String, luce := "") -> void:
	passi.append({"q": quando, "tit": tit, "t": t, "luce": luce, "ok": []})

func fai(quando: Callable, tit: String, t: String, luce: String, ok: Array) -> void:
	passi.append({"q": quando, "tit": tit, "t": t, "luce": luce, "ok": ok})

func _scrivi() -> void:
	var t1 := func(): return _tocca_a_me(1)
	var t2 := func(): return _tocca_a_me(2)
	var t3 := func(): return _tocca_a_me(3)
	dico(t1, "Benvenuto a Dodge City", "Questa è una partita guidata: ti dico io che cosa fare, passo dopo passo. Siete in quattro attorno al tavolo e tu sei in basso a sinistra.", "io")
	dico(t1, "Sei lo Sceriffo", "È l'unico ruolo che tutti conoscono. Devi eliminare i Fuorilegge e il Rinnegato. In quattro ci sono 2 Fuorilegge e 1 Rinnegato: qui sono tutti contro di te.", "io")
	dico(t1, "I punti vita", "I proiettili sono i tuoi punti vita. Bart Cassidy ne ha 4, ma lo Sceriffo ne ha sempre uno in più: 5. Sono anche il numero di carte che puoi tenere in mano a fine turno.", "io")
	dico(t1, "Gli avversari", "Di loro vedi il personaggio, i punti vita, quante carte hanno in mano e le carte in gioco. Il ruolo è coperto. Tocca un ritratto quando vuoi per leggerne l'abilità.", "p2")
	dico(t1, "La fase 1: pescare", "All'inizio del turno si pescano 2 carte. Le hai già in mano: sono Barile e Diligenza. Adesso puoi giocare tutte le carte che vuoi.", "mazzo")
	fai(t1, "Gioca la Diligenza", "Il bordo marrone vuol dire: si gioca, fa effetto e si scarta. I simboli dicono «pesca 2 carte». Tocca la Diligenza, poi toccala ancora per giocarla.", "c%d" % c("diligenza", "9P"), ["c%d" % c("diligenza", "9P")])
	fai(func(): return _tocca_a_me(1) and c("mustang", "8C") in M.G(0)["mano"], "Metti in gioco il Barile", "Il bordo blu vuol dire che la carta resta davanti a te. Il Barile può salvarti quando ti sparano: tra poco lo vedrai all'opera.", "c%d" % c("barile", "QP"), ["c%d" % c("barile", "QP")])
	dico(func(): return _tocca_a_me(1) and M.in_campo(0, "barile") >= 0, "La distanza", "Con la Colt .45 colpisci solo a distanza 1, cioè chi ti siede accanto. Lizzie è a distanza 1. Butch è a distanza 2. Paco siede accanto a te, ma è Paul Regret: tutti lo vedono a distanza +1, quindi 2.", "p1")
	fai(t1, "Prendi un'arma", "La Schofield arriva a distanza 2: con quella puoi colpire tutti. Mettila in gioco.", "c%d" % c("schofield", "JF"), ["c%d" % c("schofield", "JF")])
	fai(func(): return _tocca_a_me(1) and M.arma(0) != "", "Spara!", "Tocca un BANG!, poi Paco: i bersagli possibili si accendono di rosso. Paco non ha un Mancato! e perderà 1 punto vita.", "c%d" % c("bang", "6F"), ["c%d>1" % c("bang", "6F"), "c%d>1" % c("bang", "7F")])
	dico(func(): return _tocca_a_me(1) and M.S["t"]["bang"] == 1, "Un solo BANG! per turno", "Paco è ferito. Hai un altro BANG!, ma ora è scuro: se ne può giocare uno solo per turno, a meno di avere la Volcanic o di essere Willy the Kid.", "")
	fai(func(): return _tocca_a_me(1) and M.S["t"]["bang"] == 1, "Chiudi il turno", "Hai 5 carte e 5 punti vita: puoi tenerle tutte. Se ne avessi di più dovresti scartare quelle in eccesso. Teniamo il Mustang per dopo. Tocca «Fine del turno».", "fine", ["fine"])
	dico(func(): return _chiede("difesa"), "Ti sparano!", "Paco ha messo in gioco una Volcanic e ti spara. Il tuo Barile ha «estratto!»: si gira la prima carta del mazzo e, se è di Cuori, il colpo ti manca. È uscito Fiori, niente da fare.", "io")
	fai(func(): return _chiede("difesa"), "Gioca il Mancato!", "Hai ancora una possibilità: il Mancato!, che si gioca fuori dal proprio turno. Toccalo e poi conferma.", "c%d" % c("mancato", "5P"), ["c%d" % c("mancato", "5P")])
	dico(func(): return M.S["turno"] == 3 and M.S["scena"]["k"] == "testo", "La Prigione", "Butch ha messo Lizzie in Prigione. All'inizio del suo turno lei «estrae!»: con Cuori sarebbe scappata, invece salta il turno. La Prigione non si può mai giocare sullo Sceriffo.", "p3")
	dico(t2, "Di nuovo a te", "Hai pescato un Duello e un BANG!. Butch ha messo in Prigione Lizzie: chi è dalla parte di chi? Guardare chi attacca chi è metà del gioco.", "")
	fai(t2, "Il Mustang", "Con il Mustang gli altri ti vedono a distanza +1. Mettilo in gioco: sarà più difficile colpirti.", "c%d" % c("mustang", "8C"), ["c%d" % c("mustang", "8C")])
	fai(func(): return _tocca_a_me(2) and M.in_campo(0, "mustang") >= 0, "Cat Balou", "Fa scartare una carta a chiunque, a ogni distanza. Giocala su Paco: togliamogli la Volcanic, che gli permette di sparare quante volte vuole.", "c%d" % c("catbalou", "KC"), ["c%d>1" % c("catbalou", "KC")])
	fai(func(): return _chiede("quale"), "Quale carta?", "Puoi far scartare una carta a caso dalla mano, oppure una precisa fra quelle in gioco. Scegli la Volcanic e conferma.", "", ["c%d" % c("volcanic", "10F")])
	fai(func(): return _tocca_a_me(2) and M.S["g"][1]["gioco"].is_empty(), "Un altro BANG!", "Nuovo turno, nuovo BANG!. Colpisci ancora Paco: resterà con 1 solo punto vita.", "c%d" % c("bang", "7F"), ["c%d>1" % c("bang", "7F"), "c%d>1" % c("bang", "QC"), "c%d>1" % c("bang", "6F")])
	fai(func(): return _tocca_a_me(2) and M.S["t"]["bang"] == 1, "Il Duello", "Non è un BANG!, quindi puoi giocarlo lo stesso. Lo sfidato scarta un BANG!, poi tu, e così via: il primo che non può perde 1 punto vita. Sfida Paco.", "c%d" % c("duello", "QQ"), ["c%d>1" % c("duello", "QQ")])
	dico(func(): return _tocca_a_me(2) and not M.dentro(1), "Eliminato!", "Paco non aveva BANG! ed è fuori: era un Fuorilegge. Chi elimina un Fuorilegge pesca 3 carte di ricompensa. Se invece lo Sceriffo elimina un suo Vice, scarta tutto quello che ha!", "p1")
	fai(func(): return _tocca_a_me(2) and not M.dentro(1), "Chiudi il turno", "Paco non conta più per le distanze: Butch e Lizzie adesso ti siedono accanto. Per fortuna hai il Mustang. Tocca «Fine del turno».", "fine", ["fine"])
	dico(func(): return _chiede("rispondi", "Indiani!"), "Indiani!", "Butch ha sparato a Lizzie, e ora Lizzie gioca Indiani!: tutti gli altri devono scartare un BANG! o perdere 1 punto vita. Mancato! e Barile qui non servono.", "p3")
	fai(func(): return _chiede("rispondi", "Indiani!"), "Rispondi con un BANG!", "Ne hai due: scartane uno. Toccalo e conferma.", "", ["c%d" % c("bang", "QC"), "c%d" % c("bang", "10Q"), "c%d" % c("bang", "7F"), "c%d" % c("bang", "6F")])
	dico(func(): return M.S["scena"]["k"] == "danno" and int(M.S["scena"]["p"]) == 0 and M.S["turno"] == 3, "La Gatling", "La Gatling spara a tutti gli altri, a qualsiasi distanza. Il Barile non ti ha aiutato e non avevi Mancato!: perdi 1 punto vita. Bart Cassidy però pesca una carta ogni volta che ne perde uno.", "io")
	dico(t3, "La Birra", "Una Birra ti ridà 1 punto vita, senza superare i 5 iniziali. La puoi giocare anche fuori turno, ma solo quando stai perdendo l'ultimo. Quando si resta in due non ha più effetto.", "c%d" % c("birra", "6C"))
	fai(t3, "Bevi la Birra", "Tocca la Birra due volte e torna a 5.", "c%d" % c("birra", "6C"), ["c%d" % c("birra", "6C")])
	dico(func(): return _tocca_a_me(3) and M.G(0)["vita"] == 5, "Adesso tocca a te", "Sai tutto quello che serve. Da qui la partita continua libera: gli avversari giocano davvero e tu scegli le mosse. Restano un Fuorilegge e il Rinnegato. Hai Wells Fargo, Mirino, Panico!... buona fortuna, Sceriffo!", "")

func passo():
	if libera:
		return null
	if i >= passi.size():
		libera = true
		return null
	return passi[i] if passi[i]["q"].call() else null

## vero quando c'e' una spiegazione da leggere: il tavolo si ferma
func ferma() -> bool:
	var p = passo()
	return p != null and p["ok"].is_empty()

func bot(p: int, d: Dictionary) -> Array:
	if libera or d["tipo"] != "turno" or copione[p].is_empty():
		return []
	var k: String = copione[p].pop_front()
	return [k]

func permesso(r: Array) -> bool:
	if libera:
		return true
	var p = passo()
	if p == null or p["ok"].is_empty():
		return false
	if r.size() == 1 and r[0] in p["ok"]:
		i += 1
		return true
	scossa = 1.0
	main.vista.tavolo.sel = {}
	main.vista.tavolo.scelte = []
	return false

# ------------------------------------------------------------------ disegno
func centro_x(v: Vista, _t: Tavolo) -> float:
	return v.size.x / 2

func larghezza(_v: Vista, t: Tavolo) -> float:
	return min(980.0, t.C.size.x + 20)

func posto_fumetto(v: Vista, t: Tavolo, _h: float) -> float:
	if t.domanda() != null and t.domanda()["opz"].any(func(o): return o.has("img")) and t.domanda()["tipo"] != "turno":
		return v.size.y - t.mano_h - 60      # le carte da scegliere stanno sopra
	return t.C.get_center().y - 8

func disegna(v: Vista, t: Tavolo) -> void:
	var p = passo()
	if p == null:
		return
	var spiega: bool = p["ok"].is_empty()
	if spiega:
		v.blocca()
	# la luce su cio' di cui si parla
	var r := Rect2()
	var l: String = p["luce"]
	if l == "io":
		r = t.pos[0]
	elif l == "mazzo":
		r = t.zona_mazzo()
	elif l == "fine":
		r = t.rett.get("fine", Rect2())
	elif l.begins_with("p"):
		r = t.pos[int(l.substr(1))]
	elif l != "":
		r = t.rett.get(l, Rect2())
	if spiega:
		var velo := Color(0, 0, 0, .45)
		if r.has_area():
			var g := r.grow(10)
			v.draw_rect(Rect2(0, 0, v.size.x, g.position.y), velo)
			v.draw_rect(Rect2(0, g.end.y, v.size.x, v.size.y - g.end.y), velo)
			v.draw_rect(Rect2(0, g.position.y, g.position.x, g.size.y), velo)
			v.draw_rect(Rect2(g.end.x, g.position.y, v.size.x - g.end.x, g.size.y), velo)
		else:
			v.draw_rect(Rect2(Vector2.ZERO, v.size), velo)
	if r.has_area():
		var k := 8 + 5 * sin(v.tempo * 5)
		v.scatola(r.grow(k), Color.TRANSPARENT, Color("ffe08a"), 6, 16)
	# il fumetto, al centro del tavolo: lascia liberi giocatori e mano
	var larg := larghezza(v, t)
	var h := v.alt(p["t"], larg - 190, 29) + 100 + (78 if spiega else 0)
	h = max(h, 196.0)
	var sx := sin(v.tempo * 60) * 12 * scossa
	scossa = max(0.0, scossa - .05)
	var cy := posto_fumetto(v, t, h)
	var q := Rect2(centro_x(v, t) - larg / 2 + sx, cy - h / 2, larg, h)
	v.pergamena(q, Color.WHITE, 24)
	v.draw_texture_rect(v.T(main.vista.tavolo.img_sceriffo()), Rect2(q.position + Vector2(24, 24), Vector2(94, 146)), false)
	v.riga(p["tit"], q.position.x + 146, q.position.y + 44, larg - 300, 40, v.ROSSO, v.ft)
	v.riga("%d di %d" % [i + 1, passi.size()], q.end.x - 150, q.position.y + 40, 126, 22, Color(v.INCH, .6), v.fb, 2)
	v.testo(p["t"], Rect2(q.position + Vector2(146, 78), Vector2(larg - 176, h - 88)), 29, v.INCH)
	if spiega:
		v.bottone(Rect2(q.end.x - 270, q.end.y - 78, 246, 62), "AVANTI", "tutav", func(): i += 1; main.suono("tocca"), "verde", true, 30)
	v.bottone(Rect2(12, 64, 264, 46), "ESCI DAL TUTORIAL", "tutes", main.vai_menu, "", true, 18)
