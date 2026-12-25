extends Control
## Il banco: menu, sala d'attesa, partita da soli o con i telefoni, salvataggi. Le regole stanno in Motore,
## il disegno in Vista e Tavolo, il collegamento con Firebase in Rete (web/js/ponte.js).

const NOMI_BOT := ["Calamity", "Doc", "Butch", "Belle", "Wyatt", "Annie", "Cochise", "Jesse"]

var rete: Rete
var vista: Vista
var motore: Motore = null
var tut: Tutorial = null
var modo := "menu"
var prima_di := "menu"       # dove tornare chiudendo regolamento e carte
var tv := false              # con i telefoni
var qui := false             # si gioca anche da questo schermo
var io := -1                 # il mio posto, se gioco da questo schermo
var posti := {}              # slot -> {uid, nome}
var bot := 4
var esp := []
var gioco := "carte"        # "carte" oppure "dadi" (The Dice Game)
var due := false
var ritmo := 1
var muto := false
var qr := ""
var errore := ""
var salvato := {}
var in_ripresa := false
var par := {}
var versione := 0
var t_scena := 0.0
var t_bot := 0.0
var mio_nome := "Straniero"

## come JSON.parse_string, ma un testo vuoto non e' un errore
func leggi(t: String):
	return JSON.parse_string(t) if t != "" else null

func _ready() -> void:
	Dati.prepara()
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	vista = Vista.new()
	vista.main = self
	add_child(vista)
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	par = rete.parametri()
	var o = leggi(rete.carica("bang_opzioni"))
	if o is Dictionary:
		esp = o.get("esp", []).filter(func(e): return e in Dati.ESPANSIONI)
		due = bool(o.get("due", false))
		ritmo = clampi(int(o.get("ritmo", 1)), 0, 2)
		muto = bool(o.get("muto", false))
		gioco = "dadi" if o.get("gioco", "") == "dadi" else "carte"
		rete.zitto(muto)
	var s = leggi(rete.carica("bang_partita"))
	if s is Dictionary and s.has("sto"):
		salvato = s
	if par.has("esp"):
		esp = Array(str(par["esp"]).split(",", false))
	if par.has("gioco"):
		gioco = "dadi" if str(par["gioco"]) == "dadi" else "carte"
	if par.has("bot"):
		bot = int(par["bot"])
	rete.inizia()
	match str(par.get("vai", "")):
		"solo":
			vai_solo()
			inizia()
		"tv":
			vai_tv()
		"tutorial":
			vai_tutorial()
		"regole":
			vai("regole")
		"carte":
			vai("carte")

## moltiplicatore della durata delle scene
func passo() -> float:
	if par.has("veloce"):
		return .12
	return [1.45, 1.0, .55][ritmo] if tut == null else 1.25

func _process(d: float) -> void:
	if motore == null or modo != "tavolo" or motore.S["vince"] != "":
		return
	if tut != null and tut.ferma():
		return
	if motore.in_pausa:
		t_scena += d
		if t_scena >= motore.durata * passo():
			t_scena = 0.0
			motore.prosegui()
			_cambiato()
		return
	t_bot += d
	var primo := true
	for p in motore.in_attesa():
		if motore.S["dom"][p] == null or not motore.G(p)["bot"]:
			continue
		if primo and t_bot < (.05 if par.has("veloce") else .75 * passo()):
			return
		primo = false
		var dd: Dictionary = motore.S["dom"][p]
		var r: Array = tut.bot(p, dd) if tut != null else []
		motore.risposta(p, int(dd["id"]), r if not r.is_empty() else motore.ia.scegli(p))
		t_bot = 0.0
		_cambiato()
		if dd["tipo"] != "visto" and dd["tipo"] != "pers":
			return

# ------------------------------------------------------------------ navigazione
func vai(m: String) -> void:
	prima_di = modo if modo in ["menu", "sala", "tavolo"] else prima_di
	modo = m
	vista.pagina = 0
	vista.queue_redraw()

func chiudi_libro() -> void:
	modo = prima_di

func vai_menu() -> void:
	modo = "menu"
	motore = null
	tut = null
	io = -1
	if tv:
		rete.stato({"fase": "menu"})
	var s = leggi(rete.carica("bang_partita"))
	salvato = s if s is Dictionary and s.has("sto") else {}

func vai_solo() -> void:
	tv = false
	modo = "sala"
	bot = clampi(bot, 2, 7) if bot >= 2 else 4

func vai_tv() -> void:
	tv = true
	modo = "sala"
	if not par.has("bot"):
		bot = 0
	if rete.web and rete.codice == "":
		rete.avvia("")
	_pubblica_sala()

