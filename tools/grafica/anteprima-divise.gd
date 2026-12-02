extends SceneTree
## Anteprima visiva della divisa Oro Nero in partita:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-divise.gd


func _initialize() -> void:
	_anteprima.call_deferred()


func _anteprima() -> void:
	var dove: String = OS.get_environment("SALVA")
	ReteApp.collegata = true
	var partita_script: GDScript = load("res://app/partita/partita.gd") as GDScript
	partita_script.set("misura", true)
	partita_script.set("livello_stadio", 3)
	var sc: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await process_frame
	Stadio.kit_premi = Stadio.KIT_ORO
	sc.sim.g.in_match = true
	for i in 240:
		await process_frame
		if i % 60 == 59:
			root.get_texture().get_image().save_png("%s/partita_%d.png" % [dove, i / 60])
	Stadio.kit_premi = {}
	sc.queue_free()
	await process_frame
	quit()
