extends Collaudo
## La scheda «Carriera» delle Impostazioni (le vecchie opzioni della carriera): c'e' solo se le Impostazioni si aprono dalla carriera; la difficolta' si cambia
## e per i Riconoscimenti conta la piu' bassa giocata nella stagione; la durata scelta resta nel salvataggio e vale per la partita; ricominciare chiede conferma
## senza cancellare niente, e si torna alla copia precedente. Uscendo, le Impostazioni tornano quelle del titolo.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_opzioni() -> void:
	ArchivioCarriera.cartella = "user://prova_opzioni/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	SchermataImpostazioni.scheda = "car"
	var dal_titolo: SchermataImpostazioni = _apri()
	albero.root.add_child(dal_titolo)
	await albero.process_frame
	ok("dal titolo la scheda «Carriera» non c'e'", dal_titolo.find_child("scheda_car", true, false) == null and SchermataImpostazioni.scheda == "game")
	ok("e non c'e' piu' la scheda «Avanzate»", dal_titolo.find_child("scheda_adv", true, false) == null and dal_titolo.find_child("scheda_gen", true, false) != null)
	dal_titolo.queue_free()
	await albero.process_frame
	SchermataImpostazioni.dalla_carriera = true
	SchermataImpostazioni.scheda = "car"
	var s: SchermataImpostazioni = _apri()
	albero.root.add_child(s)
	await albero.process_frame
	var diff: Array = s.find_children("diff_*", "Button", true, false)
	ok("le quattro difficolta' si vedono e si possono scegliere", diff.size() == 4 and diff.all(func(b: Node) -> bool: return not (b as Button).disabled), str(diff.size()))
	CarrieraApp.sv.round = 0
	(s.find_child("diff_hard", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("prima della prima giornata conta solo la nuova", CarrieraApp.sv.d["diff"] == "hard" and RiconoscimentiApp.difficolta(CarrieraApp.sv) == "hard" and not CarrieraApp.sv.d.has("diffMin"))
	CarrieraApp.sv.round = 3
	(s.find_child("diff_easy", true, false) as Button).pressed.emit()
	await albero.process_frame
	(s.find_child("diff_xtr", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("a stagione in corso vale dalla prossima partita", CarrieraApp.sv.d["diff"] == "xtr" and Forza.car_diff(CarrieraApp.sv)["ai"] == Forza.CAR_DIFF["xtr"]["ai"])
	uguale("per i Riconoscimenti conta la piu' bassa giocata", "easy", RiconoscimentiApp.difficolta(CarrieraApp.sv))
	CarrieraApp.sv.d["season"] = CarrieraApp.sv.season + 1
	uguale("nella stagione dopo conta quella scelta", "xtr", RiconoscimentiApp.difficolta(CarrieraApp.sv))
	CarrieraApp.chiudi()
	CarrieraApp.apri(1)
	ok("la difficolta' e' nel salvataggio", CarrieraApp.sv.d["diff"] == "xtr" and (CarrieraApp.sv.d["diffMin"] as Dictionary)["k"] == "easy")
	CarrieraApp.sv.round = 0
	CarrieraApp.sv.d["diff"] = "easy"
	CarrieraApp.sv.d.erase("diffMin")
	uguale("si parte da 7 mete", 7, Forza.car_len(CarrieraApp.sv))
	(s.find_child("durata_15", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("scelta la partita lunga", 15, Forza.car_len(CarrieraApp.sv))
	CarrieraApp.chiudi()
	CarrieraApp.apri(1)
	uguale("la durata e' nel salvataggio", 15, Forza.car_len(CarrieraApp.sv))
	CarrieraApp.sv.d["len"] = 11
	CarrieraApp.salva()
	(s.find_child("ripristina", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("tornare indietro chiede conferma", s.finestra_aperta() and Forza.car_len(CarrieraApp.sv) == 11)
	s.chiudi_finestra()
	uguale("la copia precedente si ripristina", "", CarrieraApp.ripristina_copia())
	uguale("e riporta la carriera com'era", 15, Forza.car_len(CarrieraApp.sv))
	(s.find_child("nuova_carriera", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("ricominciare chiede conferma e la carriera resta", s.finestra_aperta() and ArchivioCarriera.esiste(1))
	s.chiudi_finestra()
	SchermataImpostazioni.azzera()   # quello che fa l'uscita, senza cambiare schermata nella prova
	ok("uscendo le Impostazioni tornano quelle del titolo", not SchermataImpostazioni.dalla_carriera and SchermataImpostazioni.scheda == "game" and SchermataImpostazioni.ritorno == "res://app/main.tscn")
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func _apri() -> SchermataImpostazioni:
	return (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate() as SchermataImpostazioni
