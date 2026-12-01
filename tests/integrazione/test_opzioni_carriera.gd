extends Collaudo
## Le opzioni della carriera: la difficolta' si vede e non si cambia, la durata scelta resta nel salvataggio e vale per la partita, ricominciare chiede conferma senza cancellare niente, e si torna alla copia precedente.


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
	var s: SchermataCarrieraOpzioni = (load("res://app/schermate/carriera_opzioni.tscn") as PackedScene).instantiate() as SchermataCarrieraOpzioni
	albero.root.add_child(s)
	await albero.process_frame
	var diff: Array = s.find_children("diff_*", "Button", true, false)
	ok("le quattro difficolta' si vedono e non si toccano", diff.size() == 4 and diff.all(func(b: Node) -> bool: return (b as Button).disabled), str(diff.size()))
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
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
