extends Control
## Banco di prova del costo del motore della partita (cancello G1 con motore e grafica insieme, tappa M4): gioca una partita IA contro IA come il gioco vero
## (un `update` per fotogramma dello schermo) e misura quanto costa ogni fotogramma di simulazione. Il fotogramma da 60 Hz dura 16,7 ms: il motore deve
## stare ben sotto, perche' ci devono stare anche la grafica e l'interfaccia. Risultati sullo schermo e in user://banco_motore.txt.
## Si apre dalla schermata di avvio provvisoria o con l'argomento --banco-motore.

const FOTOGRAMMI: int = 3600   # un minuto di gioco

var _sim: MatchSim
var _uscita: Label
var _n: int = 0
var _tempi: PackedFloat64Array = PackedFloat64Array()
var _inizio: int = 0
var _picchi: PackedStringArray = PackedStringArray()   # i fotogrammi sopra 3 ms: servono a capire da dove vengono i picchi


func _ready() -> void:
	_uscita = Label.new()
	_uscita.position = Vector2(8, 8)
	_uscita.add_theme_color_override("font_color", Color.WHITE)
	add_child(_uscita)
	_sim = MatchSim.new()
	_sim.rng = Rng.new(2026)
	_sim.prep.prepara_test(GenerazioneRose.make_roster(66, "banco-A"), GenerazioneRose.make_roster(62, "banco-B"), {"rec": 0, "lvl": 2})
	_inizio = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var t0: int = Time.get_ticks_usec()
	_sim.punto.update(1.0 / 60.0)
	if _sim.g.mode == "half":
		_sim.punto.start_second_half()
	var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_tempi.append(dt_ms)
	if dt_ms > 3.0:
		_picchi.append("fotogramma %d: %.1f ms (modo %s)" % [_n, dt_ms, _sim.g.mode])
	_n += 1
	_uscita.text = "Motore · fotogramma %d di %d · punteggio %d-%d" % [_n, FOTOGRAMMI, _sim.g.score[0], _sim.g.score[1]]
	if _n >= FOTOGRAMMI or _sim.g.mode == "over":
		_finisci()


func _finisci() -> void:
	var ord: PackedFloat64Array = _tempi.duplicate()
	ord.sort()
	var somma: float = 0.0
	for x in ord:
		somma += x
	var media: float = somma / ord.size()
	var p95: float = ord[int(ord.size() * 0.95)]
	var massimo: float = ord[ord.size() - 1]
	var secondi: float = float(Time.get_ticks_msec() - _inizio) / 1000.0
	var testo: String = "Motore della partita · %s · %s\n%d fotogrammi di simulazione in %.1f s (%.1f FPS dello schermo)\nCosto di un fotogramma di simulazione: media %.2f ms · 95%% sotto %.2f ms · massimo %.2f ms\nCon 16,7 ms a disposizione (60 Hz): il motore usa in media il %.0f%%, nel 95%% dei casi meno del %.0f%%" % [
		OS.get_name(), RenderingServer.get_video_adapter_name(), ord.size(), secondi, ord.size() / maxf(secondi, 0.001), media, p95, massimo, media / 16.67 * 100.0, p95 / 16.67 * 100.0]
	if not _picchi.is_empty():
		testo += "\nFotogrammi sopra 3 ms: %d (primi: %s)" % [_picchi.size(), "; ".join(_picchi.slice(0, 6))]
	_uscita.text = testo
	var f: FileAccess = FileAccess.open("user://banco_motore.txt", FileAccess.WRITE)
	f.store_string(testo + "\n")
	f.close()
	_sim.chiudi()
	_sim = null
	if OS.get_cmdline_user_args().has("--esci"):
		get_tree().quit()
