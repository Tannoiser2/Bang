class_name TutorialDadi
extends Tutorial
## Partita guidata del Gioco di dadi: lanci decisi prima per tre turni, poi si continua liberi.

func prepara() -> Motore:
	Dati.prepara()
	const A := "freccia"
	const D := "dinamite"
	const B := "birra"
	const T := "gatling"
	var dadi := [["1", A, D, B, T], ["2", "1", T], ["2"],
		[A, A, "1", "1", B], [A, A, A, D, T], [A, A, A, B, "2"],
		[T, T, D, "1", A], [T, B],
		["1", "1", "2", D, A], [D, D, D, "2", A]]
	copione = {1: [["lancia"], ["tieni"], ["g0"], ["g0"], ["g1"], ["lancia"], ["tieni"], ["g2"], ["g2"]],
		2: [["lancia"], ["tieni"]], 3: [["lancia"], ["tieni"], ["g3"], ["lancia"], ["g0"]]}
	M = MotoreDadi.new()
	M.nuova([{"nome": "Straniero", "slot": -2}, {"nome": "Paco", "slot": -1, "bot": true}, {"nome": "Butch", "slot": -1, "bot": true}, {"nome": "Lizzie", "slot": -1, "bot": true}],
		{"esp": []}, 4321, {"ruoli": ["sceriffo", "fuorilegge", "rinnegato", "fuorilegge"], "pers": ["sam", "jesse", "slab", "rose"], "dadi": dadi, "salta_ruoli": true})
	_scrivi()
	return M

func _mio(tipo: String, giro: int, lanci := -1) -> bool:
	var d = M.S["dom"][0]
	return d != null and d["tipo"] == tipo and M.S["turno"] == 0 and M.S["giro"] == giro and (lanci < 0 or M.S["lanci"] == lanci)

func _sc(k: String, turno: int, giro: int) -> bool:
	return M.in_pausa and M.S["scena"]["k"] == k and M.S["turno"] == turno and M.S["giro"] == giro

