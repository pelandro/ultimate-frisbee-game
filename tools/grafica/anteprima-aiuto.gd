extends SceneTree
## Anteprima della Guida aperta dal tasto «?» del Club e degli indicatori delle serie in partita.
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-aiuto.gd


func _foto(nome: String, dove: String, attesa: int = 10) -> void:
	for i in attesa:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ArchivioCarriera.cartella = "user://anteprima_aiuto/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1, "club": 1}
	var sc: Node = (load("res://app/schermate/carriera_club.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("0_club", dove)
	(sc.find_child("aiuto", true, false) as Button).pressed.emit()
	await _foto("1_guida", dove)
	sc.queue_free()
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(p)
	for i in 40:
		await process_frame
	var sim: MatchSim = p.get("sim")
	for i in sim.t[0].size():
		var q: GiocatoreSim = sim.t[0][i]
		if i % 2 == 0:
			q.hot = true
		else:
			q.cold = true
	await _foto("2_primi_passi_serie", dove)
	var pannello: PannelloPrimi = p.get("pannello_primi")
	pannello.mostra("Primi passi · 5 di 16", "Le serie", str(TestiManuale.passi().filter(func(x: Dictionary) -> bool: return x["id"] == "streaks")[0]["x"]), "", "Capito", false, p.call("_figure_serie"))
	await _foto("3_figure", dove)
	pannello.nascondi()
	await _foto("2_serie", dove, 3)
	p.queue_free()
	quit()
