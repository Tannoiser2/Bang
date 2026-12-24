extends SceneTree
## Prove mirate delle regole: mani, personaggi e mazzo decisi a tavolino.

var ko := 0
var fatte := 0

func c(t: String, vs := "", salta := 0) -> int:
	for i in Dati.MAZZO.size():
		if Dati.MAZZO[i][0] == t and (vs == "" or Dati.MAZZO[i][1] + Dati.MAZZO[i][2] == vs):
			if salta == 0:
				return i
			salta -= 1
	push_error("manca " + t + vs)
	return -1

func prova(nome: String, ok: bool) -> void:
	fatte += 1
	if not ok:
		ko += 1
		print("KO  ", nome)

func gioco(pers: Array, mani: Array, mazzo := [], esp := [], ruoli := ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "vice"]) -> Motore:
	var g := []
	for i in pers.size():
		g.append({"nome": "G%d" % i, "bot": true})
		if i >= mani.size():
			mani.append([])
	var m := Motore.new()
	m.svelto = true
	m.nuova(g, {"esp": esp}, 5, {"pers": pers, "mani": mani, "mazzo": mazzo, "ruoli": ruoli.slice(0, pers.size()), "salta_ruoli": true})
	return m

func fai(m: Motore, p: int, s) -> bool:
	if m.S["dom"][p] == null:
		return false
	return m.risposta(p, int(m.S["dom"][p]["id"]), s if s is Array else [s])

func opz(m: Motore, p: int, k: String) -> Variant:
	var niente = null
	if m.S["dom"][p] == null:
		return niente
	for o in m.S["dom"][p]["opz"]:
		if o["k"] == k:
			return o
	return niente

func k(x: int) -> String:
	return "c%d" % x

