extends SceneTree
## Prove mirate delle regole del Gioco di dadi, con i lanci decisi prima.
var ok := 0
var no := 0
var m: MotoreDadi

func vedi(t: String, a, b) -> void:
	if str(a) == str(b): ok += 1
	else:
		no += 1
		print("SBAGLIATO %s: %s invece di %s" % [t, a, b])

## gioca con le risposte date; dopo l'ultima si ferma alla domanda seguente
func gioca(pers: Array, dadi: Array, risp: Array, prima := Callable()) -> void:
	var n := pers.size()
	var g := []
	for i in n: g.append({"nome": "G%d" % i, "bot": true})
	m = MotoreDadi.new()
	m.svelto = true
	var r: Array = {3: ["vice", "fuorilegge", "rinnegato"], 4: ["sceriffo", "fuorilegge", "rinnegato", "fuorilegge"], 5: ["sceriffo", "fuorilegge", "rinnegato", "fuorilegge", "vice"], 8: ["sceriffo", "rinnegato", "fuorilegge", "vice", "fuorilegge", "vice", "fuorilegge", "rinnegato"]}[n]
	m.nuova(g, {"esp": []}, 7, {"pers": pers, "ruoli": r, "dadi": dadi, "salta_ruoli": true})
	if prima.is_valid(): prima.call()
	for x in risp:
		if m.S["vince"] != "": break
		var l := m.in_attesa()
		var a: Array = x if x is Array else [x]
		if not m.risposta(l[0], int(m.S["dom"][l[0]]["id"]), a):
			no += 1
			print("RIFIUTATA ", x, " a ", m.S["dom"][l[0]])
			return

func v(p: int) -> int: return m.G(p)["vita"]
func f(p: int) -> int: return m.G(p)["frecce"]
func tipo() -> String:
	var l := m.in_attesa()
	return m.S["dom"][l[0]]["tipo"] if not l.is_empty() else ""
func quali() -> Array: return m.S["dom"][m.in_attesa()[0]]["opz"].map(func(o): return o["k"])

