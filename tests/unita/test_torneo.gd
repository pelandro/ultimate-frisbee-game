extends Collaudo
## Il torneo personalizzato (Torneo, PWA 03-torneo.js): sorteggio, turni, eliminazione e vittoria, rilettura da file.


func area() -> String:
	return "app"


func _inizio(dim: int, tipo: String = "lg") -> void:
	Torneo.percorso = "user://prova_torneo.json"
	Torneo.nuovo()
	Torneo.crea(Rng.new(7), "Grem", dim, tipo, 1, 7)


func test_sorteggio() -> void:
	for dim in [4, 8, 16]:
		_inizio(dim)
		var t: Array = Torneo.turno_corrente()
		var senza_doppi: bool = true
		for n in t:
			if t.count(n) != 1:
				senza_doppi = false
		ok("tabellone da %d squadre, la tua c'e' e nessuna ripetuta" % dim, t.size() == dim and t.has("Grem") and senza_doppi)
	_inizio(8, "grp")
	var stessa_serie: int = 0
	for n in Torneo.turno_corrente():
		if Torneo.serie_di(n) == Torneo.serie_di("Grem"):
			stessa_serie += 1
	ok("con «la serie» le avversarie vengono prima dalla tua serie", stessa_serie >= mini(8, Torneo.club().filter(func(n: String) -> bool: return Torneo.serie_di(n) == Torneo.serie_di("Grem")).size()))
	var a: Array = Torneo.turno_corrente().duplicate()
	_inizio(8, "grp")
	uguale("stesso seme, stesso tabellone", a, Torneo.turno_corrente())
	Torneo.nuovo()


func test_vittoria_e_sconfitta() -> void:
	_inizio(4)
	var rng: Rng = Rng.new(3)
	ok("l'avversario e' nel tuo incontro", Torneo.avversario() != "" and Torneo.avversario() != "Grem")
	var msg: String = Torneo.registra(rng, true, 7, 3)
	ok("vinta la semifinale: si va in finale", Torneo.attuale["st"] == "play" and Torneo.turno_corrente().size() == 2 and msg.begins_with("Si avanza: finale contro"))
	msg = Torneo.registra(rng, true, 7, 5)
	ok("vinta la finale: torneo vinto", Torneo.attuale["st"] == "won" and Torneo.attuale["champ"] == "Grem" and msg == "Avete vinto il torneo!")
	uguale("due turni registrati", 2, Torneo.attuale["res"].size())
	_inizio(8)
	msg = Torneo.registra(rng, false, 2, 7)
	ok("persi i quarti: eliminati e il torneo si chiude con un campione", Torneo.attuale["st"] == "out" and str(Torneo.attuale["champ"]) != "" and Torneo.attuale["champ"] != "Grem" and msg.begins_with("Eliminati: quarti di finale persa."))
	uguale("tutti i turni sono giocati (quarti, semifinale, finale)", 3, Torneo.attuale["res"].size())
	Torneo.nuovo()


func test_salvataggio() -> void:
	_inizio(8)
	var prima: Dictionary = Torneo.attuale.duplicate(true)
	Torneo.attuale = {}
	Torneo.carica()
	uguale("il torneo si rilegge uguale", prima["rounds"], Torneo.attuale["rounds"])
	uguale("e i numeri tornano interi", TYPE_INT, typeof(Torneo.attuale["size"]))
	var f: FileAccess = FileAccess.open(Torneo.percorso, FileAccess.WRITE)
	f.store_string('{"team": "Squadra Inventata", "rounds": [["Grem"]]}')
	f.close()
	Torneo.carica()
	ok("un torneo con un club che non esiste si scarta", Torneo.attuale.is_empty())
	Torneo.nuovo()
	ok("nuovo torneo: il file sparisce", not FileAccess.file_exists(Torneo.percorso))
	var r: Dictionary = {}
	_inizio(4)
	r = Torneo.simula_la_tua(Rng.new(11))
	ok("simulare la tua partita registra il turno", Torneo.attuale["res"].size() >= 1 and r["messaggio"] != "")
	Torneo.nuovo()
