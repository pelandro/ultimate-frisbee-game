class_name PartitaApp
extends Control
## La partita giocata nell'app: possiede la sessione del motore (SessioneMotore), la camera, la vista a pixel e i gesti. A ogni fotogramma fa quello che
## fa frame() della PWA (90-avvio/02-audio-ciclo.js): la sessione simula, la camera segue, la vista si ridisegna. A fine partita (o uscendo dalla scena)
## chiama SessioneMotore.chiudi() (contratto C4). Per ora parte una partita di prova con rose generate (la partita veloce con le squadre vere: tappa M6).

const BARRA_CSS: float = 28.0   # altezza della barra nera in alto in pixel logici (BAR della PWA)
const MISURA_FOTOGRAMMI: int = 3600   # misura C3: un minuto a 60 Hz

## Misura C3 del cancello G3: l'IA gioca da sola (G.auto) e si misura ogni fotogramma (motore, disegno, durata). Si accende prima di aprire la scena.
static var misura: bool = false
## Livello dello stadio per le prove (0-5); -1 = quello che viene dai nomi. Serve a misurare il caso peggiore (stadio grande).
static var livello_stadio: int = -1
## Partita veloce con le squadre vere (schermata di scelta): {a, b, rosa_a, rosa_b, d, len, s}; vuoto = la partita di prova con rose generate.
static var veloce: Dictionary = {}

var sim: MatchSim
var sessione: SessioneMotore
var cam: CameraPartita = CameraPartita.new()
var gesti: GestiPartita
var vista: VistaPartita
var viewport_gioco: SubViewport
var contenitore: SubViewportContainer
var _pxs: int = 2
var hud: HudPartita
var pannelli: PannelliPartita
var _mis: Dictionary = {}
var _hud_us: int = 0
var audio: ServizioAudio = null


func _ready() -> void:
	_crea_partita()
	_crea_vista()
	get_viewport().size_changed.connect(_ridimensiona)
	_ridimensiona()
	cam.snap = true


## Una partita di prova: due rose generate, la tua squadra la guidi tu (come startMatch con G.auto = false).
func _crea_partita() -> void:
	sim = MatchSim.new()
	sim.rng = Rng.new(2026 if misura else (int(Time.get_unix_time_from_system()) & 0x7FFFFFFF))   # nella misura C3 il seme e' fisso: due misure sono confrontabili
	var g: StatoPartita = sim.g
	var imp: Node = null if misura else get_node_or_null("/root/Impostazioni")   # le scelte del giocatore: meteo e difesa valgono dall'inizio, le scene laterali dopo
	if imp != null:
		g.opt["wind"] = bool(imp.ottieni("meteo"))
		g.opt["def"] = int(imp.ottieni("difesa"))
	if not veloce.is_empty() and not misura:
		sim.prep.avvia_veloce(veloce["a"], veloce["b"], veloce["rosa_a"], veloce["rosa_b"], int(veloce["d"]), int(veloce["len"]), int(veloce["s"]))
		g.auto = false
	else:
		sim.prep.prepara_test(GenerazioneRose.make_roster(64, "prova-A"), GenerazioneRose.make_roster(62, "prova-B"), {"rec": 0, "lvl": 1})
		g.auto = misura   # nella misura C3 gioca l'IA anche per te: nessun tocco serve
	g.opt["cine"] = not misura and (imp == null or bool(imp.ottieni("stacchi")))   # «Salti, tuffi e replay»: acceso di serie come nella PWA; nella misura C3 resta spento (nessuno tocca la barra: le misure restano confrontabili)
	g.tick = 0.0
	if veloce.is_empty() or misura:   # la partita veloce ha gia' fatto partire il punto (avvia_veloce)
		sim.schier.start_point(int(g.start_rec))
	if livello_stadio >= 0:
		g.my_name = "Pixel FC"
		g.opp_name = "Ospiti"
	Stadio.venue_now(g)   # G.vn come al primo disegno della PWA
	if livello_stadio >= 0:
		g.vn["lv"] = livello_stadio
		g.vn["tier"] = 2 if livello_stadio >= 4 else (1 if livello_stadio >= 2 else 0)
		g.vn["big"] = livello_stadio >= 4
		g.vn["fill"] = 0.85
	sessione = SessioneMotore.new(sim)
	gesti = GestiPartita.new(sessione, cam)
	audio = null if misura else get_node_or_null("/root/Audio") as ServizioAudio   # la misura C3 non suona (i tempi restano confrontabili con le precedenti); senza l'autoload (prove da riga di comando) neppure
	if audio != null:
		sim.ganci.sfx = audio.sfx
		var venue: Dictionary = Stadio.venue_now(g)
		audio.sincronizza("match", Stadio.vn_lv(venue) if g.drill == null else 0, float(venue.get("fill", 1.0)) if g.drill == null else 1.0)
	sim.ganci.menu = func() -> void: cam.snap = true
	sim.ganci.snap = func() -> void: cam.snap = true
	sim.ganci.azzera_input = gesti.azzera
	sessione.verso = func(q: GiocatoreSim) -> int: return int(vista.omini._a(q)["fc"]) if vista != null else 1


