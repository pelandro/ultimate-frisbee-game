extends SceneTree
## Anteprima visiva di Ultimate Team: la scelta della modalita', il pacchetto chiuso e le carte girate, il torneo, la squadra, il Negozio e l'equipaggiamento col manichino.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-ut.gd
## I salvataggi di prova stanno in una cartella a parte di user:// e si cancellano alla fine.


func _foto(nome: String, dove: String, quanti: int = 6) -> void:
	for i in quanti:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _premi(sc: Node, inizio: String) -> void:
	for e in sc.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio):
			(e as Button).pressed.emit()
			return


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ArchivioUt.cartella = "user://anteprima_ut/"
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	UtApp.chiudi()
	var sc: Node = _scena("res://app/schermate/ut_modalita.tscn")
	await _foto("1_modalita", dove)
	sc.queue_free()
	# senza premere «Computer»: il cambio di scena dell'app aggiungerebbe una seconda schermata sopra la nostra
	UtApp.usa(false, false)
	UtApp.entra()
	sc = _scena("res://app/schermate/ut_pacchetto.tscn")
	await _foto("2_pacchetto_chiuso", dove)
	_premi(sc, "Apri")
	await create_timer(0.6).timeout
	await _foto("3_carica", dove)
	await create_timer(3.0).timeout   # la carica del disco dura un po': poi le carte coperte
	_premi(sc, "Mostra tutto")
	await create_timer(1.5).timeout
	await _foto("4_carte", dove)
	sc.queue_free()
	var rng: Rng = Rng.new(11)
	while not (UtApp.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(UtApp.ut, rng)
	UltimateTeam.auto(UtApp.ut)
	EquipaggiamentoUt.eq_gain(UtApp.ut["eq"], [{"k": "boot", "r": 2}, {"k": "glove", "r": 1}, {"k": "drink", "r": 0}, {"k": "band", "r": 2}])
	UtApp.ut["eq"]["kit"] = {"s": "#e8383d", "p": "#f2f5fa", "c": "#e8383d", "b": "#f2f5fa", "m": "str"}
	UtApp.salva()
	sc = _scena("res://app/schermate/ut_computer.tscn")
	await _foto("5_torneo", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_squadra.tscn")
	await _foto("6_squadra", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_negozio.tscn")
	await _foto("7_negozio", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_equipaggiamento.tscn")
	await _foto("8_equipaggiamento", dove)
	sc.queue_free()
	UtApp.chiudi()
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	quit()
