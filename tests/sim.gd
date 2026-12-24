extends SceneTree
## Partite automatiche: godot --headless --path . --script tests/sim.gd   (PARTITE=500, ESP=dodge,gold, N=5)

func _init() -> void:
	Dati.prepara()
	var tot := int(OS.get_environment("PARTITE")) if OS.has_environment("PARTITE") else 200
	var r := RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 1
	var vince := {}
	var errori := 0
	var mosse := 0
	var turni := 0
	var t0 := Time.get_ticks_msec()
	for k in tot:
		var n := int(OS.get_environment("N")) if OS.has_environment("N") else r.randi_range(3, 8)
		var esp := []
		if OS.has_environment("ESP"):
			for e in OS.get_environment("ESP").split(",", false):
				esp.append(e)
		else:
			for e in Dati.ESPANSIONI:
				if r.randf() < .5:
					esp.append(e)
		var g := []
		for i in n:
			g.append({"nome": "G%d" % i, "bot": true})
		var m := Motore.new()
		m.svelto = true
		var seme := r.randi_range(1, 1 << 30)
		m.nuova(g, {"esp": esp, "due": r.randf() < .3}, seme)
		var passi := 0
		var caso := OS.get_environment("CASO") == "1"      # risposte a caso, per scovare i casi strani
		while m.S["vince"] == "" and passi < 6000:
			var l := m.in_attesa()
			if l.is_empty():
				print("FERMA: seme %d esp %s fase %s scena %s" % [seme, esp, m.S["fase"], m.S["scena"]])
				errori += 1
				break
			var p: int = l[0]
			var d: Dictionary = m.S["dom"][p]
			var s: Array = m.ia.scegli(p) if not caso else _caso(d, r)
			if not m.risposta(p, int(d["id"]), s):
				print("RIFIUTATA: seme %d esp %s tipo %s scelta %s opz %s min %d max %d" % [seme, esp, d["tipo"], s, d["opz"], d["min"], d["max"]])
				errori += 1
				break
			passi += 1
			var e := _controlla(m)
			if e != "":
				print("INCOERENTE: %s seme %d esp %s dopo %s %s" % [e, seme, esp, d["tipo"], s])
				errori += 1
				break
		if passi >= 6000:
			print("TROPPO LUNGA seme %d n %d esp %s giro %d" % [seme, n, esp, m.S["giro"]])
			errori += 1
		mosse += passi
		turni += int(m.S["giro"])
		var kk := "%d %s" % [n, m.S["vince"]]
		vince[kk] = vince.get(kk, 0) + 1
		if m.S["vince"] != "" and k % 5 == 0:       # il salvataggio deve ricostruire la stessa partita
			var sv = JSON.parse_string(JSON.stringify(m.salvataggio()))
			sv["sto"].pop_back()
			var m2 := Motore.new()
			var ok := m2.riprendi(sv)
			var ug: bool = ok and m2.S["vince"] == ""
			if ug:
				m2.svelto = true
				var ult: Array = m.storico[-1]
				m2.risposta(int(ult[0]), int(m2.S["dom"][int(ult[0])]["id"]), ult[1])
				ug = m2.S["vince"] == m.S["vince"] and JSON.stringify(m2.S["g"]) == JSON.stringify(m.S["g"])
			if not ug:
				print("RIPRESA SBAGLIATA seme %d esp %s" % [seme, esp])
				errori += 1
	var kk := vince.keys()
	kk.sort()
	for x in kk:
		print(x, ": ", vince[x])
	print("partite %d errori %d mosse medie %.0f giri medi %.1f tempo %d ms" % [tot, errori, float(mosse) / tot, float(turni) / tot, Time.get_ticks_msec() - t0])
	quit(1 if errori else 0)

func _caso(d: Dictionary, r: RandomNumberGenerator) -> Array:
	var o: Array = d["opz"].duplicate()
	for i in range(o.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = o[i]
		o[i] = o[j]
		o[j] = t
	if d["tipo"] == "turno" and r.randf() < .12:
		for x in o:
			if x["k"] == "fine":
				return ["fine"]
	if o[0].get("sola", false):
		return [o[0]["k"]]
	var l := []
	var n := r.randi_range(int(d["min"]), int(d["max"]))
	for x in o:
		if not x.get("sola", false) and l.size() < n:
			l.append(x["k"] + (">%d" % x["b"][r.randi_range(0, x["b"].size() - 1)] if x.has("b") else ""))
	if l.size() < int(d["min"]):
		for x in o:
			if x.get("sola", false):
				return [x["k"]]
	return l

## nessuna carta persa o doppia, punti vita nei limiti
func _controlla(m: Motore) -> String:
	var S: Dictionary = m.S
	if S["vince"] != "" or not S["banco"].is_empty():
		return ""
	var v := {}
	var vg := {}
	var nv := 0
	var n := 0
	for c in S["car"]:
		if S["car"][c] < 1 or S["car"][c] > 4:
			return "cariche su una carta"
	if m.riserva() < 0:
		return "troppe cariche"
	for l in [S["mazzo"], S["scarti"]]:
		for c in l:
			v[c] = true
			n += 1
	for g in S["g"]:
		if g["car"] < 0 or g["car"] > 4 or g["fama"] < 0:
			return "cariche o fama"
		for c in g["mano"] + g["gioco"]:
			if m.vagone(c):
				vg[c] = true
				nv += 1
				continue
			v[c] = true
			n += 1
		if g["vita"] > g["max"] or (g["vivo"] and g["vita"] <= 0 and S["dom"].all(func(x): return x == null or x["tipo"] != "morte" and x["tipo"] != "scarta" and x["tipo"] != "lemonade" and x["tipo"] != "estrai" and x["tipo"] != "rotola")) and S["fase"] != "ruoli":
			return "vita %d/%d" % [g["vita"], g["max"]]
		if not g["vivo"] and not g["fant"] and not g["ombra"] and not g["mano"].is_empty():
			return "un morto ha carte"
		if g["pep"] < 0:
			return "pepite negative"
	if m.treno():
		for l in [S["tr"]["mz"], S["tr"]["vag"]]:
			for c in l:
				vg[c] = true
				nv += 1
		if vg.size() != nv or nv > 16 or nv < 14:
			return "vagoni %d %d" % [nv, vg.size()]
	if v.size() != n:
		return "carte doppie"
	var tot := 0
	for c in Dati.MAZZO:
		if c[3] == "base" or c[3] in S["esp"]:
			tot += 1
	var fuori := 0
	for d in S["dom"]:
		if d != null and d["tipo"] in ["kit", "estrai", "mappa"]:
			fuori = 4
	if n > tot or n < tot - fuori:
		return "carte %d su %d" % [n, tot]
	return ""
