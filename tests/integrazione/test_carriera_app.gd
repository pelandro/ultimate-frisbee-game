extends Collaudo
## Il giro della carriera nell'app: gli slot, la scelta della squadra, la schermata principale, una partita giocata fino alla fine (il risultato entra nella carriera e si salva) e la riapertura dello slot.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return out


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append((e as Button).text)
	return out


func test_giro_della_carriera() -> void:
	ArchivioCarriera.cartella = "user://prova_carriera_app/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	# slot vuoti
	var slot: Control = _scena("res://app/schermate/carriera_slot.tscn")
	await albero.process_frame
	uguale("tre slot liberi, tre «Nuova carriera»", 3, _pulsanti(slot).filter(func(t: String) -> bool: return t == "Nuova carriera").size())
	slot.queue_free()
	# scelta della squadra
	CarrieraApp.slot = 2
	var squadra: Control = _scena("res://app/schermate/carriera_squadra.tscn")
	await albero.process_frame
	ok("la Serie C ha i suoi club con la forza", _pulsanti(squadra).any(func(t: String) -> bool: return t.begins_with("BFD La Fotta Offence · forza ")) or _pulsanti(squadra).any(func(t: String) -> bool: return t.contains(" · forza ")))
	squadra.queue_free()
	# inizio e schermata principale
	CarrieraApp.nuova("BFD La Fotta Offence", 2)
	ok("la carriera e' attiva e salvata nello slot 2", CarrieraApp.attiva() and ArchivioCarriera.esiste(2) and not ArchivioCarriera.esiste(1))
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	var t: Array[String] = _testi(casa)
	ok("la schermata principale mostra la squadra e la prossima partita", t.any(func(x: String) -> bool: return x.begins_with("Giornata 1 di")) and t.any(func(x: String) -> bool: return x.begins_with("contro ")), "; ".join(t.slice(0, 6)))
	ok("c'e' il pulsante Gioca", _pulsanti(casa).has("Gioca"))
	casa.queue_free()
	await albero.process_frame
	# una partita fino alla fine
	PartitaApp.carriera_attiva = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	ok("la partita e' quella di carriera", partita.carriera and partita.sim.g.my_name == CarrieraApp.sv.team and str(partita.sim.g.match_label).begins_with("Giornata 1"))
	partita.sim.g.score = [float(partita.sim.g.target), 3.0]
	partita.sessione.a_over.call()
	await albero.process_frame
	uguale("la partita e' stata registrata: giornata avanti", 1, CarrieraApp.sv.round)
	ok("il riquadro finale mostra i conti della giornata", _testi(partita).has("Conti della giornata"))
	partita.queue_free()
	await albero.process_frame
	# riapertura dello slot
	var tab: Dictionary = (CarrieraApp.sv.d["tab"] as Dictionary)[CarrieraApp.sv.team]
	CarrieraApp.chiudi()
	var r: Dictionary = CarrieraApp.apri(2)
	ok("lo slot si riapre con la giornata e il risultato di prima", r["ok"] and CarrieraApp.sv.round == 1 and int(CarrieraApp.sv.d["tab"][CarrieraApp.sv.team]["w"]) == int(tab["w"]) and int(tab["w"]) == 1)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
