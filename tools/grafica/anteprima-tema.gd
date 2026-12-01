extends SceneTree
## Anteprima del tema: titolo, schermate della carriera, Partita veloce, Impostazioni e una conferma. Serve uno schermo (anche virtuale) con OpenGL:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-tema.gd
## La carriera di prova sta in una cartella a parte di user:// e si cancella alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _apri(scena: String) -> Node:
	var sc: Node = (load("res://app/%s.tscn" % scena) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ReteApp.collegata = true   # le anteprime non usano il database vero
	ArchivioCarriera.cartella = "user://anteprima_tema/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	for voce in [["titolo", "main"], ["home", "schermate/carriera_home"], ["rosa", "schermate/carriera_rosa"], ["mercato", "schermate/carriera_mercato"], ["club", "schermate/carriera_club"], ["allena", "schermate/carriera_allenamento"], ["lega", "schermate/carriera_campionato"], ["veloce", "schermate/partita_veloce"], ["impostazioni", "schermate/impostazioni"]]:
		var sc: Node = _apri(voce[1])
		await _foto(str(voce[0]), dove)
		if voce[0] == "rosa":
			(sc.find_child("carta0", true, false) as Button).pressed.emit()
			await _foto("scheda", dove)
		if voce[0] == "club":
			sc.conferma("Elimina carriera", "La carriera di questo slot si perde per sempre.", "Elimina", true, func() -> void: pass)
			await _foto("conferma", dove)
		sc.free()
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit()
