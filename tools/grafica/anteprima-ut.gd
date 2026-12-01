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
	Salvataggi.elimina("user://anteprima_ut_mio/ut_profilo.json")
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
	# Real player e Superpoteri con un database finto (nessuna rete)
	var db: DbFinto = DbFinto.new()
	var ora: Dictionary = {"ms": 1794312000000}
	var altri: Array = []
	for i in 6:
		var a: UtOnline = UtOnline.new()
		a.fb.trasporto = db
		a.fb.ora = func() -> int: return int(ora["ms"])
		a.cartella = "user://anteprima_ut_altri%d/" % i
		a.usa_profilo(false)
		var u2: Dictionary = UltimateTeam.nuovo()
		u2["rp"] = true
		var r2: Rng = Rng.new(40 + i)
		for pk in [0, 1, 54]:
			for c in UltimateTeam.make_pack(u2, pk, r2):
				u2["col"].append(c)
		UltimateTeam.auto(u2)
		await a.scegli_nome(["Anna", "Bruno", "Carla", "Dario", "Elena", "Fabio"][i], u2)
		a.p["p"] = 1000 + 37 * i
		a.p["g"] = 4 + 3 * i
		a.p["w"] = 2 + i
		a.p["l"] = 2 + i
		a.p["sg"] = a.p["g"]
		a.p["dirty"] = true
		a.s_key = ""
		await a.invia_in_sospeso()
		altri.append(a)
	var mio: UtOnline = UtOnline.new()
	mio.fb.trasporto = db
	mio.fb.ora = func() -> int: return int(ora["ms"])
	mio.cartella = "user://anteprima_ut_mio/"
	UtApp.chiudi()
	UtApp.online = mio
	UtApp.entra_online(false)
	var r3: Rng = Rng.new(77)
	while not (UtApp.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(UtApp.ut, r3)
	UltimateTeam.auto(UtApp.ut)
	UtApp.salva()
	sc = _scena("res://app/schermate/ut_real.tscn")
	await _foto("9_real_nome", dove)
	(sc.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Tu"
	_premi(sc, "Conferma")
	await _foto("10_real", dove)
	sc.queue_free()
	mio.p["p"] = 1137
	mio.p["g"] = 12
	mio.p["w"] = 8
	mio.p["l"] = 4
	mio.p["sg"] = 12
	mio.p["dirty"] = true
	await mio.invia_in_sospeso()
	sc = _scena("res://app/schermate/ut_classifica.tscn")
	await _foto("11_classifica", dove)
	sc.queue_free()
	UtApp.ut["hm"] = true
	(UtApp.ut["hc"] as Dictionary)["lupo"] = 3
	(UtApp.ut["hc"] as Dictionary)["tele"] = 1
	(UtApp.ut["hc"] as Dictionary)["clone"] = 2
	UtApp.ut["col"][UtApp.ut["sel"][0]]["hk"] = "lupo"
	sc = _scena("res://app/schermate/ut_eroi.tscn")
	await _foto("12_eroi", dove)
	sc.queue_free()
	UtApp.chiudi()
	UtApp.online = UtOnline.new()
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	for c in ["mio"] + range(6).map(func(i: int) -> String: return "altri%d" % i):
		for f in [UtOnline.KEY_REAL, UtOnline.KEY_EROI, UtOnline.KEY_OBIETTIVI]:
			Salvataggi.elimina("user://anteprima_ut_%s/%s.json" % [c, f])
	quit()
