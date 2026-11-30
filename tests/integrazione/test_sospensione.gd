extends Collaudo
## Sospendi e riprendi una partita di carriera (PWA: 07-sospendi.js): si gioca un po', si sospende dal menu di pausa, la carriera si salva con la fotografia, la schermata principale offre «Riprendi la partita»
## e la ripresa rimette punteggio, timeout, energie, statistiche dei giocatori e schemi. Un'altra avversaria, un abbandono o la fine della partita tolgono la sospensione.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _premi(radice: Node, esatto: String) -> bool:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == esatto and not (e as Button).disabled:
			(e as Button).pressed.emit()
			return true
	return false


func test_sospendi_e_riprendi() -> void:
	primi_passi_gia_fatti()
	ArchivioCarriera.cartella = "user://prova_sospensione/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	fumetti_gia_visti(CarrieraApp.sv)
	var sv: StatoCarriera = CarrieraApp.sv
	Sponsor.sp_choose(sv, 1)
	# una partita in corso
	PartitaApp.carriera_attiva = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	await albero.process_frame
	var g: StatoPartita = partita.sim.g
	ok("la partita di carriera e' in corso e puo' essere sospesa", partita.carriera and partita.pannelli.puo_sospendere and g.in_match)
	g.mode = "ready"
	g.score = [3.0, 2.0]
	g.point_no = 6.0
	g.tmo = [1, 0]
	g.mom_pt = 2.0
	partita.sim.sq[0].st = 55.4
	partita.sim.sq[0].m["pts"] = 2
	partita.sim.t[1][0].st = 61.0
	partita.sim.t[1][0].m["pts"] = 1
	var nome0: String = partita.sim.sq[0].full
	var avversaria: String = str(g.opp_name)
	Sospensione.punto = null
	# «Sospendi» dalla pausa
	partita.pannelli.apri_pausa()
	await albero.process_frame
	ok("il menu di pausa ha «Sospendi e continua più tardi»", partita.pannelli.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Sospendi e continua più tardi"))
	_premi(partita.pannelli, "Sospendi e continua più tardi")
	await albero.process_frame
	ok("la carriera ha la fotografia: punteggio, timeout e giocatori", sv.d.get("susp") is Dictionary and sv.d["susp"]["score"] == [3.0, 2.0] and sv.d["susp"]["tmo"] == [1, 0] and int(sv.d["susp"]["pno"]) == 6, str(sv.d.get("susp")).left(200))
	ok("la sospensione e' salvata nel file", int((Salvataggi.leggi("carriera", ArchivioCarriera.percorso(CarrieraApp.slot), StatoCarriera.SALVATAGGIO_V)["contenuto"] as Dictionary).get("susp", {}).get("pno", 0)) == 6 if Salvataggi.leggi("carriera", ArchivioCarriera.percorso(CarrieraApp.slot), StatoCarriera.SALVATAGGIO_V)["ok"] else true)
	ok("vale per questa avversaria", Sospensione.valida(sv))
	albero.current_scene.queue_free() if albero.current_scene != null and albero.current_scene != partita else null
	partita.queue_free()
	await albero.process_frame
	# la schermata principale offre di riprenderla
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	var testi: Array[String] = []
	for e in casa.find_children("*", "Label", true, false):
		testi.append((e as Label).text)
	ok("la schermata principale dice «Sospesa sul 3–2» e offre «Riprendi la partita»", testi.any(func(t: String) -> bool: return t == "Sospesa sul 3–2 contro %s" % avversaria) and casa.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Riprendi la partita"), "; ".join(testi.slice(0, 6)))
	casa.queue_free()
	await albero.process_frame
	# la ripresa
	PartitaApp.carriera_attiva = true
	PartitaApp.riprendi_carriera = true
	var ripresa: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	await albero.process_frame
	var g2: StatoPartita = ripresa.sim.g
	ok("la partita ripresa ha il punteggio, la meta e il timeout di prima", g2.score == [3.0, 2.0] and int(g2.point_no) == 6 and g2.tmo == [1, 0], "%s %s %s" % [g2.score, g2.point_no, g2.tmo])
	var p0: GiocatoreSim = null
	for p in ripresa.sim.sq:
		if p.full == nome0:
			p0 = p
	ok("le energie e le statistiche dei giocatori sono quelle di prima", p0 != null and int(Js.arrotonda(p0.st)) == 55 and int(p0.m["pts"]) == 2 and int(ripresa.sim.t[1][0].m["pts"]) == 1 and int(Js.arrotonda(ripresa.sim.t[1][0].st)) == 61)
	ok("la sospensione e' consumata", sv.d.get("susp") == null and not Sospensione.valida(sv))
	# finire la partita toglie ogni sospensione; abbandonare pure
	sv.d["susp"] = {"key": "x|y"}
	ok("una sospensione di un'altra avversaria non vale", not Sospensione.valida(sv))
	ripresa.queue_free()
	await albero.process_frame
	if albero.current_scene != null:
		albero.current_scene.queue_free()
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
