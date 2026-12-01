extends Collaudo
## Il salvataggio di Ultimate Team (ArchivioUt): le tre squadre (computer, Real player, Superpoteri) si salvano e si riaprono uguali, restano separate, e i Superpoteri scrivono la squadra nel salvataggio di
## Real player solo se esiste; un file mancante da' lo stato iniziale.

func area() -> String:
	return "app"


func _prepara() -> void:
	ArchivioUt.cartella = "user://prova_ut/"
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)


func _chiudi() -> void:
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func _squadra(seme: int) -> Dictionary:
	var ut: Dictionary = UltimateTeam.nuovo()
	UltimateTeam.enter(ut)
	var rng: Rng = Rng.new(seme)
	while not (ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(ut, rng)
	ut["packs"] = []
	ut["coins"] = 123
	ut["stat"]["w"] = 4
	return ut


func test_salva_e_riapri() -> void:
	_prepara()
	var ut: Dictionary = _squadra(7)
	uguale("salvataggio del torneo contro il computer riuscito", OK, ArchivioUt.salva(ut))
	var r: Dictionary = ArchivioUt.carica(false, false, Rng.new(1))
	ok("la squadra del computer si riapre uguale", (r["col"] as Array).size() == (ut["col"] as Array).size() and r["sel"] == ut["sel"] and r["coins"] == 123 and int(r["stat"]["w"]) == 4 and int(r["tid"]) == 1)
	var r2: Dictionary = ArchivioUt.carica(true, false, Rng.new(1))
	ok("Real player e' un'altra squadra: parte da zero", (r2["col"] as Array).is_empty() and bool(r2["rp"]) and int(r2["coins"]) == 0)
	var vuota: Dictionary = ArchivioUt.carica(false, false, Rng.new(1))
	ok("ogni carta ha il suo Overall dopo la riapertura", (vuota["col"] as Array).all(func(c: Dictionary) -> bool: return c["ovr"] == Overall.ovr(c)))
	_chiudi()


func test_superpoteri_usano_la_squadra_di_real_player() -> void:
	_prepara()
	var reale: Dictionary = _squadra(9)
	reale["rp"] = true
	ArchivioUt.salva(reale)
	var h: Dictionary = ArchivioUt.carica(true, true, Rng.new(5))
	ok("i Superpoteri leggono i giocatori di Real player", (h["col"] as Array).size() == (reale["col"] as Array).size() and bool(h["hm"]) and h["hc"] == {})
	h["hc"] = {"lupo": 2, "tele": 1}
	h["coins"] = 77
	EroiUt.ut_hero_auto(h, Rng.new(3))
	h["col"][0]["trait"] = "xx"
	ArchivioUt.salva(h)
	var h2: Dictionary = ArchivioUt.carica(true, true, Rng.new(5))
	ok("gli eroi, i gettoni e a chi sono dati si riaprono", h2["hc"] == {"lupo": 2, "tele": 1} and int(h2["coins"]) == 77 and (h2["col"] as Array).filter(func(c: Dictionary) -> bool: return c.get("hk") != null).size() == 2, str(h2["hc"]))
	var r2: Dictionary = ArchivioUt.carica(true, false, Rng.new(5))
	ok("Real player non ha eroi ne' i gettoni dei Superpoteri", int(r2["coins"]) == 123 and (r2["col"] as Array).all(func(c: Dictionary) -> bool: return not c.has("hk")) and r2["col"][0]["trait"] == "xx")
	_chiudi()


func test_senza_squadra_real_i_superpoteri_non_la_creano() -> void:
	_prepara()
	var h: Dictionary = ArchivioUt.carica(true, true, Rng.new(1))
	h["coins"] = 5
	ArchivioUt.salva(h)
	ok("il salvataggio di Real player non nasce dai Superpoteri", not FileAccess.file_exists(ArchivioUt.percorso(ArchivioUt.TIPO_REAL)))
	_chiudi()
