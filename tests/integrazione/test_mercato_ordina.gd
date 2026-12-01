extends Collaudo
## «Solo chi posso prendere» e «Ordina per» del Mercato (PWA: mkOnly e mkSort).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_filtro_e_ordine() -> void:
	ArchivioCarriera.cartella = "user://prova_mercato_ordina/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	PartitaCarriera.simula(sv, CarrieraApp.ctx)
	SchermataCarrieraMercato.ordine = "def"
	SchermataCarrieraMercato.solo_possibili = false
	var s: SchermataCarrieraMercato = (load("res://app/schermate/carriera_mercato.tscn") as PackedScene).instantiate() as SchermataCarrieraMercato
	albero.root.add_child(s)
	await albero.process_frame
	var mercato: Array = sv.d.get("market", [])
	ok("c'e' un mercato da provare", mercato.size() > 3, str(mercato.size()))
	uguale("senza scelte si vedono tutti, nell'ordine del mercato", range(mercato.size()), s.righe(sv, mercato))
	SchermataCarrieraMercato.ordine = "price"
	var prezzi: Array = s.righe(sv, mercato).map(func(i: int) -> int: return int(mercato[i]["price"]))
	var attesi: Array = prezzi.duplicate()
	attesi.sort()
	uguale("per prezzo dal meno caro", attesi, prezzi)
	SchermataCarrieraMercato.ordine = "ovr"
	var forze: Array = s.righe(sv, mercato).map(func(i: int) -> float: return Overall.ovr_x(mercato[i]["o"]))
	ok("per Overall dal piu' forte", range(1, forze.size()).all(func(k: int) -> bool: return forze[k - 1] >= forze[k]), str(forze))
	sv.cash = 0
	SchermataCarrieraMercato.solo_possibili = true
	ok("senza soldi resta solo chi si puo' prendere", s.righe(sv, mercato).all(func(i: int) -> bool: return Mercato.can_sign(sv, mercato[i]) == ""))
	(s.find_child("ordine_scelto", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("l'ordine si sceglie da una finestra del gioco", s.finestra_aperta() and s.find_child("per_val", true, false) != null)
	(s.find_child("per_age", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("la scelta resta", "age", SchermataCarrieraMercato.ordine)
	SchermataCarrieraMercato.ordine = "def"
	SchermataCarrieraMercato.solo_possibili = false
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
