extends Collaudo
## Le schede della rosa restano complete: chi arriva dal vivaio o dai provini ha ruolo, nome e talento come gli altri; chi arriva da un'altra squadra tiene la sua storia
## (tra cui l'eta' a cui pensa di smettere, `ra`); un salvataggio con le schede incomplete delle prime prove si ripara aprendolo.


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func test_vivaio_e_provini() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(7)
	Mercato.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia("BFD La Fotta Offence", ctx, {})
	var quanti: int = sv.squad.size()
	var nuovo: Variant = GiocatoriGenerati.youth_from_academy(sv, ctx, "prov")
	ok("il ragazzo entra in rosa", nuovo is Dictionary and sv.squad.size() == quanti + 1)
	var mancano: Array = ["role", "name", "tal", "look", "hist", "aw", "ext", "nick"].filter(func(k: String) -> bool: return not nuovo.has(k))
	ok("con la scheda completa", mancano.is_empty(), str(mancano))
	ok("il ruolo e' quello della voce di rosa", nuovo.get("role") == nuovo.get("r") and ["H", "C"].has(nuovo.get("role")), str(nuovo.get("role")))


func test_la_storia_viaggia_col_giocatore() -> void:
	var voce: Dictionary = GiocatoriGenerati.gen_player(70.0, 31, "prova-storia")
	voce.merge({"ra": 33, "nk": "Razzo", "ex": 1, "hi": [[1, 68]], "mood": 2, "ti": 1}, true)
	var p: Dictionary = AvvioCarriera.da_voce_roster(voce)
	ok("eta' del ritiro, soprannome, contratto, storico, umore e titoli restano", p.get("ra") == 33 and p["nick"] == "Razzo" and p["ext"] == 1 and p["hist"] == [[1, 68]] and p["mood"] == 2 and p["ti"] == 1, str([p.get("ra"), p["nick"], p["ext"], p["hist"], p["mood"], p["ti"]]))
	ok("chi non ha ancora un'eta' del ritiro non la riceve", not AvvioCarriera.da_voce_roster(GiocatoriGenerati.gen_player(70.0, 20, "prova-nuovo")).has("ra"))


func test_salvataggio_con_schede_incomplete() -> void:
	var prima: String = ArchivioCarriera.cartella
	ArchivioCarriera.cartella = "user://prova_schede_rosa/"
	ArchivioCarriera.elimina(1)
	var ctx: ContestoCarriera = ContestoCarriera.new(11)
	Mercato.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia("BFD La Fotta Offence", ctx, {})
	var voce: Dictionary = GiocatoriGenerati.gen_player(60.0, 17, "prova-vecchia")
	voce.merge({"name": "Ragazzo", "hist": [[1, 55]], "mood": 1}, true)   # come restava in rosa: voce di rosa piu' quello che il gioco aveva aggiunto
	sv.squad.append(voce)
	ArchivioCarriera.salva(sv, 1)
	var r: Dictionary = ArchivioCarriera.carica(1)
	var p: Dictionary = r["stato"].squad.back() if r["ok"] else {}
	ok("la scheda incompleta si completa all'apertura", r["ok"] and p.get("role") == voce["r"] and p.has("tal") and p.has("look"), str(p.keys()))
	ok("quello che aveva resta", p.get("name") == "Ragazzo" and p.get("hist") == [[1, 55]] and p.get("mood") == 1, str([p.get("name"), p.get("hist"), p.get("mood")]))
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = prima
