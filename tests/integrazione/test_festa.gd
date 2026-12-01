extends Collaudo
## La festa del titolo nell'app: compare dopo l'ultima partita simulata e dopo quella giocata, «Continua» riporta dove si era, e ci sta su ogni schermo.

const HOME: String = "res://app/schermate/carriera_home.tscn"


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _pulsante(radice: Node, testo: String) -> Button:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == testo and not e.is_queued_for_deletion():
			return e as Button
	return null


func _festa(radice: Node) -> SchermataCoppa:
	for e in radice.find_children("*", "", true, false):
		if e is SchermataCoppa and not e.is_queued_for_deletion():
			return e as SchermataCoppa
	return null


func _prepara() -> StatoCarriera:
	ArchivioCarriera.cartella = "user://prova_festa/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	fumetti_gia_visti(sv)
	Sponsor.sp_choose(sv, 1)
	for p in sv.squad:   # una rosa imbattibile: il titolo arriva in fondo alla stagione
		for k in p["s"]:
			p["s"][k] = 99.0
	return sv


func _pulisci() -> void:
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_festa_dopo_la_simulazione() -> void:
	var sv: StatoCarriera = _prepara()
	var casa: SchermataCarrieraHome = (load(HOME) as PackedScene).instantiate() as SchermataCarrieraHome
	albero.root.add_child(casa)
	await albero.process_frame
	var coppa: SchermataCoppa = null
	var giocate: int = 0
	while coppa == null and giocate < 60:
		if sv.d.get("done", false):
			break
		casa._simula(sv)
		giocate += 1
		await albero.process_frame
		var avanti: Button = _pulsante(casa, "Continua")
		if avanti == null:
			break
		avanti.pressed.emit()
		await albero.process_frame
		coppa = _festa(casa)
	ok("simulata l'ultima partita vinta compare la festa del titolo", coppa != null, "%d partite" % giocate)
	if coppa != null:
		var scritte: Array = coppa.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		ok("con il titolo conquistato e la squadra", scritte.any(func(x: String) -> bool: return x.begins_with("CAMPION")) and scritte.has(sv.team), "; ".join(scritte))
		ok("in scena ci sono capitano e compagni della rosa", coppa.scena.dati["cap"] != null and (coppa.scena.dati["mates"] as Array).size() > 0)
		var continua: Button = _pulsante(coppa, "Continua")
		ok("c'e' «Continua»", continua != null)
		continua.pressed.emit()
		await albero.process_frame
		await albero.process_frame
		ok("«Continua» riporta alla schermata principale", _festa(casa) == null and is_instance_valid(casa))
	casa.queue_free()
	await albero.process_frame
	_pulisci()


func test_festa_dopo_la_partita() -> void:
	var sv: StatoCarriera = _prepara()
	PartitaApp.carriera_attiva = true
	var partita: PartitaApp = (load("res://app/partita/partita.tscn") as PackedScene).instantiate() as PartitaApp
	albero.root.add_child(partita)
	await albero.process_frame
	partita.sim.g.score = [float(partita.sim.g.target), 3.0]
	partita.sessione.a_over.call()
	await albero.process_frame
	ok("la partita e' registrata e non c'e' un titolo alla prima giornata", sv.round == 1 and (partita.sim.g.finish as Dictionary).get("title") == null)
	(partita.sim.g.finish as Dictionary)["title"] = {"text": "Campioni di Serie A", "kind": "camp"}   # come dopo la finale vinta
	partita._dopo_la_partita()
	await albero.process_frame
	ok("uscendo da una partita che vale il titolo si apre la festa", _festa(partita) != null)
	partita.queue_free()
	await albero.process_frame
	_pulisci()


func test_festa_su_ogni_schermo() -> void:
	var sv: StatoCarriera = _prepara()
	var dati: Dictionary = FestaTitolo.prepara(sv, {"text": "Campionesse dei Nationals", "kind": "us"})
	var male: Array[String] = []
	var provate: int = 0
	for notch in [false, true]:
		Layout.forzati = {"left": 48, "top": 0, "right": 48, "bottom": 20} if notch else {}
		for ris in Layout.RISOLUZIONI:
			if notch and ris.x < 800:
				continue
			var vp: SubViewport = SubViewport.new()
			vp.size = ris
			albero.root.add_child(vp)
			var coppa: SchermataCoppa = SchermataCoppa.new(dati)
			vp.add_child(coppa)
			await albero.process_frame
			await albero.process_frame
			var utile: Rect2 = Rect2(48 if notch else 0, 0, ris.x - (96 if notch else 0), ris.y - (20 if notch else 0))
			for c in coppa.find_children("*", "Button", true, false) + coppa.find_children("*", "Label", true, false):
				if not utile.grow(1.0).encloses((c as Control).get_global_rect()):
					male.append("%dx%d%s: %s fuori %s" % [ris.x, ris.y, " col notch" if notch else "", (c as Control).get_class(), str((c as Control).get_global_rect())])
			if coppa.larghezza < ScenaCoppa.LARGO_MIN or coppa.larghezza > ScenaCoppa.LARGO_MAX:
				male.append("larghezza del disegno %d" % coppa.larghezza)
			provate += 1
			vp.queue_free()
			await albero.process_frame
	Layout.forzati = {}
	ok("%d impaginazioni della festa: titolo, squadra e «Continua» restano nello spazio utile" % provate, male.is_empty(), "; ".join(male.slice(0, 5)))
	_pulisci()