func _init() -> void:
	var P4 := ["lucky", "jesse", "rose", "sid"]
	const A := "freccia"
	const D := "dinamite"
	const B := "birra"
	const T := "gatling"
	gioca(P4, [], [])
	vedi("sceriffo +2", v(0), 10)
	vedi("altri normali", v(1), 9)
	gioca(["kit", "jesse", "rose", "sid"], [["1", "2", A, D, T]], ["lancia"])
	vedi("freccia subito", f(0), 1)
	vedi("dinamite bloccata", quali(), ["d0", "d1", "d2", "d4", "tieni"])
	gioca(["jack", "jesse", "rose", "sid"], [["1", D, A, D, T]], ["lancia"])
	vedi("Black Jack ritira", quali(), ["d0", "d1", "d2", "d3", "d4", "tieni"])
	gioca(["jack", "jesse", "rose", "sam"], [["1", D, D, D, T]], ["lancia", "g1"])
	vedi("tre dinamiti", v(0), 9)
	vedi("gli altri dadi valgono", v(1), 8)
	gioca(["paul", "jesse", "rose", "sam"], [["1", "1", "2", T, T]], ["lancia", "tieni"])
	vedi("1: i vicini", quali(), ["g1", "g3"])
	gioca(["paul", "jesse", "rose", "sam"], [["1", "1", "2", T, T]], ["lancia", "tieni", "g1", "g3"])
	vedi("2: chi sta di fronte", [v(1), v(2), v(3)], [8, 8, 8])
	gioca(["paul", "jesse", "suzy", "sam"], [["1", "1", "2", T, T], [T, T, T, T, T]], ["lancia", "tieni", "g1", "g3", "lancia", "tieni"])
	vedi("Paul immune alla Gatling", v(0), 11)
	vedi("Gatling una volta sola", [v(2), v(3)], [6, 7])
	gioca(["willy", "jesse", "rose", "sam"], [[A, A, T, T, D]], ["lancia", "tieni"])
	vedi("Willy: bastano due", [v(1), v(2), v(3), f(0)], [8, 8, 8, 0])
	gioca(["janet", "jesse", "rose", "sam", "suzy"], [["1", D, D, T, T]], ["lancia", "tieni"])
	vedi("Janet: 1 o 2", quali(), ["g1", "g2", "g3", "g4"])
	gioca(["rose", "jesse", "sam", "suzy", "paul", "jack", "sid", "kit"], [["2", D, D, T, T]], ["lancia", "tieni"])
	vedi("Rose: 2 o 3 posti", quali(), ["g2", "g3", "g5", "g6"])
	gioca(["rose", "jesse", "sam", "suzy"], [["1", D, D, T, T]], ["lancia", "tieni"])
	vedi("Rose: 1 o 2 posti", quali(), ["g1", "g2", "g3"])
	gioca(["slab", "jesse", "rose", "sam"], [["1", B, D, T, T]], ["lancia", "tieni", "x0", "g1"])
	vedi("Slab raddoppia", v(1), 7)
	vedi("la Birra e' spesa", tipo(), "lancia")
	gioca(["gringo", "jesse", "rose", "sam"], [[D, D, T, T, A], ["1", "1", D, T, T]], ["lancia", "tieni", "lancia", "tieni", "g0", "g0"])
	vedi("El Gringo: una freccia sola", [v(0), f(1)], [7, 1])
	gioca(["bart", "jesse", "rose", "sam"], [[D, D, T, T, A], ["1", "1", D, T, T]], ["lancia", "tieni", "lancia", "tieni", "g0", "g0", "si", "no"])
	vedi("Bart: freccia al posto di un punto", [v(0), f(0)], [9, 2])
	gioca(["pedro", "jesse", "rose", "sam"], [[A, A, T, T, D], ["1", D, D, T, T]], ["lancia", "tieni", "lancia", "tieni", "g0"])
	vedi("Pedro scarta una freccia", [v(0), f(0)], [9, 1])
	gioca(["suzy", "jesse", "rose", "sam"], [[D, D, T, T, B]], ["lancia", "tieni"], func(): m.G(0)["vita"] = 5)
	vedi("la Birra si chiede", tipo(), "birra")
	gioca(["suzy", "jesse", "rose", "sam"], [[D, D, T, T, B]], ["lancia", "tieni", "g0"], func(): m.G(0)["vita"] = 5)
	vedi("Suzy senza mirini", v(0), 8)
	gioca(["jesse", "suzy", "rose", "sam"], [[B, B, T, T, D]], ["lancia", "tieni", "g0", "g0"], func(): m.G(0)["vita"] = 4)
	vedi("Jesse: due Birre, quattro punti", v(0), 8)
	gioca(["jesse", "suzy", "rose", "sam"], [[B, B, T, T, D]], ["lancia", "tieni", "g0", "g1"], func(): m.G(0)["vita"] = 5; m.G(1)["vita"] = 3)
	vedi("Jesse: con cinque una sola", [v(0), v(1)], [6, 4])
	gioca(["sid", "suzy", "rose", "sam"], [], [], func(): m.G(1)["vita"] = 3)
	vedi("Sid: al massimo tutti non chiede", tipo(), "lancia")
	gioca(["paul", "sid", "rose", "sam"], [["1", D, D, T, T]], ["lancia", "tieni", "g1", "g1"])
	vedi("Sid cura all'inizio", v(1), 8)
	# Indiani
	gioca(["jourdonnais", "suzy", "rose", "sam"], [[A, A, A, A, T], [A, A, A, A, D]], ["lancia", "tieni", "lancia", ["d0"]], func(): pass)
	vedi("mucchio", 9, m.S["mucchio"] + f(0) + f(1))
	gioca(["jourdonnais", "suzy", "rose", "sam"], [[A, A, A, A, T], [A, A, A, A, D], [A, A, T, T, D]], ["lancia", "tieni", "lancia", "tieni", "lancia"])
	vedi("Indiani: Jourdonnais uno solo", v(0), 8)
	vedi("Indiani: gli altri uno per freccia", [v(1), v(2), v(3)], [4, 8, 9])
	vedi("dopo l'attacco si prende il resto", [f(0), f(1), f(2), m.S["mucchio"]], [0, 0, 1, 8])
	gioca(["kit", "suzy", "rose", "sam"], [[A, A, T, T, T]], ["lancia", "tieni"])
	vedi("Kit con tre Gatling scarta tutto", [f(0), tipo()], [0, "lancia"])
	# eliminazioni e fine
	gioca(["paul", "suzy", "rose", "sam"], [["2", D, D, T, T]], ["lancia", "tieni"], func(): m.G(2)["vita"] = 1; m.G(3)["vita"] = 5)
	vedi("Vulture Sam +2", [m.G(2)["vivo"], v(3)], [false, 7])
	gioca(["paul", "suzy", "rose", "sam"], [["2", D, D, T, T], ["1", D, D, T, T]], ["lancia", "tieni", "lancia", "tieni"], func(): m.G(2)["vita"] = 1)
	vedi("gli eliminati non si contano", quali(), ["g0", "g3"])
	gioca(["paul", "suzy", "rose", "sam"], [["2", D, D, T, T], ["2", D, D, T, T]], ["lancia", "tieni", "lancia", "tieni"], func(): m.G(2)["vita"] = 1)
	vedi("in tre il 2 vale 1", quali(), ["g0", "g3"])
	gioca(["paul", "suzy", "rose", "sam"], [[T, T, T, D, D]], ["lancia", "tieni"], func(): m.G(1)["vita"] = 1; m.G(2)["vita"] = 1; m.G(3)["vita"] = 1)
	vedi("vince la legge", [m.S["vince"], m.S["vincono"]], ["legge", [0]])
	gioca(["lucky", "paul", "rose", "sam"], [[A, A, T, T, D], ["1", D, D, T, T]], ["lancia", "tieni", "lancia", "tieni", "g0"], func(): m.G(0)["vita"] = 1)
	vedi("cade lo Sceriffo", [m.S["vince"], m.S["vincono"]], ["fuorilegge", [1, 3]])
	gioca(["lucky", "paul", "rose", "sam"], [[A, A, T, T, D], [D, D, D, T, T], ["1", D, D, T, T]], ["lancia", "tieni", "lancia", "lancia", "tieni", "g0"], func(): m.G(0)["vita"] = 1; m.G(1)["vita"] = 1; m.G(3)["vita"] = 0; m.G(3)["vivo"] = false)
	vedi("vince il Rinnegato", [m.S["vince"], m.S["vincono"]], ["rinnegato", [2]])
	gioca(["suzy", "paul", "rose", "sam"], [[A, A, A, A, A]], ["lancia"], func(): m.S["mucchio"] = 5; for i in 4: m.G(i)["frecce"] = 1; m.G(i)["vita"] = 1)
	vedi("tutti eliminati: Fuorilegge", m.S["vince"], "fuorilegge")
	gioca(["suzy", "paul", "rose"], [["1", D, D, T, T]], ["lancia", "tieni", "g2"], func(): m.G(2)["vita"] = 1)
	vedi("in tre: la preda", [m.S["vince"], m.S["vincono"]], ["uno", [0]])
	gioca(["suzy", "paul", "rose"], [["1", D, D, T, T]], ["lancia", "tieni", "g1"], func(): m.G(1)["vita"] = 1)
	vedi("in tre: non la preda", m.S["vince"], "")
	gioca(["lucky", "paul", "rose", "sam"], [[T, B, B, B, B], [B, B], [B], ["1"]], ["lancia", ["d1", "d2"], ["d0"], ["d0"]])
	vedi("Lucky: quattro lanci", [m.S["lanci"], tipo()], [4, "mira"])
	print("prove giuste %d, sbagliate %d" % [ok, no])
	quit(1 if no else 0)
