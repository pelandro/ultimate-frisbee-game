extends SceneTree
## Anteprima visiva delle esultanze: gioca una partita di prova, forza una meta della tua squadra dopo l'altra e salva le schermate dell'esultanza in corso
## (a 0,35 / 0,8 / 1,3 / 1,9 secondi dall'inizio della fascia). Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-esultanze.gd
## Con VINCI=1 la meta e' quella che vince la partita (mucchio); con UNIVERSE=1 quella dell'universe point (maglia tolta).

const ISTANTI: Array = [0.35, 0.8, 1.3, 1.9]


func _initialize() -> void:
	_anteprima.call_deferred()


func _anteprima() -> void:
	var dove: String = OS.get_environment("SALVA")
	var partita_script: GDScript = load("res://app/partita/partita.gd") as GDScript
	partita_script.set("misura", true)
	partita_script.set("livello_stadio", 3)
	var sc: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 60:
		await process_frame
	var g: StatoPartita = sc.sim.g
	var es: Esultanze = sc.vista.omini.esultanze
	var righe: PackedStringArray = PackedStringArray()
	for n in int(OS.get_environment("METE")) if OS.get_environment("METE") != "" else 6:
		g.score = [2.0, 1.0]
		if OS.get_environment("VINCI") == "1":
			g.score = [g.target, 1.0]
		if OS.get_environment("UNIVERSE") == "1":
			g.score = [g.target, g.target - 1.0]
		g.mode = "banner"
		g.banner = {"t": 2.4, "team": 0, "scorer": sc.sim.t[0][n % 7], "kind": "normal"}
		var presi: Array = []
		var guardia: int = 0
		while guardia < 900 and presi.size() < ISTANTI.size():
			await process_frame
			guardia += 1
			if es.st == null or es.st["kind"] == "" or not es.st.has("a") or es.st.get("R") == null:
				continue
			var k: int = presi.size()
			if float(es.st["a"]) >= float(ISTANTI[k]):
				presi.append(k)
				var img: Image = root.get_texture().get_image()
				var R: Dictionary = es.st["R"]
				var sx: float = float(img.get_width()) / float(sc.vista.cam.vw)
				righe.append("%d_%d %s %d %d %.3f" % [n, k, es.st["kind"], int(R["x"] * sx), int(R["y"] * sx), sx])
				if dove != "":
					img.save_png("%s/%d_%s_%d.png" % [dove, n, es.st["kind"], k])
		while g.mode == "banner":
			await process_frame
		print("meta %d: %s" % [n, es.st["kind"] if es.st != null else "?"])
	if dove != "":
		FileAccess.open(dove + "/posizioni.txt", FileAccess.WRITE).store_string("\n".join(righe) + "\n")
	sc.queue_free()
	await process_frame
	quit(0)
