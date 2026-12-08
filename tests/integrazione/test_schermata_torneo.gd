extends Collaudo
## La schermata del Torneo nella nuova veste: le scelte a tasti valgono subito, «Cambia squadra» apre l'elenco e la riga toccata diventa la tua squadra,
## «Crea il torneo» usa le scelte, il tabellone ha tutti i turni (anche quelli da giocare) e la coppa in fondo. Le regole del torneo le prova test_torneo.

const PROVA: String = "user://prova_schermata_torneo.json"


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _attendi(n: int) -> void:
	for i in n:
		await albero.process_frame


func test_creazione_e_tabellone() -> void:
	primi_passi_gia_fatti()
	Torneo.percorso = PROVA
	Torneo.nuovo()
	var scelte_prima: Dictionary = SchermataTorneo.scelte.duplicate()
	SchermataTorneo.scelte["team"] = "Grem"
	var t: SchermataTorneo = (load("res://app/schermate/torneo.tscn") as PackedScene).instantiate() as SchermataTorneo
	albero.root.add_child(t)
	await _attendi(2)
	ok("la pagina mostra la tua squadra in grande, senza tendine", t.find_child("la_tua_squadra", true, false) != null and t.find_children("tendina_*", "", true, false).is_empty())
	var sedici: Button = t.find_child("scelta_size_16", true, false) as Button
	var estrema: Button = t.find_child("scelta_d_3", true, false) as Button
	ok("ci sono i tasti delle scelte", sedici != null and estrema != null)
	if sedici == null or estrema == null:
		t.queue_free()
		return
	sedici.pressed.emit()
	estrema.pressed.emit()
	ok("un tasto cambia la scelta sul posto", int(SchermataTorneo.scelte["size"]) == 16 and int(SchermataTorneo.scelte["d"]) == 3 and t.find_child("scelta_size_16", true, false) == sedici)
	(t.find_child("cambia_squadra", true, false) as Button).pressed.emit()
	await _attendi(30)
	var elenco: Node = t.find_child("elenco_squadre", true, false)
	var righe: Array = [] if elenco == null else elenco.get_children().filter(func(n: Node) -> bool: return n is Button)
	ok("«Cambia squadra» apre l'elenco con cerca e filtri", elenco != null and righe.size() > 3 and t.find_child("cerca", true, false) != null and t.find_child("tendina_lg", true, false) != null, str(righe.size()))
	var altra: String = ""
	for b in righe:
		var nome: String = ((b as Button).find_children("*", "Label", true, false)[0] as Label).text
		if nome != "Grem":
			altra = nome
			(b as Button).pressed.emit()
			break
	await _attendi(2)
	ok("la riga toccata diventa la tua squadra e la finestra si chiude", altra != "" and SchermataTorneo.scelte["team"] == altra and not t.finestra_aperta(), altra)
	(t.find_child("crea", true, false) as Button).pressed.emit()
	await _attendi(2)
	ok("il torneo usa le scelte fatte", not Torneo.attuale.is_empty() and int(Torneo.attuale["size"]) == 16 and int(Torneo.attuale["d"]) == 3 and Torneo.attuale["team"] == altra)
	var tela: Node = t.find_child("tabellone", true, false)
	var partite: int = 0 if tela == null else tela.get_children().filter(func(n: Node) -> bool: return n is PanelContainer and n.name != "vincitrice").size()
	ok("il tabellone ha tutte le 15 partite di un torneo a 16 e la coppa", partite == 15 and tela.find_child("vincitrice", false, false) != null, str(partite))
	t.queue_free()
	await albero.process_frame
	Torneo.nuovo()
	Torneo.percorso = Torneo.PERCORSO
	Torneo.carica()
	SchermataTorneo.scelte = scelte_prima