func vai_tutorial() -> void:
	tv = false
	tut = TutorialDadi.new(self) if gioco == "dadi" else Tutorial.new(self)
	io = 0
	motore = tut.prepara()
	_aggancia()
	modo = "tavolo"
	vista.tavolo.ult = -1

func cambia_suoni() -> void:
	muto = not muto
	rete.zitto(muto)
	_ricorda()

func suono(n: String) -> void:
	rete.suono(n)

func _ricorda() -> void:
	rete.salva("bang_opzioni", JSON.stringify({"esp": esp, "due": due, "ritmo": ritmo, "muto": muto, "gioco": gioco}))

func cambia_gioco(g: String) -> void:
	gioco = g
	vista.cap = 0
	vista.pagina = 0
	_ricorda()
	_pubblica_sala()

func cambia_esp(e: String) -> void:
	if e in esp:
		esp.erase(e)
	else:
		esp.append(e)
	_ricorda()
	_pubblica_sala()

func cambia_due() -> void:
	due = not due
	_ricorda()

func cambia_ritmo() -> void:
	ritmo = (ritmo + 1) % 3
	_ricorda()

func cambia_qui() -> void:
	qui = not qui
	bot = min(bot, 8 - posti.size() - (1 if qui else 0))
	_pubblica_sala()

func cambia_bot(d: int) -> void:
	var umani := giocatori().filter(func(g): return not g["bot"]).size()
	bot = clampi(bot + d, 0, 8 - umani)
	_pubblica_sala()

func giocatori() -> Array:
	var l := []
	if not tv or qui:
		l.append({"nome": mio_nome if not tv else "Banco", "uid": "", "slot": -2, "bot": false})
	if tv:
		var s := posti.keys()
		s.sort()
		for k in s:
			if l.size() < 8:
				l.append({"nome": posti[k]["nome"], "uid": posti[k]["uid"], "slot": int(k), "bot": false})
	for i in bot:
		if l.size() < 8:
			l.append({"nome": NOMI_BOT[i % NOMI_BOT.size()], "uid": "", "slot": -1, "bot": true})
	return l

func capotavola() -> int:
	var m := -1
	for s in posti:
		if m < 0 or int(s) < m:
			m = int(s)
	return m

# ------------------------------------------------------------------ partita
func _aggancia() -> void:
	motore.cambiato.connect(_cambiato)
	gioco = "dadi" if motore is MotoreDadi else "carte"
	vista.tavolo = vista.tav_dadi if gioco == "dadi" else vista.tav_carte

func inizia() -> void:
	var l := giocatori()
	if l.size() < 3 or l.size() > 8:
		return
	# posti a caso attorno al tavolo
	l.shuffle()
	io = -1
	for i in l.size():
		if l[i]["slot"] == -2:
			io = i
	motore = MotoreDadi.new() if gioco == "dadi" else Motore.new()
	motore.nuova(l, {"esp": esp.duplicate() if gioco == "carte" else [], "due": due}, int(par.get("seme", 0)))
	_aggancia()
	modo = "tavolo"
	vista.tavolo.ult = -1
	t_scena = 0.0
	_cambiato()

func rivincita() -> void:
	if tut != null:
		vai_tutorial()
		return
	inizia()

func torna_sala() -> void:
	motore = null
	tut = null
	io = -1
	modo = "sala"
	_pubblica_sala()

func rispondi_qui(r: Array) -> void:
	if motore == null or io < 0 or motore.S["dom"][io] == null:
		return
	if tut != null and not tut.permesso(r):
		return
	if motore.risposta(io, int(motore.S["dom"][io]["id"]), r):
		suono("carta")
		t_bot = 0.0
		_cambiato()

func scambia_bot(p: int) -> void:
	motore.G(p)["bot"] = not motore.G(p)["bot"]
	_cambiato()

func riprendi() -> void:
	if salvato.is_empty():
		return
	if bool(salvato.get("tv", false)) and rete.web:
		in_ripresa = true
		rete.avvia(str(salvato.get("codice", "")))
	else:
		_ricarica()

func _ricarica() -> void:
	var m: Motore = MotoreDadi.new() if salvato.get("par", {}).get("gioco", "") == "dadi" else Motore.new()
	if not m.riprendi(salvato):
		errore = ""
		salvato = {}
		rete.salva("bang_partita", "")
		rete.salva_remoto("")
		return
	motore = m
	tut = null
	tv = bool(salvato.get("tv", false))
	qui = bool(salvato.get("qui", false))
	if not m is MotoreDadi:
		esp = Array(salvato["par"]["opz"]["esp"])
	bot = 0
	io = -1
	for i in m.S["n"]:
		if m.G(i)["slot"] == -2:
			io = i
		if m.G(i)["slot"] == -1:
			bot += 1
	_aggancia()
	modo = "tavolo"
	vista.tavolo.ult = -1
	_cambiato()

