extends SceneTree
## Anteprima visiva della festa del titolo («alza la coppa»):
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-coppa.gd
## La carriera di prova sta in una cartella a parte di user:// e si cancella alla fine.


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ReteApp.collegata = true   # le anteprime non usano il database vero
	ArchivioCarriera.cartella = "user://anteprima_coppa/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	await process_frame
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	for v in [["1_attesa", "camp", "Campioni di Serie A", 0.4], ["2_coppa_alzata", "camp", "Campioni di Serie A", 2.1], ["3_europa", "eu", "Campioni d’Europa", 3.4]]:
		var coppa: SchermataCoppa = SchermataCoppa.new(FestaTitolo.prepara(sv, {"text": v[2], "kind": v[1]}))
		coppa.ridotta = true   # il tempo resta fermo sull'istante scelto
		root.add_child(coppa)
		coppa.tempo = float(v[3])
		for i in 6:
			await process_frame
		coppa.tempo = float(v[3])
		coppa._adatta()
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [dove, v[0]])
		coppa.queue_free()
		await process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit()
