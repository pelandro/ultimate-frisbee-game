extends SceneTree
## Anteprima dei testi al femminile e della moneta in una carriera Women: Partita, Rosa, Mercato, Club. Serve uno schermo (anche virtuale) con OpenGL:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-femminile.gd
## La carriera di prova sta in una cartella a parte di user:// e si cancella alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ServizioLingua.applica("it")
	ArchivioCarriera.cartella = "user://anteprima_femminile/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	var club: String = str(Dati.usa()["w_rosters"].keys()[0])
	CarrieraApp.nuova(club, 3)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}   # senza fumetti sopra le schermate
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	for voce in [["1_partita", "home"], ["2_rosa", "rosa"], ["3_mercato", "mercato"], ["4_club", "club"]]:
		var sc: Node = (load("res://app/schermate/carriera_%s.tscn" % voce[1]) as PackedScene).instantiate()
		root.add_child(sc)
		await _foto(str(voce[0]), dove)
		sc.free()
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit()
