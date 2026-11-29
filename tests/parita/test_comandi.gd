extends Collaudo
## Parita' della partita GIOCATA con la PWA (condizione C2 del cancello G3; piano, sezione 6.5): un giocatore automatico ha giocato contro l'IA
## nella PWA con i veri gestori dei comandi (lancio, chiamate, pull a tempo, difesa manuale e saltata, tuffo, scene a tempo, replay, pausa, timeout,
## meta simulata, superpoteri). Godot ricarica lo stato iniziale, rigioca la stessa registrazione con SessioneMotore e deve dare lo stesso
## riassunto ogni 10 fotogrammi e alla fine lo stesso stato intero. Riferimenti: tests/riferimenti/comandi.json (tools/parita/genera-comandi.js).

var _r: Dictionary


func area() -> String:
	return "motore"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		var alt: String = OS.get_environment("COMANDI")   # prova densa fuori dal repository (tools/parita/genera-comandi.js --denso)
		if alt != "":
			var json: JSON = JSON.new()
			json.parse(FileAccess.get_file_as_string(alt))
			_r = Dati.decodifica((json.data as Dictionary)["dati"])
		else:
			_r = Riferimenti.carica("comandi")
	return _r


## Rigioca una partita registrata; restituisce gli errori (vuoto = identica).
func _rigioca(p: Dictionary) -> Array[String]:
	var male: Array[String] = []
	var nome: String = p["config"]["nome"]
	var sim: MatchSim = StatoMotore.carica(p["stato"])
	var errori: Array = sim.get_meta("errori_caricamento")
	if not errori.is_empty():
		male.append("%s: stato iniziale non caricato (%s)" % [nome, str(errori.slice(0, 3))])
		sim.chiudi()
		return male
	if StatoMotore.impronta(StatoMotore.albero(sim)) != p["impronta_inizio"]:
		male.append("%s: stato iniziale diverso" % nome)
		sim.chiudi()
		return male
	var sessione: SessioneMotore = SessioneMotore.new(sim)
	var rip: RiproduttoreIngressi = RiproduttoreIngressi.new(sessione)
	var fotogrammi: Array = RiproduttoreIngressi.espandi(p["fotogrammi"])
	var ogni: int = int(_ref()["ogni"])
	var tracce: Array = p["tracce"]
	for i in fotogrammi.size():
		rip.esegui(fotogrammi[i])
		if (i + 1) % ogni == 0 and StatoMotore.riassunto(sim) != int(tracce[(i + 1) / ogni - 1]):
			male.append("%s: diverso al fotogramma %d (modo %s)" % [nome, i + 1, sim.g.mode])
			break
	if male.is_empty():
		if fotogrammi.size() != int(p["n"]):
			male.append("%s: %d fotogrammi invece di %d" % [nome, fotogrammi.size(), p["n"]])
		if not Riferimenti.uguali(sim.g.score, p["punteggio"]) or sim.g.mode != p["modo"]:
			male.append("%s: punteggio %s (%s) invece di %s (%s)" % [nome, str(sim.g.score), sim.g.mode, str(p["punteggio"]), p["modo"]])
		if not Riferimenti.uguali(sim.g.st, p["st"]):
			male.append("%s: statistiche diverse" % nome)
		if sim.rng.stato() != int(p["rng_fine"]):
			male.append("%s: stato del caso diverso" % nome)
		if StatoMotore.impronta(StatoMotore.albero(sim)) != p["impronta_fine"]:
			male.append("%s: stato finale diverso" % nome)
	sessione.chiudi()
	return male


func test_partite_giocate() -> void:
	var male: Array[String] = []
	var comandi: Dictionary = {}
	for p in _ref()["partite"]:
		male.append_array(_rigioca(p))
		for k in p["conta"]:
			comandi[k] = int(comandi.get(k, 0)) + int(p["conta"][k])
	ok("%d partite giocate con i comandi identiche alla PWA (%d tipi di comando, %d comandi)" % [_ref()["partite"].size(), comandi.size(), _somma(comandi)],
		male.is_empty(), "; ".join(male.slice(0, 6)))


## Tutti i comandi di SessioneMotore.COMANDI compaiono almeno una volta nelle partite registrate: un comando mai provato non e' verificato.
func test_copertura_comandi() -> void:
	const NON_USATI: Dictionary = {}
	var visti: Dictionary = {}
	for p in _ref()["partite"]:
		for k in p["conta"]:
			visti[k] = true
	var mancano: Array[String] = []
	for k in SessioneMotore.COMANDI:
		if not visti.has(k) and not NON_USATI.has(k):
			mancano.append(k)
	ok("ogni comando del giocatore e' provato contro la PWA", mancano.is_empty(), "mai provati: " + ", ".join(mancano))


func _somma(d: Dictionary) -> int:
	var n: int = 0
	for k in d:
		n += int(d[k])
	return n
