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


func test_rosa_e_decisioni() -> void:
	ArchivioCarriera.cartella = "user://prova_carriera_app/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	# la schermata principale all'inizio della stagione propone lo sponsor (finche' non si sceglie vale l'equilibrato)
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	await albero.process_frame
	ok("a inizio stagione si chiede di scegliere lo sponsor", _pulsanti(casa).any(func(t: String) -> bool: return t.contains("crediti a partita")), "; ".join(_pulsanti(casa).slice(0, 4)))
	Sponsor.sp_choose(sv, 1)
	casa.queue_free()
	await albero.process_frame
	# la rosa
	var rosa: Control = _scena("res://app/schermate/carriera_rosa.tscn")
	await albero.process_frame
	var righe: int = _pulsanti(rosa).filter(func(t: String) -> bool: return t == "A").size()
	uguale("una riga per giocatore, col pulsante della linea d'attacco", sv.squad.size(), righe)
	rosa.queue_free()
	await albero.process_frame
	# l'allenamento: una seduta di squadra riesce e si segna
	var allen: Control = _scena("res://app/schermate/carriera_allenamento.tscn")
	await albero.process_frame
	ok("l'allenamento propone gli indirizzi", _pulsanti(allen).any(func(t: String) -> bool: return t.begins_with("Recupero")) and _pulsanti(allen).any(func(t: String) -> bool: return t.begins_with("Lancio") or t.begins_with("Tecnic")), "; ".join(_pulsanti(allen).slice(0, 8)))
	allen.set("_scelta", "rec")
	allen.call("_mostra")
	await albero.process_frame
	allen.call("_avvia", sv, CarrieraApp.ctx, allen.call("_opzione", "rec"), false)
	await albero.process_frame
	ok("la seduta di squadra e' fatta e salvata", sv.d.get("tTeam", false) == true and Js.vero(sv.d.get("mor")))
	allen.queue_free()
	await albero.process_frame
	# la vendita passa dal dominio: un giocatore in meno e crediti in piu'
	var n0: int = sv.squad.size()
	var cassa0: int = sv.cash
	ok("la cessione di un giocatore riesce", VitaGiocatori.sell_player(sv, n0 - 1) and sv.squad.size() == n0 - 1 and sv.cash > cassa0)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
