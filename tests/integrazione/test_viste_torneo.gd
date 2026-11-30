extends Collaudo
## Le viste del Campionato per le carriere USA (Conference, Play-in, Nationals, Ranking nazionale) e l'EUCF (gironi e tabellone): dopo una stagione simulata mostrano i dati veri
## del campionato e si aprono senza errori.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		if not e.is_queued_for_deletion():
			out.append((e as Label).text)
	return out


func _nuova(nome: String) -> StatoCarriera:
	ArchivioCarriera.cartella = "user://prova_viste_torneo/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.nuova(nome, 1)
	fumetti_gia_visti(CarrieraApp.sv)
	return CarrieraApp.sv


func _apri() -> Control:
	var s: Control = (load("res://app/schermate/carriera_campionato.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(s)
	return s


func _scheda(s: Control, chiave: String) -> Array[String]:
	(s.find_child("linguetta_%s" % chiave, true, false) as Button).pressed.emit()
	return _testi(s)


func _chiudi(s: Node) -> void:
	s.queue_free()
	await albero.process_frame


## PWA: 33-elimina-carriera.js e 22-esonero.js.
func test_slot_ed_esonero() -> void:
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence")
	sv.d["fired"] = {"team": sv.team, "s": 1, "r": 0, "offers": EconomiaPartita.fired_offers(sv)}
	CarrieraApp.salva()
	var casa: Control = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(casa)
	await albero.process_frame
	await albero.process_frame
	var offerta: String = sv.d["fired"]["offers"][0]
	ok("l'esonero dice chi ti manda via e la forza dei club offerti", _testi(casa).has("%s ti ha esonerato" % sv.team) and casa.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.begins_with(offerta + " · ") and b.text.contains("· forza ")), "; ".join(_testi(casa)))
	await _chiudi(casa)
	var slot: SchermataCarrieraSlot = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate() as SchermataCarrieraSlot
	albero.root.add_child(slot)
	await albero.process_frame
	(slot.find_child("sostituisci_1", true, false) as Button).pressed.emit()
	ok("su uno slot occupato «Nuova carriera» chiede conferma", _testi(slot).has("Sostituire la carriera nello slot 1?") and not ArchivioCarriera.elenco()[0].is_empty())
	await _chiudi(slot)
	slot = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate() as SchermataCarrieraSlot
	albero.root.add_child(slot)
	await albero.process_frame
	(slot.find_child("elimina_1", true, false) as Button).pressed.emit()
	ok("eliminare chiede conferma con il nome della squadra", _testi(slot).has("La carriera di %s e la sua copia precedente verranno eliminate definitivamente." % sv.team))
	for b in slot.find_children("*", "Button", true, false):
		if (b as Button).text == "Elimina carriera" and b.name != "elimina_1":
			(b as Button).pressed.emit()
			break
	await albero.process_frame
	ok("confermata, lo slot si libera e la carriera non resta in memoria", ArchivioCarriera.elenco()[0].is_empty() and not CarrieraApp.attiva() and _testi(slot).has("Carriera eliminata."))
	await _chiudi(slot)


func test_conference_nationals_e_ranking() -> void:
	var sv: StatoCarriera = _nuova("New York PoNY")
	var U: Dictionary = sv.d["us"]
	var camp: Control = _apri()
	await albero.process_frame
	var testi: Array[String] = _testi(camp)
	ok("la tua Conference con i posti ai Nationals", testi.any(func(t: String) -> bool: return t.contains("ai Nationals")) and testi.any(func(t: String) -> bool: return t.begins_with("▶ New York PoNY  ")), "; ".join(testi.slice(0, 14)))
	var altra: String = StagioneUsa.ck().filter(func(c: String) -> bool: return c != U["cf"])[0]
	testi = _scheda(camp, altra)
	ok("le altre Conference si guardano", testi.any(func(t: String) -> bool: return t.begins_with(StagioneUsa.conf_name(altra) + ", stagione 1")) and testi.any(func(t: String) -> bool: return t.begins_with(str(U["conf"][altra][0]) + "  ")))
	testi = _scheda(camp, "nat")
	ok("prima della fine non si conoscono i qualificati", testi.has("I qualificati si conoscono alla fine della stagione regolare."))
	testi = _scheda(camp, "rank")
	ok("il ranking ha tutti i 48 club", testi.filter(func(t: String) -> bool: return t.begins_with("48. ")).size() == 1 and testi.has("Ranking nazionale"))
	await _chiudi(camp)
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 60:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	camp = _apri()
	await albero.process_frame
	ok("a stagione finita si apre sui Nationals, con tabellone e gironi", camp.find_child("tabellone", true, false) != null and _testi(camp).has("Girone D") and _testi(camp).has("Finale"))
	ok("con il campione", _testi(camp).has("Campione degli Stati Uniti: %s" % U["nat"]["champ"]))
	testi = _scheda(camp, "conf")
	ok("i Play-in della Conference restano visibili", not (U["pin"] is Dictionary and U["pin"].has(U["cf"])) or testi.has("Play-in · %s" % StagioneUsa.conf_name(U["cf"])))
	await _chiudi(camp)
	CarrieraApp.chiudi()


func test_eucf() -> void:
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence")
	sv.d["euUnlocked"] = true
	sv.d["eu"] = Eucf.new_eu(sv, sv.season)
	sv.d["event"] = "eu"
	var camp: Control = _apri()
	await albero.process_frame
	var testi: Array[String] = _testi(camp)
	ok("l'EUCF si apre sui suoi quattro gironi", testi.has("EUCF · stagione 1") and testi.has("Girone A") and testi.has("Girone D"), "; ".join(testi.slice(0, 14)))
	ok("e il sorteggio resta salvato", sv.d["eu"].get("nat") is Dictionary)
	var n: int = 0
	while sv.d["eu"]["state"] == "on" and n < 12:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	await _chiudi(camp)
	camp = _apri()
	await albero.process_frame
	ok("a torneo finito c'e' il tabellone con il campione", camp.find_child("tabellone", true, false) != null and _testi(camp).any(func(t: String) -> bool: return t.begins_with("Campione d’Europa: ")), "; ".join(_testi(camp).slice(0, 14)))
	await _chiudi(camp)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
