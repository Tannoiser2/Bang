extends SceneTree
## Foto delle schermate: xvfb-run godot --path . --script tests/foto.gd   (OUT=/tmp/foto, COSA=menu,sala,solo,tv, LARG, ALT)
var m
var out := "/tmp/foto"
var larg := 1920
var altz := 1080

func _init() -> void:
	if OS.has_environment("OUT"): out = OS.get_environment("OUT")
	if OS.has_environment("LARG"): larg = int(OS.get_environment("LARG"))
	if OS.has_environment("ALT"): altz = int(OS.get_environment("ALT"))
	DirAccess.make_dir_recursive_absolute(out)
	vai.call_deferred()

func scatto(n: String) -> void:
	m.vista.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, n, larg], .85)

func aspetta(s: float) -> void:
	await create_timer(s).timeout

func gioca_fino(cond: Callable, mx := 4000) -> void:       # avanza svelto finche' non succede qualcosa
	for i in mx:
		if m.motore.S["vince"] != "" or cond.call():
			return
		if m.motore.in_pausa:
			m.motore.prosegui()
			continue
		for p in m.motore.in_attesa():
			m.motore.risposta(p, int(m.motore.S["dom"][p]["id"]), m.motore.ia.scegli(p))
			break

func vai() -> void:
	root.size = Vector2i(larg, altz)
	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	var cosa := (OS.get_environment("COSA") if OS.has_environment("COSA") else "menu,sala,solo,tv,carte,regole").split(",")
	var dd: bool = OS.get_environment("GIOCO") == "dadi"
	if dd:
		m.gioco = "dadi"
	if "menu" in cosa:
		await scatto("menu")
	if "sala" in cosa:
		m.esp = ["dodge", "noon"]
		m.vai_solo()
		await scatto("sala_solo")
		m.tv = true
		m.posti = {0: {"uid": "a", "nome": "Stefano"}, 1: {"uid": "b", "nome": "Lina"}}
		var q := ""
		for i in 25 * 25: q += "1" if randf() < .5 else "0"
		m.qr = q
		m.rete.codice = "BANG"
		await scatto("sala_tv")
		m.tv = false
	if "carte" in cosa:
		m.vai("carte")
		await scatto("carte")
		m.vista.ingrandisci("x_bart" if dd else "p_bart")
		await scatto("zoom")
		m.vista.zoom_img = ""
		m.modo = "menu"
	if "regole" in cosa:
		m.vai("regole")
		for i in m.vista.regole.size():
			m.vista.cap = i
			m.vista.pagina = 0
			await scatto("regole_%02d" % i)
			for k in range(1, m.vista._imp[m.gioco + str(i)].size()):
				m.vista.pagina = k
				await scatto("regole_%02d_%d" % [i, k])
		m.modo = "menu"
	if "dadi" in cosa:
		m.gioco = "dadi"
		m.bot = int(OS.get_environment("BOT")) if OS.has_environment("BOT") else 4
		m.qui = OS.get_environment("TV") != "1"
		m.tv = not m.qui
		m.par = {"seme": 77}
		m.rete.codice = "BANG"
		seed(int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 3)
		if m.qui:
			m.tv = false
		m.inizia()
		await aspetta(.3)
		await scatto("dadi_ruolo")
		var S = m.motore.S
		if m.io >= 0:
			for tipo in ["lancia", "dadi", "mira", "birra", "slab", "bart", "kit"]:
				await gioca_fino(func(): return S["dom"][m.io] != null and S["dom"][m.io]["tipo"] == tipo, 900)
				if S["vince"] != "": break
				if S["dom"][m.io] == null or S["dom"][m.io]["tipo"] != tipo: continue
				await aspetta(1.0)
				if tipo == "dadi":
					m.vista.tavolo.scelte = [S["dom"][m.io]["opz"][0]["k"]]
				await scatto("dadi_" + tipo)
				m.motore.risposta(m.io, int(S["dom"][m.io]["id"]), m.motore.ia.scegli(m.io))
		else:
			for x in [["turno", .6], ["lancio", .45], ["freccia", .3], ["sparo", .33], ["danni", .3], ["cura", .4], ["indiani", 1.3], ["gatling", .5], ["esplode", .45], ["morte", 1.4]]:
				await gioca_fino(func(): return m.motore.in_pausa and S["scena"]["k"] == x[0] and S["giro"] > 1, 1500)
				if S["vince"] != "": break
				m.vista.tavolo.passa(0)
				m.t_scena = -99
				await aspetta(x[1])
				await scatto("dadi_" + x[0])
				m.motore.prosegui()
		await gioca_fino(func(): return false)
		m._cambiato()
		await aspetta(1.2)
		await scatto("dadi_fine")
	if "solo" in cosa:
		seed(int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 3)
		m.esp = Array(OS.get_environment("ESP").split(",", false)) if OS.has_environment("ESP") else []
		m.bot = int(OS.get_environment("BOT")) if OS.has_environment("BOT") else 4
		m.tv = false
		m.par = {"seme": 77}
		m.vai_solo()
		m.inizia()
		await aspetta(.3)
		await scatto("solo_ruolo")
		var S = m.motore.S
		await gioca_fino(func(): return S["dom"][m.io] != null and S["dom"][m.io]["tipo"] == "turno" and S["giro"] >= 2)
		await aspetta(1.0)
		await scatto("solo_turno")
		var d = S["dom"][m.io]
		if d != null:
			for o in d["opz"]:
				if o.has("b") and o.has("c"):
					m.vista.tavolo.sel = {"c": o["c"]}
					await scatto("solo_bersaglio")
					break
			m.vista.tavolo.sel = {}
		for tipo in ["difesa", "eccesso", "quale", "emporio", "rispondi", "morte"]:
			await gioca_fino(func(): return S["dom"][m.io] != null and S["dom"][m.io]["tipo"] == tipo)
			if S["vince"] != "": break
			await aspetta(1.0)
			await scatto("solo_" + tipo)
			m.motore.risposta(m.io, int(S["dom"][m.io]["id"]), m.motore.ia.scegli(m.io))
	if "tut" in cosa:
		m.vai_tutorial()
		var t = m.tut
		var n := 0
		for g in 4000:
			var ps = t.passo()
			if t.libera or m.motore.S["vince"] != "": break
			if ps != null:
				await aspetta(.05)
				if "tutfoto" in cosa:
					await scatto("tut_%02d" % t.i)
				if ps["ok"].is_empty():
					t.i += 1
				else:
					var i0: int = t.i
					var d = m.motore.S["dom"][0]
					if dd and t.i == i0 and d["opz"].any(func(o): return o["k"] == ps["ok"][0].split(",")[0]):
						m.rispondi_qui(Array(ps["ok"][0].split(",")))
					for k in ps["ok"] if not dd else []:
						if t.i == i0 and d["opz"].any(func(o): return o["k"] == k.split(">")[0]):
							m.rispondi_qui([k])
					if t.i == i0:
						print("TUTORIAL FERMO al passo ", t.i, " ", ps["tit"], " opz ", d["opz"].map(func(o): return o["k"]))
						break
				n = 0
			else:
				n += 1
				if n > 200:
					print("TUTORIAL ASPETTA passo ", t.i, " ", t.passi[t.i]["tit"], " scena ", m.motore.S["scena"], " dom ", m.motore.S["dom"][0])
					break
				m.t_scena = 99
				m.t_bot = 99
				m._process(0.0)
		print("tutorial: passo %d di %d, libera %s, vita %d" % [t.i, t.passi.size(), t.libera, m.motore.G(0)["vita"]])
		await aspetta(.2)
		await scatto("tut_fine")
	if "tv" in cosa:
		seed(5)
		m.esp = Array(OS.get_environment("ESP").split(",", false)) if OS.has_environment("ESP") else []
		m.bot = int(OS.get_environment("BOT")) if OS.has_environment("BOT") else 7
		m.tv = true
		m.qui = false
		m.posti = {}
		m.par = {"seme": 41}
		m.rete.codice = "BANG"
		m.inizia()
		var S = m.motore.S
		for k in ["turno", "bang", "mancato", "danno", "estrai", "gioca", "ruba", "evento", "esplode", "morte"]:
			await gioca_fino(func(): return m.motore.in_pausa and S["scena"]["k"] == k and (S["giro"] > 1 or k == "turno"), 1500)
			if S["vince"] != "": break
			m.vista.tavolo.passa(0)
			m.t_scena = -99
			await aspetta({"turno": .6, "bang": .5, "mancato": .7, "danno": .35, "estrai": .9, "gioca": .8, "ruba": .5, "esplode": .3, "morte": 1.4}.get(k, .7))
			await scatto("tv_" + k)
			m.motore.prosegui()
		await gioca_fino(func(): return false)
		m._cambiato()
		await aspetta(1.2)
		await scatto("tv_fine")
	quit()