func _salva() -> void:
	if tut != null:
		return
	if motore.S["vince"] != "":
		rete.salva("bang_partita", "")
		rete.salva_remoto("")
		return
	var d := motore.salvataggio()
	d["tv"] = tv
	d["qui"] = qui
	d["codice"] = rete.codice
	var j := JSON.stringify(d)
	rete.salva("bang_partita", j)
	rete.salva_remoto(j)

func _cambiato() -> void:
	if motore == null:
		return
	if not motore.in_pausa:
		_salva()
	if motore.S["vince"] != "" and motore.S["scena"]["k"] != "fine":
		motore.S["scena"] = {"k": "fine", "id": int(motore.S["scena"]["id"]) + 1}
		suono("fine")
	if tv:
		versione += 1
		var d := motore.pubblico()
		d["v"] = versione
		d["capo"] = capotavola()
		var seg := {}
		for i in motore.S["n"]:
			var g: Dictionary = motore.G(i)
			if g["slot"] >= 0:
				seg[str(i)] = Dati.vela(JSON.stringify(motore.segreto(i)), str(g["uid"]) + ":" + rete.codice)
		d["seg"] = seg
		rete.stato(d)
	vista.queue_redraw()

func _pubblica_sala() -> void:
	if not tv:
		return
	versione += 1
	var l := []
	for g in giocatori():
		l.append({"n": g["nome"], "s": g["slot"], "b": 1 if g["bot"] else 0})
	rete.stato({"v": versione, "fase": "sala", "g": l, "capo": capotavola(), "gioco": gioco, "esp": esp, "due": due, "ok": l.size() >= 3 and l.size() <= 8})

# ------------------------------------------------------------------ dai telefoni
func _posto_di(slot: int) -> int:
	if motore != null:
		for i in motore.S["n"]:
			if motore.G(i)["slot"] == slot:
				return i
	return -1

func _evento(e: Dictionary) -> void:
	match e.get("e", ""):
		"pronto":
			var d = leggi(str(e.get("salvato", "")))
			if d is Dictionary and d.has("sto") and salvato.is_empty():
				salvato = d
		"errore":
			errore = str(e.get("msg", "errore"))
		"stanza":
			qr = rete.qr(rete.url)
			if in_ripresa:
				in_ripresa = false
				_ricarica()
			elif modo == "sala":
				_pubblica_sala()
		"posto":
			var s := int(e.get("s", -1))
			if s < 0 or s > 7 or str(e.get("uid", "")) == "":
				return
			posti[s] = {"uid": str(e["uid"]), "nome": str(e.get("nome", "?")).substr(0, 14)}
			if modo == "sala":
				var umani := giocatori().filter(func(g): return not g["bot"]).size()
				bot = min(bot, 8 - umani)
				suono("turno")
				_pubblica_sala()
			elif motore != null:
				var p := _posto_di(s)
				if p >= 0:
					motore.G(p)["uid"] = str(e["uid"])
				_cambiato()
		"via":
			posti.erase(int(e.get("s", -1)))
			_pubblica_sala()
		"atto":
			_atto(int(e.get("s", -1)), str(e.get("k", "")), str(e.get("v", "")))
	vista.queue_redraw()

func _atto(slot: int, k: String, x: String) -> void:
	if not posti.has(slot):
		return
	if k == "r":
		var p := _posto_di(slot)
		if p < 0 or modo != "tavolo" and prima_di != "tavolo":
			return
		var d = leggi(Dati.svela(x, str(posti[slot]["uid"]) + ":" + rete.codice))
		if not (d is Dictionary) or not d.has("q") or not (d.get("c") is Array):
			return
		if motore.risposta(p, int(d["q"]), d["c"].map(func(c): return str(c))):
			t_bot = 0.0
			suono("carta")
			_cambiato()
		else:
			_cambiato()
		return
	if slot != capotavola():
		return
	match k:
		"esp":
			if modo == "sala" and x in Dati.ESPANSIONI:
				cambia_esp(x)
		"gioco":
			if modo == "sala" and x in ["carte", "dadi"]:
				cambia_gioco(x)
		"bot":
			if modo == "sala":
				cambia_bot(1 if x == "+" else -1)
		"via":
			if modo == "sala":
				inizia()
		"ancora":
			if motore != null and motore.S["vince"] != "":
				rivincita()
