extends Collaudo
## Ultimate Team nell'app: dal menu alla modalita' contro il computer, il primo pacchetto che si apre da solo e si gira carta per carta, la schermata del torneo, la squadra, il Negozio e l'equipaggiamento
## (un accessorio trovato si indossa, si toglie, i colori della divisa si salvano). Le partite stesse sono provate nei test di parita'.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _premi(radice: Node, inizio: String) -> bool:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio) and not (e as Button).disabled:
			(e as Button).pressed.emit()
			return true
	return false


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append((e as Button).text)
	return out


func test_giro_di_ultimate_team() -> void:
	ArchivioUt.cartella = "user://prova_ut_app/"
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	UtApp.chiudi()
	# la scelta della modalita'
	var mod: Control = _scena("res://app/schermate/ut_modalita.tscn")
	await albero.process_frame
	ok("tre modalita': Computer attiva, le due online in arrivo", _pulsanti(mod).size() >= 4 and _pulsanti(mod).any(func(t: String) -> bool: return t.begins_with("Real player") and t.contains("in arrivo")))
	_premi(mod, "Computer")
	ok("entrando si crea la squadra con il primo pacchetto in attesa", UtApp.caricata() and (UtApp.ut["packs"] as Array).size() == 1, str(UtApp.ut.get("packs")))
	mod.queue_free()
	await albero.process_frame
	# l'apertura del pacchetto (si apre da sola; qui lo si chiude per dominio, come «Mostra tutto»)
	var pk: Control = _scena("res://app/schermate/ut_pacchetto.tscn")
	await albero.process_frame
	ok("il pacchetto e' chiuso e si puo' aprire", _pulsanti(pk).any(func(t: String) -> bool: return t.begins_with("Apri")), "; ".join(_pulsanti(pk)))
	pk.queue_free()
	await albero.process_frame
	var rng: Rng = Rng.new(5)
	while not (UtApp.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(UtApp.ut, rng)
	UltimateTeam.auto(UtApp.ut)
	UtApp.salva()
	ok("dopo il primo pacchetto c'e' una rosa e i sette titolari", (UtApp.ut["col"] as Array).size() >= 7 and (UtApp.ut["sel"] as Array).size() == 7)
	# il torneo
	var com: Control = _scena("res://app/schermate/ut_computer.tscn")
	await albero.process_frame
	ok("il torneo ha «Gioca» e «Simula» attivi", _pulsanti(com).any(func(t: String) -> bool: return t == "Gioca") and _pulsanti(com).any(func(t: String) -> bool: return t == "Simula"), "; ".join(_pulsanti(com)))
	com.queue_free()
	await albero.process_frame
	# la squadra, il Negozio
	for p in ["res://app/schermate/ut_squadra.tscn", "res://app/schermate/ut_negozio.tscn"]:
		var s: Control = _scena(p)
		await albero.process_frame
		ok("%s si apre con i suoi pulsanti" % p.get_file(), s.find_children("*", "Button", true, false).size() >= 2)
		s.queue_free()
		await albero.process_frame
	# l'equipaggiamento: un accessorio trovato si indossa e si toglie, il colore della maglia si salva
	var eq: Dictionary = UtApp.ut["eq"]
	EquipaggiamentoUt.eq_gain(eq, [{"k": "boot", "r": 0}])
	ok("trovato, l'accessorio si equipaggia da solo", eq["on"].get("boot") == 0, str(eq["on"]))
	var sc: Control = _scena("res://app/schermate/ut_equipaggiamento.tscn")
	await albero.process_frame
	ok("l'equipaggiamento mostra i sei posti", _pulsanti(sc).filter(func(t: String) -> bool: return t.contains("vuoto") or t.contains("+")).size() >= 6, "; ".join(_pulsanti(sc)))
	_premi(sc, "Togli")
	await albero.process_frame
	ok("«Togli» lo toglie e salva", not eq["on"].has("boot") and not (ArchivioUt.carica(false, false, Rng.new(1))["eq"]["on"] as Dictionary).has("boot"))
	_premi(sc, "Comune")
	await albero.process_frame
	ok("scegliendo la rarita' l'accessorio si indossa di nuovo", eq["on"].get("boot") == 0, str(eq["on"]))
	sc.queue_free()
	await albero.process_frame
	UtApp.chiudi()
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	ArchivioUt.cartella = Salvataggi.CARTELLA
