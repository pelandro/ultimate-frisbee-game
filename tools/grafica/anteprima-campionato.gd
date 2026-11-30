extends SceneTree
## Anteprima visiva delle viste del Campionato: carriera USA (Conference, Ranking, Nationals) e carriera italiana (Classifica, Statistiche, playoff). Usa lo slot 1 di una cartella di prova.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-campionato.gd

var _dove: String = ""


func _initialize() -> void:
	ReteApp.collegata = true   # le anteprime non aprono mai il collegamento vero
	_dove = OS.get_environment("SALVA")
	ArchivioCarriera.cartella = "user://anteprima_campionato/"
	CarrieraApp.nuova("New York PoNY", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	_visti(sv)
	await _foto("1_conference", "tab")
	await _foto("2_ranking", "rank")
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 60:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	await _foto("3_nationals", "nat")
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	sv = CarrieraApp.sv
	_visti(sv)
	n = 0
	while GiroStagione.next_match(sv) != null and n < 6:
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
		n += 1
	await _foto("4_classifica", "tab")
	await _foto("5_statistiche", "stat")
	while GiroStagione.next_match(sv) != null and n < 60:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	await _foto("6_playoff", "fin")
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit(0)


func _visti(sv: StatoCarriera) -> void:
	var visti: Dictionary = {}
	for k in Consigli.TIPS:
		visti[k] = 1
	sv.d["tips"] = visti


func _foto(nome: String, scheda: String) -> void:
	var s: Control = (load("res://app/schermate/carriera_campionato.tscn") as PackedScene).instantiate() as Control
	root.add_child(s)
	await process_frame
	s.set("_scheda", scheda)
	s.call("_mostra")
	for i in 20:
		await process_frame
	if _dove != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [_dove, nome])
	s.queue_free()
	await process_frame