func _init() -> void:
	Dati.prepara()
	var B := c("bang", "6F")
	var B2 := c("bang", "7F")
	var B3 := c("bang", "5F")
	var X1 := c("mancato", "5P")
	var X2 := c("mancato", "7P")
	var X3 := c("mancato", "4P")
	# distanze e un solo BANG! per turno
	var m := gioco(["willy", "bart", "slab", "sean", "paul"], [[X1, X2], [], [], [], []], [X3, c("mancato", "2P")], ["dodge"])
	prova("distanza 1 e 2", m.dist(0, 1) == 1 and m.dist(0, 2) == 2 and m.dist(0, 3) == 2)
	prova("Paul Regret a distanza +1", m.dist(0, 4) == 2 and m.dist(4, 0) == 1)
	m = gioco(["bart", "kit", "jack", "jesse", "sam"], [[B, B2, c("schofield", "JF")], [X1], [], [], []], [X2, X3])
	prova("il turno comincia con 2 carte pescate", m.G(0)["mano"].size() == 5)
	prova("Colt: solo i vicini", opz(m, 0, k(B))["b"] == [1, 4])
	fai(m, 0, k(c("schofield", "JF")))
	prova("Schofield arriva a 2", opz(m, 0, k(B))["b"].size() == 4)
	fai(m, 0, k(B) + ">1")
	prova("chi e' colpito puo' giocare Mancato!", opz(m, 1, k(X1)) != null)
	fai(m, 1, k(X1))
	prova("Mancato! salva", m.G(1)["vita"] == 4)
	prova("un solo BANG! per turno", opz(m, 0, k(B2)) == null)
	fai(m, 0, "fine")
	# Slab: servono 2 Mancato!
	m = gioco(["slab", "kit", "jack", "jesse"], [[B], [X1], [], []], [X2, X3])
	fai(m, 0, k(B) + ">1")
	prova("Slab the Killer: un Mancato! non basta", m.G(1)["vita"] == 3)
	# Barile e Jourdonnais
	m = gioco(["bart", "jourdonnais", "jack", "jesse"], [[B], [], [], []], [X2, X3, c("birra", "6C")])
	fai(m, 0, k(B) + ">1")
	prova("Jourdonnais estrae Cuori e si salva", m.G(1)["vita"] == 4 and m.S["scarti"].has(c("birra", "6C")))
	# El Gringo e Bart
	m = gioco(["willy", "gringo", "bart", "jesse"], [[B, B2], [], [], []], [X2, X3])
	fai(m, 0, k(B) + ">1")
	prova("El Gringo prende una carta a chi lo ferisce", m.G(1)["mano"].size() == 1 and m.G(0)["mano"].size() == 2)
	# Prigione
	m = gioco(["willy", "kit", "bart", "jesse"], [[c("prigione", "4C")], [], [], []], [X2, X3, c("bang", "2Q")])
	prova("niente Prigione sullo Sceriffo", not (0 in opz(m, 0, k(c("prigione", "4C")))["b"]))
	fai(m, 0, k(c("prigione", "4C")) + ">1")
	fai(m, 0, "fine")
	prova("in Prigione si salta il turno", m.S["turno"] == 2 and m.G(1)["gioco"].is_empty())
	# Dinamite
	m = gioco(["willy", "slab", "bart", "sean"], [[c("dinamite", "2C")], [], [], []], [X2, X3, c("bang", "2Q"), c("bang", "3Q"), c("mancato", "8P")])
	fai(m, 0, k(c("dinamite", "2C")))
	fai(m, 0, "fine")
	prova("la Dinamite resta davanti a chi la gioca", m.in_campo(0, "dinamite") >= 0 and m.S["turno"] == 1)
	fai(m, 1, "fine")
	for i in range(m.S["mazzo"].size() - 1, -1, -1):
		if m.S["mazzo"][i] == c("mancato", "8P"):
			m.S["mazzo"].remove_at(i)
	m.S["mazzo"].insert(m.S["mazzo"].size() - 2, c("mancato", "8P"))
	fai(m, 2, "fine")
	fai(m, 3, "fine")
	prova("la Dinamite esplode con l'8 di Picche: -3", m.G(0)["vita"] == 2 and m.in_campo(0, "dinamite") < 0)
	# Duello
	m = gioco(["willy", "slab", "bart", "sean"], [[c("duello", "QQ"), B], [B2, B3], [], []], [X2, X3])
	fai(m, 0, k(c("duello", "QQ")) + ">1")
	fai(m, 1, k(B2))
	fai(m, 0, k(B))
	prova("Duello: risponde prima lo sfidato", opz(m, 1, k(B3)) != null)
	fai(m, 1, k(B3))
	prova("Duello: perde chi resta senza BANG!", m.G(0)["vita"] == 4)
	prova("i BANG! del Duello non contano nel turno", m.S["t"]["bang"] == 0)
	# Indiani e Gatling
	m = gioco(["bart", "slab", "jack", "sean"], [[c("indiani", "AQ"), c("gatling", "10C")], [B], [X1], []], [X2, X3])
	fai(m, 0, k(c("indiani", "AQ")))
	fai(m, 1, k(B))
	prova("Indiani: chi non ha BANG! perde 1", m.G(1)["vita"] == 4 and m.G(2)["vita"] == 3 and m.G(3)["vita"] == 2)
	fai(m, 0, k(c("gatling", "10C")))
	fai(m, 2, k(X1))
	prova("Gatling: Mancato! funziona", m.G(1)["vita"] == 3 and m.G(2)["vita"] == 3 and m.G(3)["vita"] == 1)
	# Birra all'ultimo momento, ricompensa, vittoria
	m = gioco(["willy", "gringo", "bart", "sean"], [[B, B2, B3], [c("birra", "6C")], [], []], [X2, X3], [], ["sceriffo", "fuorilegge", "fuorilegge", "rinnegato"])
	m.G(1)["vita"] = 1
	fai(m, 0, k(B) + ">1")
	prova("moribondo: si puo' bere la Birra", opz(m, 1, k(c("birra", "6C"))) != null)
	fai(m, 1, k(c("birra", "6C")))
	prova("la Birra riporta a 1", m.G(1)["vita"] == 1)
	m.G(1)["mano"] = []
	var prima: int = m.G(0)["mano"].size()
	fai(m, 0, "c%d>1" % (B2 if B2 in m.G(0)["mano"] else B3))
	prova("fuorilegge ucciso: 3 carte di premio", not m.dentro(1) and m.G(0)["mano"].size() == prima - 1 + 3)
	prova("i vicini si avvicinano", m.dist(0, 2) == 1)
	# lo sceriffo muore: vincono i fuorilegge
	m = gioco(["willy", "slab", "bart", "sean"], [[], [B], [], []], [], [], ["sceriffo", "fuorilegge", "fuorilegge", "rinnegato"])
	m.G(0)["vita"] = 1
	m.G(0)["mano"] = []
	fai(m, 0, "fine")
	fai(m, 1, k(B) + ">0")
	prova("morto lo Sceriffo vincono i Fuorilegge", m.S["vince"] == "fuorilegge" and m.S["vincono"] == [1, 2])
	# Verdi: non nello stesso turno
	m = gioco(["bart", "slab", "jack", "kit"], [[c("derringer", "7P")], [], [], []], [X2, X3], ["dodge"])
	fai(m, 0, k(c("derringer", "7P")))
	prova("le carte verdi non si usano nel turno in cui si giocano", opz(m, 0, "v%d" % c("derringer", "7P")) == null and m.in_campo(0, "derringer") >= 0)
	# carte con scarto
	m = gioco(["bart", "slab", "jack", "kit"], [[c("springfield", "KP"), X1], [], [], []], [X2, X3], ["dodge"])
	fai(m, 0, k(c("springfield", "KP")) + ">2")
	prova("Springfield chiede un'altra carta", m.S["dom"][0]["tipo"] == "scarta")
	fai(m, 0, k(X1))
	prova("Springfield colpisce a ogni distanza", m.G(2)["vita"] == 3)
	# Apache Kid
	m = gioco(["bart", "apache", "jack", "kit"], [[c("bang", "2Q")], [], [], []], [X2, X3], ["dodge"])
	fai(m, 0, k(c("bang", "2Q")) + ">1")
	prova("Apache Kid ignora i Quadri", m.G(1)["vita"] == 3)
	# Vulture Sam
	m = gioco(["willy", "gringo", "sam", "sean"], [[B], [X1, B2], [], []], [X2, X3], [], ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge"])
	m.G(1)["vita"] = 1
	m.G(1)["mano"] = [B2]
	fai(m, 0, k(B) + ">1")
	prova("Vulture Sam prende le carte dell'eliminato", B2 in m.G(2)["mano"])
	# Belle Star spegne il Barile altrui
	m = gioco(["belle", "slab", "jack", "kit"], [[B], [], [], []], [X2, X3, c("birra", "6C")], ["dodge"])
	m.G(1)["gioco"] = [c("barile", "KP")]
	fai(m, 0, k(B) + ">1")
	prova("Belle Star: il Barile dell'avversario non funziona", m.G(1)["vita"] == 3)
	# Gold Rush: pepite
	m = gioco(["bart", "slab", "jack", "kit"], [[B], [], [], []], [X2, X3], ["gold"])
	fai(m, 0, k(B) + ">1")
	prova("Gold Rush: una pepita per ferita", m.G(0)["pep"] == 1)
	# Mira
	m = gioco(["bart", "slab", "jack", "kit"], [[B, c("mira", "6F")], [], [], []], [X2, X3], ["valle"])
	fai(m, 0, "m%d>1" % c("mira", "6F"))
	prova("Mira + BANG!: 2 danni", m.G(1)["vita"] == 2)
	# Fantasma
	m = gioco(["bart", "slab", "jack", "kit", "sean"], [[B, c("fantasma", "9P")], [], [], [], []], [X2, X3], ["valle"], ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "vice"])
	m.G(1)["vivo"] = false
	fai(m, 0, "fine")
	_nuove(B, B2, X1, X2, X3)
	print("prove %d, sbagliate %d" % [fatte, ko])
	quit(1 if ko else 0)

