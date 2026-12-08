extends Collaudo
## «Segnala un problema»: il registratore tiene solo gli ultimi secondi e fa un file nel formato della PWA senza toccare la partita; nella partita dell'app
## il tasto «!» ferma il gioco, mostra solo la segnalazione con l'indirizzo e condivide il file; la stessa voce sta nel menu di pausa.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


const PROVA: String = "user://prova_segnala/"


func test_segnala() -> void:
	Condivisione.cartella = PROVA
	var inviati: Array = []
	Condivisione.prova_condividi = func(p: String, _m: String, _t: String) -> String:
		inviati.append(p)
		return ""
	# i Primi passi fermerebbero la partita (e allora non si registra niente): spenti, in un file a parte
	DirAccess.make_dir_recursive_absolute(PROVA)
	PrimiPassi.percorso = PROVA + "primi_passi.json"
	PrimiPassi.spento = true
	PrimiPassi.salva()
	var s: PartitaApp = (load("res://app/partita/partita.tscn") as PackedScene).instantiate() as PartitaApp
	albero.root.add_child(s)
	s.set_process(false)   # prima del primo fotogramma: con una macchina carica registrerebbe gia' un'istantanea
	await albero.process_frame
	s.sim.rng = Rng.new(7)   # sempre la stessa partita
	var reg: RegistroSegnalazione = s.segnalazione.registro
	uguale("senza niente da salvare lo dice", "Niente da salvare: gioca qualche secondo e riprova.", reg.salva({}))
	reg.immagine = func() -> Image:
		var img: Image = Image.create(640, 300, false, Image.FORMAT_RGBA8)
		img.fill(Color.DARK_GREEN)
		return img
	s.sim.g.auto = true
	for i in 1500:   # 25 secondi di gioco
		if s.sim.g.mode == "cine":
			s.sessione.comando("stacco_salta")
		s.sim.g.scheme_open = false
		s._process(1.0 / 60.0)
	var durata: float = reg.buf[-1]["w"] - reg.buf[0]["w"]
	ok("tiene gli ultimi quindici secondi", durata > 12.0 and durata <= 15.1, str(durata))
	ok("circa dieci istantanee al secondo", reg.buf.size() > durata * 8.0 and reg.buf.size() <= durata * 10.0 + 2.0, str(reg.buf.size()))
	ok("con il filmato rimpicciolito", not reg.film.is_empty() and (reg.film[0]["img"] as Image).get_width() <= 420)
	# il «!» ferma il gioco solo a disco fermo o in gioco, non durante salti, tuffi e replay (come nella PWA): si va avanti fin li'
	for i in 1200:
		if (s.sim.g.mode == "play" or s.sim.g.mode == "ready") and not s.pannelli.aperto():
			break
		if s.sim.g.mode == "cine":
			s.sessione.comando("stacco_salta")
		s.sim.g.scheme_open = false
		s._process(1.0 / 60.0)
	var prima: String = var_to_str([s.sim.g.score, s.sim.g.disc, s.sim.t[0][0].x, s.sim.rng.get("a")])
	(s.hud.find_child("segnala", true, false) as Button).pressed.emit()
	ok("il tasto «!» ferma la partita", s.pannelli.aperto() and s.sim.g.paused == true)
	await albero.process_frame
	await albero.process_frame
	await albero.process_frame
	ok("e condivide il file", inviati.size() == 1 and FileAccess.file_exists(str(inviati[0])), str(inviati))
	uguale("la partita non e' cambiata", prima, var_to_str([s.sim.g.score, s.sim.g.disc, s.sim.t[0][0].x, s.sim.rng.get("a")]))
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(inviati[0])))
	ok("il formato e' quello della PWA", d is Dictionary and d["kind"] == "segnalazione" and int(d["v"]) == 2 and d["fr"].size() == reg.buf.size())
	ok("quattordici giocatori, ognuno con le sue statistiche", d["giocatori"].size() == 14 and d["fr"][-1]["p"].size() == 14 and not d["giocatori"].values()[0]["s"].is_empty())
	ok("le immagini sono JPEG in base64", str(d["film"][0]["img"]).begins_with("data:image/jpeg;base64,") and str(d["foto"]).begins_with("data:image/jpeg;base64,"))
	var contatto: Label = s.pannelli.find_child("contatto", true, false) as Label
	ok("il «!» apre solo la segnalazione, con l'indirizzo a cui scrivere", not s.pannelli.in_pausa() and contatto != null and contatto.text == SegnalazionePartita.CONTATTO and s.pannelli.find_child("scrivi_email", true, false) != null and s.pannelli.find_child("segnala_problema", true, false) == null)
	(s.pannelli.find_child("riprendi", true, false) as Button).pressed.emit()
	ok("«Riprendi» chiude e fa ripartire", not s.pannelli.aperto() and s.sim.g.paused != true)
	s.pannelli.apri_pausa()
	var voce: Button = s.pannelli.find_child("segnala_problema", true, false) as Button
	ok("la voce sta nel menu di pausa", voce != null)
	voce.pressed.emit()
	await albero.process_frame
	await albero.process_frame
	await albero.process_frame
	uguale("e condivide di nuovo", 2, inviati.size())
	s.queue_free()
	await albero.process_frame
	Condivisione.prova_condividi = Callable()
	Condivisione.cartella = Condivisione.CARTELLA
	PrimiPassi.percorso = PrimiPassi.PERCORSO
	PrimiPassi.carica()
	for f in DirAccess.get_files_at(PROVA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROVA + f))