func _scrivi() -> void:
	var t1 := func(): return _mio("lancia", 1)
	var d1 := func(): return _mio("dadi", 1, 1)
	var d2 := func(): return _mio("dadi", 1, 2)
	var t2 := func(): return _mio("lancia", 2)
	var e1 := func(): return _mio("dadi", 2, 1)
	var e2 := func(): return _mio("dadi", 2, 2)
	dico(t1, "Benvenuto al Gioco di dadi", "È la sparatoria di BANG! con cinque dadi al posto delle carte. Siete in quattro: ti dico io che cosa fare, passo dopo passo.", "io")
	dico(t1, "Sei lo Sceriffo", "Tutti lo sanno. Devi eliminare i due Fuorilegge e il Rinnegato, che tengono il ruolo coperto. Se cadi tu, vincono loro.", "io")
	dico(t1, "I punti vita", "Sono i proiettili. Vulture Sam ne ha 9 e lo Sceriffo ne ha due in più: 11. L'abilità del personaggio è scritta sotto il ritratto e vale per tutta la partita.", "io")
	dico(t1, "Le frecce", "Al centro ci sono nove frecce. Se finiscono, gli Indiani attaccano tutti. Tienile d'occhio: tra poco vedrai perché.", "mazzo")
	fai(t1, "Tira i dadi", "Nel tuo turno tiri cinque dadi fino a tre volte. Tocca «Tira i dadi».", "lancia", ["lancia"])
	dico(d1, "Hai preso una freccia", "La Freccia ha effetto subito: ne hai presa una dal mucchio. Il dado si può ritirare, ma la freccia resta davanti a te.", "d1")
	dico(d1, "La Dinamite", "Questo dado è bloccato: la Dinamite non si ritira. Con tre Dinamiti il turno finisce e perdi 1 punto vita.", "d2")
	dico(d1, "I Mirini", "Con l'1 colpisci chi ti siede accanto, a destra o a sinistra. Con il 2 chi siede a due posti: in quattro, è quello di fronte.", "d0")
	dico(d1, "Birra e Gatling", "La Birra dà 1 punto vita a chi vuoi, ma ora siete tutti al massimo. La Gatling serve in tre copie: ne hai una sola.", "")
	fai(d1, "Tieni il Mirino 1", "I dadi sono i comandi. Tocca il Mirino 1 per tenerlo: gli altri tre si ritirano. Poi premi «Ritira 3 dadi».", "d0", ["d1,d3,d4"])
	fai(d2, "Ancora un lancio", "Bene: due 1 e un 2. Tienili tutti e tre e ritira solo la Gatling.", "d4", ["d4"])
	fai(func(): return _mio("mira", 1) and M.S["ora"] == 0, "Scegli il bersaglio", "Al terzo lancio ci si ferma e tutti i dadi hanno effetto. I due 2 vanno da soli a Butch, che ti sta di fronte. Per il primo 1 scegli Paco, che si è acceso di rosso.", "p1", ["g1"])
	fai(func(): return _mio("mira", 1) and M.S["ora"] == 3, "Ancora Paco", "I Mirini si scelgono uno per uno e poi partono tutti insieme. Colpisci di nuovo Paco.", "p1", ["g1"])
	dico(func(): return _sc("danni", 0, 1), "Colpiti!", "Paco e Butch perdono 2 punti vita ciascuno. Chi arriva a zero è eliminato e mostra il ruolo.", "")
	dico(func(): return _sc("danni", 1, 1), "Paco risponde", "Paco poteva scegliere tra te e Butch, e ha sparato due volte a te. Chi, potendo scegliere, spara allo Sceriffo è quasi di sicuro un Fuorilegge.", "p1")
	dico(func(): return _sc("indiani", 3, 1), "Gli Indiani attaccano!", "Lizzie ha preso l'ultima freccia. Ognuno perde 1 punto vita per ogni freccia che ha davanti: tu ne hai una sola, lei tre. Poi il mucchio torna a nove.", "mazzo")
	fai(t2, "Di nuovo a te", "Tira i dadi.", "lancia", ["lancia"])
	fai(e1, "Cerchiamo la Gatling Gun", "Due Gatling su cinque: ne manca una. Tieni quelle e ritira il Mirino e la Freccia.", "d0", ["d3,d4"])
	fai(e2, "Fermati qui", "È uscita la terza, e anche una Birra. Hai ancora un lancio, ma non serve: premi «Basta così».", "tieni", ["tieni"])
	fai(func(): return _mio("birra", 2), "A chi la Birra?", "Le Birre vengono prima della Gatling. Puoi curare chiunque: qui sono tutti contro di te, quindi tocca il tuo ritratto.", "io", ["g0"])
	dico(func(): return _sc("gatling", 0, 2), "Gatling Gun!", "Tutti gli altri perdono 1 punto vita, a qualsiasi distanza, e tu scarti tutte le tue frecce. È il modo migliore per liberarsene.", "")
	dico(func(): return _sc("morte", 1, 2), "Butch è eliminato", "Era il Rinnegato. L'ha tolto di mezzo Paco, ma l'abilità di Vulture Sam ti dà 2 punti vita ogni volta che qualcuno cade.", "p2")
	dico(func(): return _sc("esplode", 3, 2), "Tre Dinamiti", "Lizzie ne ha tirate tre: il suo turno finisce subito e perde 1 punto vita. Gli altri dadi si applicano lo stesso. Restate in tre, quindi il 2 ora vale come un 1.", "p3")
	dico(func(): return _mio("lancia", 3), "Adesso tocca a te", "Sai tutto quello che serve. Da qui la partita continua libera: restano due Fuorilegge. Buona fortuna, Sceriffo!", "")

func bot(p: int, d: Dictionary) -> Array:
	if libera or not copione.has(p) or copione[p].is_empty():
		return []
	var r: Array = copione[p][0]
	if not d["opz"].any(func(o): return o["k"] == r[0]):
		return []
	copione[p].pop_front()
	return r

func permesso(r: Array) -> bool:
	if libera:
		return true
	var l := r.duplicate()
	l.sort()
	return super([",".join(l)])

func posto_fumetto(v: Vista, t: Tavolo, h: float) -> float:
	return min(v.size.y - h / 2 - 14, v.size.y - t.mano_h / 2 + 10)

func larghezza(v: Vista, t: Tavolo) -> float:
	return v.size.x - 16 - t.PW - 22 - 340 - 36

func centro_x(v: Vista, t: Tavolo) -> float:
	return 16 + t.PW + 20 + larghezza(v, t) / 2
