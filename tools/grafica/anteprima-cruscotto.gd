extends SceneTree
## Anteprima della schermata principale della carriera con la linea delle giornate e il riquadro «Questa settimana».
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-cruscotto.gd


func _foto(nome: String, dove: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ArchivioCarriera.cartella = "user://anteprima_cruscotto/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1}
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	var sc: Node = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("1_principale", dove)
	(sc.find_child("settimana", true, false) as Button).pressed.emit()
	await _foto("2_questa_settimana", dove)
	sc.queue_free()
	ArchivioCarriera.elimina(1)
	quit()
