extends SceneTree
## Anteprima visiva delle schermate dei campionati: scelta della divisione, del campionato e del club, classifica delle Conference USA, gironi e fasi finali di una lega europea, Posta con un'offerta di lavoro.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-leghe.gd
## Le carriere di prova stanno in una cartella a parte di user:// e si cancellano alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 6:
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
	ArchivioCarriera.cartella = "user://anteprima_leghe/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	var sc: Node = _scena("res://app/schermate/carriera_squadra.tscn")
	await _foto("1_divisione", dove)
	_premi(sc, "Maschile")
	await _foto("2_campionati", dove)
	_premi(sc, "Francia")
	await _foto("3_club_francia", dove)
	sc.queue_free()
	# una carriera in Francia: classifica, fasi finali
	CarrieraApp.nuova("Tchac", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}   # senza fumetti sopra le schermate
	var sv: StatoCarriera = CarrieraApp.sv
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 40 and sv.d["ln"]["ph"] == "grp":
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
		n += 1
	sc = _scena("res://app/schermate/carriera_home.tscn")
	await _foto("4_home_francia", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/carriera_campionato.tscn")
	await _foto("5_campionato_francia", dove)
	_premi(sc, "Fasi finali")
	await _foto("6_fasi_finali", dove)
	sc.queue_free()
	# una carriera USA: Conference
	CarrieraApp.nuova("New York PoNY", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}   # senza fumetti sopra le schermate
	sc = _scena("res://app/schermate/carriera_campionato.tscn")
	await _foto("7_campionato_usa", dove)
	sc.queue_free()
	# Posta con un'offerta di lavoro
	CarrieraApp.sv.d["hist"] = [{"season": 1, "rank": 1, "obj": true}]
	CarrieraApp.sv.d["rep"] = 90
	for k in 60:
		CarrieraApp.ctx.rng = Rng.new(500 + k)
		CarrieraApp.sv.d["job"] = null
		CarrieraApp.sv.d["jobLast"] = 0
		LegaIncrociata.offer(CarrieraApp.sv, CarrieraApp.ctx)
		if CarrieraApp.sv.d.get("job") != null:
			break
	sc = _scena("res://app/schermate/carriera_posta.tscn")
	await _foto("8_posta_offerta", dove)
	sc.queue_free()
	# partita veloce con tutti i campionati
	sc = _scena("res://app/schermate/partita_veloce.tscn")
	await _foto("9_veloce_italia", dove)
	_premi(sc, "Germania")
	await _foto("10_veloce_germania", dove)
	_premi(sc, "Femminile")
	_premi(sc, "USA Women")
	await _foto("11_veloce_women", dove)
	sc.queue_free()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit()
