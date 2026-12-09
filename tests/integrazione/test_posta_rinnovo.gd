extends Collaudo
## La richiesta di rinnovo di un giocatore contento (Contratti.richieste_spontanee) nella Posta: i pulsanti dicono quanto dura e quanto costa, «Rinnova» allunga
## il contratto e chiude la decisione, «Più avanti» la chiude senza toccare il contratto, la scheda del giocatore offre il rinnovo anche con 2 stagioni che restano.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _prepara(nome_carriera: String) -> StatoCarriera:
	ArchivioCarriera.cartella = "user://prova_posta_rinnovo/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova(nome_carriera, 1)
	var sv: StatoCarriera = CarrieraApp.sv
	primi_passi_gia_fatti()
	fumetti_gia_visti(sv)
	sv.d["sgp"] = 10
	for p in sv.squad:
		p["ctr"] = 3
		p["mood"] = 0
		p["ret"] = 0
		p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 0}
		p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	sv.d["alerts"] = []
	return sv


func test_richiesta_nella_posta() -> void:
	var sv: StatoCarriera = _prepara("BFD La Fotta Offence")
	var migliori: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var a: Dictionary = migliori[0]
	var b: Dictionary = migliori[1]
	a["ctr"] = 2
	b["ctr"] = 2
	uguale("due giocatori contenti e importanti con 2 stagioni che restano chiedono il rinnovo", 2, Contratti.richieste_spontanee(sv))
	var casa: Control = (load("res://app/schermate/carriera_posta.tscn") as PackedScene).instantiate()
	albero.root.add_child(casa)
	await albero.process_frame
	await albero.process_frame
	var posta: FinestraPosta = (casa as SchermataCarrieraPosta).posta
	var rinnova: Array = posta.find_children("risposta_rinnova", "Button", true, false)
	var dopo: Array = posta.find_children("risposta_declina_rinnovo", "Button", true, false)
	uguale("per ognuno un pulsante «Rinnova» e uno «Più avanti», niente altro", 2, rinnova.size())
	uguale("...e due «Più avanti»", 2, dopo.size())
	var richiesta: Dictionary = Contratti.richiesta(sv, a)
	var testo: String = (rinnova[0] as Button).text
	ok("il pulsante dice quante stagioni e quanto aumenta lo stipendio", testo.begins_with("Rinnova · %d" % int(richiesta["anni"])) and testo.ends_with("+%d%%" % int(Js.arrotonda(float(richiesta["aumento"]) * 100.0))), testo)
	var avvisi: Array = (sv.d["alerts"] as Array).filter(func(x: Dictionary) -> bool: return x.get("act") == "rinnovo")
	var primo: Dictionary = sv.squad[RosaLinee.by_full(sv, str(avvisi[0]["full"]))]
	var secondo: Dictionary = sv.squad[RosaLinee.by_full(sv, str(avvisi[1]["full"]))]
	var stip: float = Economia.wage_of(primo)
	var restano: int = Contratti.anni(primo)
	var chiesti: int = int(Contratti.richiesta(sv, primo)["anni"])
	(rinnova[0] as Button).pressed.emit()
	await albero.process_frame
	uguale("«Rinnova» allunga il contratto degli anni chiesti", restano + chiesti, Contratti.anni(primo))
	ok("...alza lo stipendio e chiude la decisione", Economia.wage_of(primo) > stip and not Posta.al_open(sv, avvisi[0]) and Js.vero(avvisi[0]["done"]))
	var ctr2: int = Contratti.anni(secondo)
	var dopo2: Array = posta.find_children("risposta_declina_rinnovo", "Button", true, false)
	uguale("resta solo la richiesta dell'altro", 1, dopo2.size())
	(dopo2[0] as Button).pressed.emit()
	await albero.process_frame
	ok("«Più avanti» chiude la decisione e non tocca il contratto", not Posta.al_open(sv, avvisi[1]) and Contratti.anni(secondo) == ctr2 and secondo.get("rinn") == null)
	uguale("poi non c'e' piu' nessuna richiesta aperta", 0, posta.find_children("risposta_*", "Button", true, false).size())
	casa.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