func _crea_interfaccia() -> void:
	hud = HudPartita.new()
	hud.ses = sessione
	add_child(hud)
	pannelli = PannelliPartita.new()
	pannelli.ses = sessione
	add_child(pannelli)
	hud.pausa_chiesta.connect(pannelli.apri_pausa)
	hud.schemi_chiesti.connect(func() -> void: pannelli.apri_schemi(false))
	hud.cambi_chiesti.connect(func() -> void: pannelli.apri_cambi(false))
	hud.timeout_chiesto.connect(pannelli.apri_timeout)
	pannelli.esci_dalla_partita.connect(_esci)
	sim.ganci.half = pannelli.apri_intervallo
	sessione.a_over = pannelli.apri_fine
	sessione.a_injury = func(lista: Array) -> void: pannelli.apri_cambi(true, lista)


func _crea_vista() -> void:
	contenitore = SubViewportContainer.new()
	contenitore.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	contenitore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenitore)
	viewport_gioco = SubViewport.new()
	viewport_gioco.handle_input_locally = false
	contenitore.add_child(viewport_gioco)
	vista = VistaPartita.new()
	viewport_gioco.add_child(vista)
	vista.prepara(sim, cam, sessione.comandi)
	sessione.replay.cattura = func() -> Dictionary: return vista.omini.cattura(sim)
	_crea_interfaccia()
	sessione.a_toast = func(t: Variant = null, b: Variant = null, ex: Variant = null) -> void: vista.messaggi.toast(sim.g, vista.look.get("pal", Stadio.PAL_BASE), "" if t == null else str(t), b, ex)
	sim.ganci.band = func(txt: String, durata: float, colore: String) -> void: vista.messaggi.fascia(txt, durata, colore, vista.look.get("pal", Stadio.PAL_BASE))
	sim.ganci.floater = func(txt: String, x: float, y: float, c: String, f: String) -> void: vista.messaggi.add_floater(txt, x, y, vista.look.get("pal", {}).get(c, c), f)


## PWA: resize(). Circa 224 pixel di gioco in altezza, ingrandimento intero. In Godot la finestra ha sempre un'altezza logica fissa (390,
## project.godot, «canvas_items»): l'ingrandimento si calcola su quella, la vista si ingrandisce con una scala intera senza sfumature.
func _ridimensiona() -> void:
	var sz: Vector2 = get_viewport_rect().size
	var dim: Dictionary = SchermoPixel.calcola(int(sz.x), int(sz.y))
	_pxs = dim["pxs"]
	contenitore.stretch = false
	viewport_gioco.size = Vector2i(dim["vw"], dim["vh"])
	contenitore.size = Vector2(dim["vw"], dim["vh"])
	contenitore.scale = Vector2(_pxs, _pxs)
	cam.dimensioni(dim["vw"], dim["vh"], ceili(BARRA_CSS / _pxs))
	vista.mira.pxs = _pxs
	gesti.altezza_logica = sz.y
	gesti.scala_buffer = 1.0 / _pxs


