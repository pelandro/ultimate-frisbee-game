extends SceneTree
## Anteprima visiva del Greatest: apre una partita, porta un attaccante vicino a un disco che esce e salva le schermate della scena (prima barra, seconda barra,
## lancio, esito). Con SALTO=1 e' la versione in salto, con ESITO=ok|giallo|nero|manca il finale. Serve uno schermo (anche virtuale) con OpenGL:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-greatest.gd


func _foto(nome: String, dove: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


## Aspetta che il cursore della barra sia nel verde e tocca.
func _tocca_verde(ses: SessioneMotore) -> void:
	var guardia: int = 0
	while guardia < 600:
		await process_frame
		guardia += 1
		var c: Variant = ses.stacco.cine
		if c == null or c["locked"]:
			return
		if c["t"] >= float(c["bar0"]) + 0.8 and absf(float(c["pos"]) - 0.5) <= float(c["hw"]):
			ses.comando("stacco_tocco")
			return


func _initialize() -> void:
	_anteprima.call_deferred()


func _anteprima() -> void:
	var dove: String = OS.get_environment("SALVA")
	var salto: bool = OS.get_environment("SALTO") == "1"
	var esito: String = OS.get_environment("ESITO") if OS.get_environment("ESITO") != "" else "ok"
	PrimiPassi.spento = true   # senza il tutorial «Primi passi» (copre la scena e spegne il Greatest)
	PrimiPassi.salva()
	var partita_script: GDScript = load("res://app/partita/partita.gd") as GDScript
	partita_script.set("misura", false)
	partita_script.set("livello_stadio", 3)
	var sc: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 60:
		await process_frame
	var sim: MatchSim = sc.sim
	# nel filmato a fotogrammi fissi i processori non fanno in tempo a calcolare gli omini tra un fotogramma e l'altro: si calcolano subito, come su un telefono veloce
	sc.vista._paralleli.thread = false
	var g: StatoPartita = sim.g
	var ses: SessioneMotore = sc.sessione
	g.opt["cine"] = true
	g.no_cine = false
	g.mode = "play"
	var atk: Array = sim.t[0]
	var th: GiocatoreSim = atk[0]
	var gp: GiocatoreSim = atk[2]
	# il disco esce dal lato alto del campo: il tuo attaccante e' appena dentro, a poca distanza
	var lx: float = 40.0
	var ly: float = -1.0
	gp.x = lx - 1.5
	gp.y = 1.0
	atk[4].x = lx - 8.0
	atk[4].y = 9.0
	g.holder = null
	var f: Dictionary = {"sx": th.x, "sy": th.y, "tx": lx, "ty": ly, "t": 1.0, "T": 1.0, "H": 3.0, "high": salto, "team": 0, "thrower": th, "intended": null, "sparo": false,
		"info": {}, "cat": "lan", "kind": "x", "sp": {}, "stall": 0.0}
	var presi: bool = sim.greatest.prova(f, {"x": lx, "y": ly}, [gp, atk[3], atk[4], atk[5]])
	print("Greatest aperto: ", presi, " modo ", g.mode)
	var c: Dictionary = ses.stacco.cine
	var spec: Dictionary = c["spec"]
	c["hw"] = maxf(float(c["hw"]), 0.1)   # il verde un po' piu' largo: nel filmato a 30 fotogrammi il cursore non lo salta
	var r2: Callable = spec["resolve2"]
	var fin: Callable = func(b: float) -> Dictionary:
		var o: Dictionary = (r2.call(1.0 if esito != "nero" else 0.0) as Dictionary).duplicate()
		o["ok"] = esito == "ok" or esito == "verde"
		if esito == "giallo":
			o["kind"] = "giallo"
		return o
	spec["resolve"] = func(_b: float) -> Dictionary: return {"caught": esito != "manca"}
	spec["resolve2"] = fin
	await create_timer(1.2).timeout
	await _foto("1_corsa", dove)
	await _tocca_verde(ses)
	await create_timer(0.25).timeout
	await _foto("2_presa", dove)
	if esito != "manca":
		await create_timer(1.1).timeout
		await _foto("3_aria", dove)
		await create_timer(0.5).timeout
		await _foto("3b_aria", dove)
		await _tocca_verde(ses)
		await create_timer(0.25).timeout
		await _foto("4_bracciata", dove)
		await create_timer(0.5).timeout
		await _foto("5_lancio", dove)
		await create_timer(0.9).timeout
		await _foto("6_esito", dove)
	else:
		await create_timer(0.7).timeout
		await _foto("3_mancata", dove)
		await create_timer(0.6).timeout
		await _foto("4_esito", dove)
	sc.queue_free()
	await process_frame
	quit(0)
