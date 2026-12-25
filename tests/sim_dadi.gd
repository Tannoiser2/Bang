extends SceneTree
## Partite automatiche del Gioco di dadi: PARTITE=2000 [N=5] [CASO=1] godot --headless --path . --script tests/sim_dadi.gd
func _init() -> void:
	Dati.prepara()
	var tot := int(OS.get_environment("PARTITE")) if OS.has_environment("PARTITE") else 500
	var r := RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 1
	var vince := {}
	var errori := 0
	var giri := 0
	var mosse := 0
	var tipi := {}
	for k in tot:
		var n := int(OS.get_environment("N")) if OS.has_environment("N") else 3 + k % 6
		var g := []
		for i in n:
			g.append({"nome": "G%d" % i, "bot": true})
		var m := MotoreDadi.new()
		m.svelto = true
		var seme := r.randi_range(1, 1 << 30)
		m.nuova(g, {"esp": [], "due": r.randf() < .3}, seme)
		var passi := 0
		while m.S["vince"] == "" and passi < 5000:
			var l := m.in_attesa()
			if l.is_empty():
				print("FERMA seme %d n %d scena %s" % [seme, n, m.S["scena"]])
				errori += 1
				break
			var d: Dictionary = m.S["dom"][l[0]]
			tipi[d["tipo"]] = tipi.get(d["tipo"], 0) + 1
			var s: Array = m.ia.scegli(l[0])
			if OS.get_environment("CASO") == "1":
				var o: Dictionary = d["opz"][r.randi_range(0, d["opz"].size() - 1)]
				s = [o["k"]]
				if d["tipo"] == "dadi" and o["k"] != "tieni":
					for x in d["opz"]:
						if x["k"] != "tieni" and not (x["k"] in s) and r.randf() < .5:
							s.append(x["k"])
			if not m.risposta(l[0], int(d["id"]), s):
				print("RIFIUTATA seme %d %s %s" % [seme, d, s])
				errori += 1
				break
			passi += 1
			var fr: int = m.S["mucchio"]
			for x in m.S["g"]:
				fr += x["frecce"]
				if x["vita"] > x["max"] or x["vita"] < 0 or (x["vivo"] and x["vita"] == 0) or (not x["vivo"] and x["frecce"] > 0):
					print("VITA seme %d %s" % [seme, x])
					errori += 1
			if fr != 9 or m.S["mucchio"] < 1:
				print("FRECCE seme %d: %d mucchio %d" % [seme, fr, m.S["mucchio"]])
				errori += 1
				break
		if passi >= 5000:
			errori += 1
			print("LUNGA seme %d" % seme)
		mosse += passi
		giri += m.S["giro"]
		var kk := "%d %s" % [n, m.S["vince"]]
		vince[kk] = vince.get(kk, 0) + 1
		if m.S["vince"] != "" and k % 5 == 0:
			var sv = JSON.parse_string(JSON.stringify(m.salvataggio()))
			var u: Array = sv["sto"].pop_back()
			var m2 := MotoreDadi.new()
			var ok: bool = m2.riprendi(sv) and m2.S["vince"] == ""
			if ok:
				m2.svelto = true
				m2.risposta(int(u[0]), int(m2.S["dom"][int(u[0])]["id"]), u[1])
				ok = JSON.stringify(m2.S["g"]) == JSON.stringify(m.S["g"])
			if not ok:
				errori += 1
				print("RIPRESA SBAGLIATA seme %d" % seme)
	var kk := vince.keys()
	kk.sort()
	for x in kk:
		print(x, ": ", vince[x])
	print(tipi)
	print("partite %d errori %d mosse medie %.0f giri medi %.1f" % [tot, errori, float(mosse) / tot, float(giri) / tot])
	quit(1 if errori else 0)