func _process(delta: float) -> void:
	if sessione == null:
		return
	var dt: float = minf(0.05, maxf(0.0, delta))
	var t0: int = Time.get_ticks_usec()
	sessione.fotogramma(dt, self)
	if misura:
		_misura(delta, Time.get_ticks_usec() - t0)
	var g: StatoPartita = sim.g
	var rp: Variant = sessione.ultimo_replay
	vista.omini.esultanze.replay_on = sessione.replay.on != null
	vista.omini.esultanze.riduci_animazioni = sessione.replay.riduci_animazioni
	if rp != null:   # renderReplay: la camera segue il disco registrato
		var fr: Dictionary = sessione.replay.interpola(rp)
		vista.replay_frame = fr
		vista.replay_etichetta = str(sessione.replay.on["lab"]) if sessione.replay.on != null else ""
		cam.aggiorna(g, dt, null, [fr["d"][0], fr["d"][1]])
	else:
		vista.replay_frame = null
		cam.aggiorna(g, dt, gesti.mira_camera())
	vista.dt_disegno = dt
	vista.cine = sessione.stacco.cine
	var dr: Variant = gesti.drag
	var h: GiocatoreSim = g.holder
	vista.gesto_mira = null
	vista.aggancio = null
	if dr != null and h != null and h.t == 0 and g.flight == null:
		gesti.sync_aim_point()
		vista.gesto_mira = {"o": dr["o"] * gesti.scala_buffer, "f": dr["f"] * gesti.scala_buffer, "dir_ok": dr["dir_ok"], "was": dr["was"], "x": dr["x"], "y": dr["y"], "fc": vista.omini._a(h)["fc"] if vista.omini._a(h)["fc"] != 0 else 1}
		if dr["dir_ok"] and not g.xtr:   # aimAssist della PWA: l'aggancio del compagno si ricalcola a ogni disegno e scrive G.snapQ
			var w: Vector2 = cam.to_world(dr["x"], dr["y"])
			vista.aggancio = sim.lanci.aim_snap(h, w.x, w.y, Js.vero(g.high))
	var dd: Variant = gesti.ddrag
	vista.elastico_difesa = [dd["o"] * gesti.scala_buffer, dd["f"] * gesti.scala_buffer] if (dd != null and dd["mv"]) else null
	vista.ingresso = {"mira": dr != null and dr["dir_ok"], "ang": dr["ang"] if dr != null else 0.0, "pow": vista.mira.aim_f, "difesa": sessione.comandi.in_defense()}
	var th: int = Time.get_ticks_usec()
	hud.aggiorna()
	_hud_us = Time.get_ticks_usec() - th
	vista.aggiorna()


# ---------------------------------------------------------------- la fonte del fotogramma (SessioneMotore.fotogramma)

func comandi_fase(n: int) -> void:
	if n == 2:
		gesti.fase2()


func mira() -> Variant:
	var g: StatoPartita = sim.g
	return gesti.mira() if (g.mode == "play" and g.holder != null and g.holder.t == 0) else (gesti.mira() if gesti.drag != null else null)


func attesa_zoom() -> bool:
	return cam.attesa_zoom(sim.g)


# ---------------------------------------------------------------- tocchi (anche il mouse, per le prove sul computer)

