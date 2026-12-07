extends Collaudo
## Fumetti, «Consiglio» e conferenza stampa nelle schermate della carriera: si aprono quando devono, una volta sola, e le risposte entrano nella carriera salvata.

const HOME: String = "res://app/schermate/carriera_home.tscn"


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _pulsante(radice: Node, inizio: String) -> Button:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio) and not e.is_queued_for_deletion():
			return e as Button
	return null


func _premi(radice: Node, inizio: String) -> bool:
	var b: Button = _pulsante(radice, inizio)
	if b == null:
		return false
	b.pressed.emit()
	return true


func _scritto(radice: Node, testo: String) -> bool:
	return radice.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(testo) and l.is_visible_in_tree())


func _apri(percorso: String) -> Control:
	var s: Control = _scena(percorso)
	await albero.process_frame
	await albero.process_frame
	return s


func _chiudi(s: Control) -> void:
	s.queue_free()
	await albero.process_frame


func test_fumetti_consiglio_e_conferenza() -> void:
	ArchivioCarriera.cartella = "user://prova_consigli/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	# la schermata principale: prima il fumetto, poi lo sponsor
	var home: Control = await _apri(HOME)
	ok("alla prima visita c'e' il fumetto, con «Scopri di più» e «OK»", _scritto(home, "Tocca «Inizia partita»") and _pulsante(home, "Scopri di più") != null and _pulsante(home, "OK") != null)
	ok("la scelta dello sponsor aspetta", not _scritto(home, "Gli sponsor della stagione"))
	_premi(home, "OK")
	await albero.process_frame
	ok("chiuso il fumetto arriva lo sponsor", _scritto(home, "Gli sponsor della stagione"))
	ok("tre contratti, ognuno col suo cartellone", home.find_children("sponsor_*", "Button", true, false).size() == 3 and home.find_children("striscia_sponsor*", "PanelContainer", true, false).size() == 3)
	await _chiudi(home)
	sv.d["sp"] = null
	sv.d["evt"] = null
	home = await _apri(HOME)
	ok("il fumetto non torna", _pulsante(home, "Scopri di più") == null)
	# la finestra «Consiglio»
	GuscioCarriera.salto_consiglio = 0
	(home.find_child("consiglio", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("«Consiglio» dice la cosa piu' utile adesso", _scritto(home, Consigli.testo(sv, 0)), Consigli.testo(sv, 0))
	_premi(home, "Un altro")
	await albero.process_frame
	ok("«Un altro» passa al seguente", _scritto(home, Consigli.testo(sv, 1)), Consigli.testo(sv, 1))
	await _chiudi(home)
	# la conferenza stampa dopo una partita larga
	var rivale: String = (sv.d["mem"][sv.sr] as Array).filter(func(n: String) -> bool: return n != sv.team)[0]
	CarrieraApp.stampa = ConferenzaStampa.contesto(sv, true, 7, 1, rivale)
	sv.mor = 60.0
	home = await _apri(HOME)
	ok("al ritorno dalla partita c'e' la conferenza stampa con tre risposte e «Salta»", _scritto(home, "Conferenza stampa") and ["Squadra", "Tifosi", "Giocatore"].all(func(t: String) -> bool: return _scritto(home, t)) and home.find_children("risposta_*", "Button", true, false).size() == 3 and _pulsante(home, "Salta") != null)
	(home.find_child("risposta_0", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la risposta ha il suo effetto", sv.mor == 62.0 and _scritto(home, "Morale +2"), str(sv.mor))
	uguale("ed e' salvata nello slot", 62.0, (ArchivioCarriera.carica(1)["stato"] as StatoCarriera).mor)
	_premi(home, "OK")
	await _chiudi(home)
	home = await _apri(HOME)
	ok("la conferenza non si ripete", not _scritto(home, "Conferenza stampa"))
	await _chiudi(home)
	CarrieraApp.stampa = ConferenzaStampa.contesto(sv, false, 1, 7, rivale)
	home = await _apri(HOME)
	_premi(home, "Salta")
	await albero.process_frame
	ok("«Salta» non cambia niente", sv.mor == 62.0 and not _scritto(home, "Conferenza stampa"), str(sv.mor))
	await _chiudi(home)
	# le altre schermate: un fumetto ciascuna, e il mercato nuovo diventa visto
	sv.d["mkN"] = 3
	sv.d["mkSeen"] = 2
	for v in [["carriera_rosa", "roster"], ["carriera_mercato", "market"], ["carriera_club", "club"], ["carriera_allenamento", "train"], ["carriera_campionato", "event"]]:
		var s: Control = await _apri("res://app/schermate/%s.tscn" % v[0])
		ok("il fumetto di %s" % v[0], _scritto(s, str(Consigli.TIPS[v[1]]).left(30)))
		await _chiudi(s)
	ok("aperto il mercato, il rinnovo e' visto", not Consigli.mercato_nuovo(sv))
	uguale("i fumetti visti restano nella carriera", 6, (sv.d["tips"] as Dictionary).size())
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)


## PWA: le ultime righe di startMatch. Gli schemi nella primissima partita (senza Primi passi), il cartello nelle partite che contano.
func test_schemi_e_presentazione_prima_del_pull() -> void:
	ArchivioCarriera.cartella = "user://prova_pull/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	fumetti_gia_visti(sv)
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima_di_noi: bool = bool(imp.ottieni("suggerimenti"))
	imp.imposta("suggerimenti", false)
	var partita: Control = await _partita()
	ok("nella primissima partita si aprono gli schemi con il rimando alla guida", _scritto(partita, "Nelle prime partite il gioco si ferma per darti qualche consiglio"))
	await _chiudi(partita)
	sv.d["riv"] = GiroStagione.next_match(sv)["name"]
	partita = await _partita()
	ok("il derby si presenta con il cartello", _scritto(partita, "Derby") and partita.find_child("si_gioca", true, false) != null and bool(partita.get("sim").g.scheme_open))
	(partita.find_child("si_gioca", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("«Si gioca» toglie il cartello e fa partire il campo", partita.find_child("presentazione", true, false) == null and not bool(partita.get("sim").g.scheme_open))
	await _chiudi(partita)
	imp.imposta("suggerimenti", prima_di_noi)
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func _partita() -> Control:
	PartitaApp.carriera_attiva = true
	return await _apri("res://app/partita/partita.tscn")


## Il tasto «?» delle schermate della carriera (nella schermata Partita la voce «Guida» del «Menu») apre la Guida (scheda Carriera) al punto che riguarda la schermata, senza lasciarla.
func test_guida_dalle_schermate() -> void:
	ArchivioCarriera.cartella = "user://prova_aiuto/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	fumetti_gia_visti(CarrieraApp.sv)
	Sponsor.sp_choose(CarrieraApp.sv, 1)   # senza, la schermata principale lo chiede in una finestra
	var male: Array = []
	for v in [["carriera_home", ""], ["carriera_rosa", "Rosa"], ["carriera_allenamento", "Allenamenti"], ["carriera_mercato", "Mercato"], ["carriera_club", "Strutture"], ["carriera_campionato", "Campionati"]]:
		var sc: Control = _scena("res://app/schermate/%s.tscn" % v[0])
		await albero.process_frame
		var b: Button = sc.find_child("aiuto", true, false) as Button
		if v[0] == "carriera_home":   # la schermata Partita non ha il «?»: la Guida sta nel «Menu», come nella web
			(sc.find_child("menu", true, false) as Button).pressed.emit()
			await albero.process_frame
			b = _pulsante(sc, "Guida")
		if b == null:
			male.append(v[0] + ": manca il tasto")
		else:
			b.pressed.emit()
			await albero.process_frame
			var g: SchermataGuida = sc.get_node_or_null("Guida") as SchermataGuida
			if g != null and v[1] != "":
				for i in 300:
					if g.voce_di(v[1]) != null:
						break
					await albero.process_frame
			if g == null or g.scheda != 5:
				male.append(v[0] + ": la guida non si apre sulla scheda Carriera")
			elif v[1] != "" and g.voce_di(v[1]) == null:
				male.append(v[0] + ": nessuna voce comincia con " + v[1])
			else:
				for x in g.find_children("*", "Button", true, false):
					if (x as Button).text == "Chiudi":
						(x as Button).pressed.emit()
						break
				await albero.process_frame
				if sc.get_node_or_null("Guida") != null:
					male.append(v[0] + ": «Chiudi» non toglie la guida")
		sc.queue_free()
		await albero.process_frame
	ok("dalle sei schermate il «?» (o «Menu» › «Guida») apre la Guida al punto giusto e «Chiudi» la toglie", male.is_empty(), "; ".join(male))
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