## Armed & Dangerous, La grande rapina al treno, Leggende, pistoleri ombra
func _nuove(B: int, B2: int, X1: int, X2: int, X3: int) -> void:
	var A := ["armed"]
	# carte arancioni: 3 cariche, si pagano, finite le cariche si scartano
	var asso := c("asso")
	var m := gioco(["bart", "slab", "jack", "kit"], [[asso], [], [], []], [X2, X3, B2], A)
	fai(m, 0, k(asso))
	prova("una carta arancione entra con 3 cariche", m.S["car"].get(asso, 0) == 3)
	var n: int = m.G(0)["mano"].size()
	fai(m, 0, "o%d" % asso)
	prova("Asso nella manica: 2 cariche per 1 carta", m.S["car"][asso] == 1 and m.G(0)["mano"].size() == n + 1 and opz(m, 0, "o%d" % asso) == null)
	# giocare una carta blu ricarica
	m = gioco(["bart", "slab", "jack", "kit"], [[asso, c("mirino")], [], [], []], [X2, X3], A)
	fai(m, 0, k(asso))
	fai(m, 0, k(c("mirino")))
	prova("una carta blu chiede dove mettere la carica", m.S["dom"][0]["tipo"] == "carica")
	fai(m, 0, k(asso))
	prova("la ricarica arriva a 4", m.S["car"][asso] == 4)
	# Cassa come Mancato!, senza scartarla
	var cassa := c("cassa")
	m = gioco(["bart", "slab", "jack", "kit"], [[B], [], [], []], [X2, X3], A)
	m.G(1)["gioco"] = [cassa]
	m.S["car"][cassa] = 3
	fai(m, 0, k(B) + ">1")
	fai(m, 1, k(cassa))
	prova("Cassa: 2 cariche per un Mancato!, e resta", m.G(1)["vita"] == 4 and m.S["car"].get(cassa, 0) == 1 and cassa in m.G(1)["gioco"])
	# Thunderer riprende il BANG!
	var th := c("thunderer")
	m = gioco(["bart", "slab", "jack", "kit"], [[th, B], [], [], []], [X2, X3], A)
	fai(m, 0, k(th))
	fai(m, 0, k(B) + ">1")
	fai(m, 0, "si")
	prova("Thunderer: il BANG! torna in mano", B in m.G(0)["mano"] and m.G(1)["vita"] == 3 and m.S["car"][th] == 2)
	# Big Fifty spegne Barile e abilita'
	var bf := c("bigfifty")
	m = gioco(["bart", "jourdonnais", "jack", "kit"], [[bf, B], [], [], []], [X2, X3, c("birra", "6C")], A)
	m.G(1)["gioco"] = [c("barile")]
	fai(m, 0, k(bf))
	fai(m, 0, k(B) + ">1")
	fai(m, 0, "si")
	prova("Big Fifty: niente Barile e niente abilità", m.G(1)["vita"] == 3)
	# Doppietta solo con i Quadri
	var dp := c("doppietta")
	m = gioco(["bart", "slab", "jack", "kit"], [[dp, B, c("bang", "2Q", 0)], [X1], [], []], [X2, X3], A)
	fai(m, 0, k(dp))
	fai(m, 0, k(B) + ">1")
	prova("Doppietta: con Fiori il Mancato! vale ancora", m.S["dom"][1] != null and m.S["dom"][1]["tipo"] == "difesa")
	# Bomba: con Picche perde 2 cariche
	var bo := c("bomba")
	m = gioco(["bart", "slab", "jack", "kit"], [[bo], [], [], []], [X2, X3, X1, c("bang", "5F")], A)
	fai(m, 0, k(bo) + ">1")
	fai(m, 0, "fine")
	prova("Bomba: Picche toglie 2 cariche", m.S["turno"] == 1 and m.S["car"].get(bo, 0) == 1 and m.G(1)["vita"] == 4)
	m = gioco(["bart", "slab", "jack", "kit"], [[bo], [], [], []], [X2, X3, X1, c("bang", "5F")], A)
	fai(m, 0, k(bo) + ">1")
	m.S["car"][bo] = 2
	fai(m, 0, "fine")
	prova("Bomba: finite le cariche esplode, -2", m.G(1)["vita"] == 2 and not (bo in m.G(1)["gioco"]))
	# Squaw potenziata
	var sq := c("squaw")
	m = gioco(["bart", "slab", "jack", "kit"], [[sq], [], [], []], [X2, X3], A)
	m.G(0)["car"] = 2
	m.G(1)["gioco"] = [c("barile")]
	m.S["dom"][0]["opz"] = m.azioni(0)
	fai(m, 0, k(sq) + ">1")
	fai(m, 0, "si")
	prova("Squaw con 2 cariche prende la carta in mano", c("barile") in m.G(0)["mano"] and m.G(0)["car"] == 0)
	# Red Ringo, Ms. Abigail, Evan Babbit
	m = gioco(["ringo", "abigail", "jack", "kit"], [[c("duello", "QQ")], [], [], []], [X2, X3], A)
	prova("Red Ringo comincia con 4 cariche", m.G(0)["car"] == 4 and m.G(0)["max"] == 6)
	fai(m, 0, k(c("duello", "QQ")) + ">1")
	prova("Ms. Abigail ignora la Regina di Quadri", m.G(1)["vita"] == 4)
	m = gioco(["bart", "evan", "jack", "kit"], [[B], [c("bang", "7F")], [], []], [X2, X3], ["rapina"])
	fai(m, 0, k(B) + ">1")
	prova("Evan Babbit può deviare con lo stesso seme", m.S["dom"][1] != null and m.S["dom"][1]["tipo"] == "devia")
	fai(m, 1, k(c("bang", "7F")))
	prova("il BANG! deviato colpisce il vicino", m.G(1)["vita"] == 4 and m.G(2)["vita"] == 3)
	# il treno: parte con lo Sceriffo, un vagone davanti a una stazione si paga
	m = gioco(["bart", "slab", "jack", "sean"], [[B, B2], [], [], []], [X2, X3], ["rapina"])
	var tr: Dictionary = m.S["tr"]
	prova("tante stazioni quanti i giocatori, 3 vagoni", tr["st"].size() == 4 and tr["vag"].size() == 3)
	prova("al primo turno dello Sceriffo il treno avanza di 1", tr["pos"] == 1)
	tr["st"] = ["boomtown", "virginia", "santafe", "frisco"]
	var v0: int = tr["vag"][0]
	var v1: int = tr["vag"][1]
	fai(m, 0, "fine")
	for i in 40:
		if m.S["turno"] == 0 and m.S["dom"][0] != null and m.S["dom"][0]["tipo"] == "turno":
			break
		for p in 4:
			if m.S["dom"][p] != null:
				fai(m, p, "fine" if m.S["dom"][p]["tipo"] == "turno" else m.ia.scegli(p))
	prova("al giro dopo è alla terza stazione", tr["pos"] == 2)
	m.G(0)["mano"] = [B, X1, X2]
	m.G(0)["gioco"] = []
	prova("il secondo vagone è a Boom Town: serve un BANG!", m.stazione(1) == "boomtown" and m._puo_vagone(0, 1))
	prova("il terzo vagone non ha ancora una stazione", not m._puo_vagone(0, 2))
	m.G(0)["mano"] = [X1, X2]
	prova("senza BANG! a Boom Town non si paga", not m._puo_vagone(0, 1))
	prova("i vagoni in fila sono quelli del treno", v0 in tr["vag"] and v1 in tr["vag"])
	# vagoni: mai in mano
	var vg := c("vpanorama")
	m = gioco(["bart", "slab", "jack", "kit", "paul"], [[c("panico")], [], [], [], []], [X2, X3], ["rapina"])
	m.S["tr"]["mz"].erase(vg)
	m.S["tr"]["vag"].erase(vg)
	m.G(1)["gioco"] = [vg]
	m.G(1)["mano"] = []
	prova("Vagone panoramico: visto a distanza +1", m.dist(0, 1) == 2 and m.dist(1, 3) == 1)
	m.G(1)["gioco"] = []
	m.G(1)["gioco"] = [c("vletto")]
	m.S["tr"]["mz"].erase(c("vletto"))
	m.S["tr"]["vag"].erase(c("vletto"))
	m.S["tr"]["mz"].append(vg)
	m.G(0)["mano"].append(c("vletto"))
	m.G(1)["gioco"] = []
	m.suzy()
	prova("un Vagone preso finisce in gioco, non in mano", c("vletto") in m.G(0)["gioco"] and not (c("vletto") in m.G(0)["mano"]))
	# Vagone fantasma: chi muore resta
	m = gioco(["willy", "gringo", "bart", "sean"], [[B], [], [], []], [X2, X3], ["rapina"], ["sceriffo", "fuorilegge", "fuorilegge", "rinnegato"])
	m.S["tr"]["mz"].erase(c("vfantasma"))
	m.S["tr"]["vag"].erase(c("vfantasma"))
	m.G(1)["gioco"] = [c("vfantasma")]
	m.G(1)["vita"] = 1
	fai(m, 0, k(B) + ">1")
	prova("Vagone fantasma: resta in gioco senza ricompensa", m.dentro(1) and not m.G(1)["vivo"] and not m.G(1)["scoperto"] and m.G(0)["mano"].size() == 2)
	# Rapina al treno
	var ra := c("rapinatreno")
	m = gioco(["bart", "slab", "jack", "kit"], [[ra, B], [], [], []], [X2, X3], ["rapina"])
	m.G(2)["gioco"] = [c("barile"), c("mirino")]
	m.S["dom"][0]["opz"] = m.azioni(0)
	fai(m, 0, k(ra) + ">2")
	fai(m, 2, "scarto")
	prova("Rapina al treno: una scelta per ogni carta", m.S["dom"][2]["tipo"] == "rapina" and m.G(2)["gioco"].size() == 1)
	fai(m, 2, "bang")
	prova("Rapina al treno conta come BANG! del turno", m.G(2)["vita"] == 3 and m.S["t"]["bang"] == 1)
	# Leggende
	m = gioco(["willy", "slab", "bart", "sid"], [[B], [], [], []], [X2, X3], ["leggende"])
	prova("Leggende: 5 segnalini e 1 Impresa", m.G(0)["fama"] == 5 and m.S["imp"].size() == 1)
	m.S["imp"] = [{"k": "azzardo", "s": {}}]
	m.S["dom"][0]["opz"] = m.azioni(0)
	fai(m, 0, "i_azzardo")
	prova("compiere un'Impresa: 2 segnalini", m.G(0)["fama"] == 3 and m.S["imp"][0]["s"][0] == 2 and not (B in m.G(0)["mano"]))
	prova("una sola Impresa per turno", opz(m, 0, "i_azzardo") == null)
	m = gioco(["slab", "bart", "sid", "kit"], [[B], [X1], [], []], [X2, X3], ["leggende"])
	m.G(0)["leg"] = true
	fai(m, 0, k(B) + ">1")
	prova("Slab leggendario: il BANG! non si annulla", m.G(1)["vita"] == 3)
	m = gioco(["bart", "slab", "sid", "kit"], [[], [], [], []], [X2, X3], ["leggende"])
	fai(m, 0, "fine")
	prova("a fine turno ci si può vantare, con un'Impresa nuova", m.S["dom"][0] != null and m.S["dom"][0]["tipo"] == "vanta" and m.S["imp"].size() == 2)
	# pistoleri ombra
	m = gioco(["willy", "gringo", "bart", "sean", "kit"], [[B], [], [], [], []], [X2, X3], ["ombre"], ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "vice"])
	m.G(1)["vita"] = 1
	fai(m, 0, k(B) + ">1")
	prova("l'eliminato esce e non conta nelle distanze", not m.dentro(1) and m.dist(0, 2) == 1)
	fai(m, 0, "fine")
	for i in 4:
		if m.S["dom"][0] != null:
			fai(m, 0, m.ia.scegli(0))
	prova("nel suo turno torna come ombra, dalla parte della Legge", m.S["turno"] == 1 and m.dentro(1) and m.G(1)["lato"] == "vice" and m.G(1)["mano"].size() == 2)
	fai(m, 1, "fine")
	prova("a fine turno l'ombra scarta tutto ed esce", not m.dentro(1) and m.G(1)["mano"].is_empty())