func _input(evento: InputEvent) -> void:
	if sessione == null or pannelli.aperto():
		return
	if (evento is InputEventMouse) and evento.device == InputEvent.DEVICE_ID_EMULATION:
		return   # il clic che Godot ricava da un tocco: il tocco e' gia' stato contato (altrimenti varrebbe come un secondo dito)
	if evento is InputEventScreenTouch:
		var t: InputEventScreenTouch = evento
		if t.pressed:
			if hud.copre(t.position):
				return   # il tocco e' su un pulsante: lo gestisce lui
			gesti.giu(t.index, t.position)
		elif t.canceled:
			gesti.annulla(t.index)
		else:
			gesti.su(t.index, t.position)
	elif evento is InputEventScreenDrag:
		var d: InputEventScreenDrag = evento
		gesti.muovi(d.index, d.position)
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m: InputEventMouseButton = evento
		if m.pressed:
			if hud.copre(m.position):
				return
			gesti.giu(100, m.position)
		else:
			gesti.su(100, m.position)
	elif evento is InputEventMouseMotion and ((evento as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		gesti.muovi(100, (evento as InputEventMouseMotion).position)


# ---------------------------------------------------------------- misura C3 (motore e grafica insieme sul telefono)

## Un fotogramma misurato: durata vera (delta), costo del motore in questo fotogramma, costo dello script del disegno del fotogramma prima.
func _misura(delta: float, motore_us: int) -> void:
	if _mis.is_empty():
		_mis = {"n": 0, "dur": PackedFloat64Array(), "mot": PackedFloat64Array(), "gra": PackedFloat64Array(), "hud": PackedFloat64Array(), "lenti": [], "t0": Time.get_ticks_msec(), "etichetta": Label.new()}
		var l: Label = _mis["etichetta"]
		l.position = Vector2(8, 34)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 4)
		add_child(l)
	var n: int = _mis["n"]
	var dur: float = delta * 1000.0
	var mot: float = motore_us / 1000.0
	var gra: float = vista.ultimo_disegno_us / 1000.0
	if n > 30:   # i primi fotogrammi caricano script e font: non contano
		_mis["dur"].append(dur)
		_mis["mot"].append(mot)
		_mis["gra"].append(gra)
		_mis["hud"].append(_hud_us / 1000.0)
		if dur > 16.7:
			var hu: float = _hud_us / 1000.0
			var causa: String = "motore" if mot > 8.0 else ("disegno" if gra > 8.0 else ("interfaccia" if hu > 4.0 else ("motore e disegno" if mot + gra + hu > 10.0 else "GPU o sistema")))
			_mis["lenti"].append("%d: %.1f ms (motore %.1f, disegno %.1f, interfaccia %.1f, modo %s) -> %s" % [n, dur, mot, gra, hu, sim.g.mode, causa])
	_mis["n"] = n + 1
	(_mis["etichetta"] as Label).text = "Misura C3 · fotogramma %d di %d" % [n, MISURA_FOTOGRAMMI]
	if n >= MISURA_FOTOGRAMMI or sim.g.mode == "over":
		_fine_misura()


static func _stat(a: PackedFloat64Array) -> Dictionary:
	var o: PackedFloat64Array = a.duplicate()
	o.sort()
	var somma: float = 0.0
	for x in o:
		somma += x
	return {"media": somma / maxi(1, o.size()), "p95": o[int(o.size() * 0.95)] if o.size() > 0 else 0.0, "max": o[o.size() - 1] if o.size() > 0 else 0.0}


func _fine_misura() -> void:
	var d: Dictionary = _stat(_mis["dur"])
	var m: Dictionary = _stat(_mis["mot"])
	var gr: Dictionary = _stat(_mis["gra"])
	var hd: Dictionary = _stat(_mis["hud"])
	var n: int = (_mis["dur"] as PackedFloat64Array).size()
	var lenti: Array = _mis["lenti"]
	var secondi: float = (Time.get_ticks_msec() - int(_mis["t0"])) / 1000.0
	var testo: String = "Misura C3 · motore e grafica insieme · %s · %s · buffer %dx%d (x%d)\n%d fotogrammi in %.1f s (%.1f FPS)\nFotogramma: media %.2f ms · 95%% sotto %.2f ms · massimo %.2f ms\nMotore: media %.2f ms · 95%% sotto %.2f ms · massimo %.2f ms\nDisegno (script): media %.2f ms · 95%% sotto %.2f ms · massimo %.2f ms\nInterfaccia (script): media %.2f ms · 95%% sotto %.2f ms · massimo %.2f ms\nScenografia: %d ridisegni, %.2f ms l'uno\nFotogrammi oltre 16,7 ms: %d (%.1f%%)" % [
		OS.get_name(), RenderingServer.get_video_adapter_name(), cam.vw, cam.vh, _pxs, n, secondi, n / maxf(secondi, 0.001), d["media"], d["p95"], d["max"], m["media"], m["p95"], m["max"], gr["media"], gr["p95"], gr["max"], hd["media"], hd["p95"], hd["max"], vista.strato_scenario.redraw_n, vista.strato_scenario.redraw_us / 1000.0 / maxf(1.0, vista.strato_scenario.redraw_n), lenti.size(), lenti.size() * 100.0 / maxi(1, n)]
	# i fotogrammi che saltano davvero un aggiornamento dello schermo (a 60 Hz uno e' 16,7 ms: sopra 20 ms se ne e' perso uno, sopra 30 ms due)
	var oltre_20: int = 0
	var oltre_30: int = 0
	for dur_f in (_mis["dur"] as PackedFloat64Array):
		if dur_f > 20.0:
			oltre_20 += 1
		if dur_f > 30.0:
			oltre_30 += 1
	testo += "\nOltre 20 ms: %d (%.1f%%) · oltre 30 ms: %d (%.1f%%)" % [oltre_20, oltre_20 * 100.0 / maxi(1, n), oltre_30, oltre_30 * 100.0 / maxi(1, n)]
	testo += "\nCampo: %d ridisegni, %.2f ms l'uno" % [vista.strato_campo.redraw_n, vista.strato_campo.redraw_us / 1000.0 / maxf(1.0, vista.strato_campo.redraw_n)]
	testo += "\nCartelloni: %d ridisegni, %.2f ms l'uno" % [vista.strato_cartelloni.redraw_n, vista.strato_cartelloni.redraw_us / 1000.0 / maxf(1.0, vista.strato_cartelloni.redraw_n)]
	for nome_b in [["Lato vicino", vista.strato_lato_vicino], ["Lato lontano", vista.strato_lato_lontano], ["Fondi", vista.strato_fondi]]:
		var nb: StratoMondo = nome_b[1]
		testo += "\n%s: %d ridisegni, %.2f ms l'uno" % [nome_b[0], nb.redraw_n, nb.redraw_us / 1000.0 / maxf(1.0, nb.redraw_n)]
	var cause: Dictionary = {}
	for r in lenti:
		var c: String = str(r).get_slice("-> ", 1)
		cause[c] = int(cause.get(c, 0)) + 1
	if not cause.is_empty():
		testo += "\nCause: %s\nPrimi: %s" % [str(cause), "; ".join(lenti.slice(0, 8))]
	var f: FileAccess = FileAccess.open("user://misura_partita.txt", FileAccess.WRITE)
	f.store_string(testo + "\n" + "\n".join(lenti) + "\n")
	f.close()
	(_mis["etichetta"] as Label).text = testo
	misura = false
	set_process(false)
	if OS.get_cmdline_user_args().has("--esci"):
		get_tree().quit()


# ---------------------------------------------------------------- uscita

func _esci() -> void:
	get_tree().change_scene_to_file("res://app/main.tscn")


func _notification(what: int) -> void:
	# la partita ti aspetta: cambi app, torni indietro o perdi il fuoco -> pausa (PWA: visibilitychange)
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if sessione != null and pannelli != null and not pannelli.aperto() and sim.g.mode != "over":
			pannelli.apri_pausa()


func _exit_tree() -> void:
	if audio != null:
		audio.ferma()
	if sessione != null:
		sessione.chiudi()   # contratto C4: la partita non resta in memoria
		sessione = null
