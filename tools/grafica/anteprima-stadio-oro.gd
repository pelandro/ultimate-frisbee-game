extends SceneTree
## Anteprima visiva dello Stadio d'Oro: partita di prova al livello massimo, con il gioco in corso e con la festa di una meta. Serve uno schermo (anche virtuale) con OpenGL,
## quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-stadio-oro.gd


func _initialize() -> void:
	_anteprima.call_deferred()


func _anteprima() -> void:
	ReteApp.collegata = true   # le anteprime non aprono mai il collegamento vero
	var dove: String = OS.get_environment("SALVA")
	var partita_script: GDScript = load("res://app/partita/partita.gd") as GDScript
	partita_script.set("misura", true)
	partita_script.set("livello_stadio", 5)
	var sc: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await process_frame
	var g: StatoPartita = sc.sim.g
	g.vn["vip"] = true
	for i in 240:
		await process_frame
		if i == 90 or i == 239:
			_salva(dove, "gioco_%d" % i)
	g.score = [2.0, 1.0]
	g.mode = "banner"
	g.banner = {"t": 2.4, "team": 0, "scorer": sc.sim.t[0][0], "kind": "normal"}
	for i in 100:
		await process_frame
		if i % 30 == 20:
			_salva(dove, "festa_%d" % i)
	sc.queue_free()
	await process_frame
	quit(0)


func _salva(dove: String, nome: String) -> void:
	if dove != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])
