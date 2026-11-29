extends Control
## La partita giocata nell'app: possiede la sessione del motore (SessioneMotore), la camera, la vista a pixel e i gesti. A ogni fotogramma fa quello che
## fa frame() della PWA (90-avvio/02-audio-ciclo.js): la sessione simula, la camera segue, la vista si ridisegna. A fine partita (o uscendo dalla scena)
## chiama SessioneMotore.chiudi() (contratto C4). Per ora parte una partita di prova con rose generate (la partita veloce con le squadre vere: tappa M6).

const BARRA_CSS: float = 28.0   # altezza della barra nera in alto in pixel logici (BAR della PWA)

var sim: MatchSim
var sessione: SessioneMotore
var cam: CameraPartita = CameraPartita.new()
var gesti: GestiPartita
var vista: VistaPartita
var viewport_gioco: SubViewport
var contenitore: SubViewportContainer
var _pxs: int = 2
var _fine: Control = null


func _ready() -> void:
	_crea_partita()
	_crea_vista()
	get_viewport().size_changed.connect(_ridimensiona)
	_ridimensiona()
	cam.snap = true


## Una partita di prova: due rose generate, la tua squadra la guidi tu (come startMatch con G.auto = false).
func _crea_partita() -> void:
	sim = MatchSim.new()
	sim.rng = Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)
	sim.prep.prepara_test(GenerazioneRose.make_roster(64, "prova-A"), GenerazioneRose.make_roster(62, "prova-B"), {"rec": 0, "lvl": 1})
	var g: StatoPartita = sim.g
	g.auto = false
	g.opt["cine"] = false   # «Salti, tuffi e replay»: spento finche' non e' portato il disegno delle scene laterali (03-stacchi.js); nella PWA e' acceso di serie
	g.tick = 0.0
	sim.schier.start_point(int(g.start_rec))
	Stadio.venue_now(g)   # G.vn come al primo disegno della PWA
	sessione = SessioneMotore.new(sim)
	gesti = GestiPartita.new(sessione, cam)
	sim.ganci.menu = func() -> void: cam.snap = true
	sim.ganci.snap = func() -> void: cam.snap = true
	sim.ganci.azzera_input = gesti.azzera
	sessione.a_over = _mostra_fine
	sessione.verso = func(q: GiocatoreSim) -> int: return int(vista.omini._a(q)["fc"]) if vista != null else 1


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
	sessione.fotogramma(dt, self)
	var g: StatoPartita = sim.g
	if sessione.ultimo_replay == null:
		cam.aggiorna(g, dt, gesti.mira_camera())
	vista.dt_disegno = dt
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
	vista.queue_redraw()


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
	if sessione == null or _fine != null:
		return
	if (evento is InputEventMouse) and evento.device == InputEvent.DEVICE_ID_EMULATION:
		return   # il clic che Godot ricava da un tocco: il tocco e' gia' stato contato (altrimenti varrebbe come un secondo dito)
	if evento is InputEventScreenTouch:
		var t: InputEventScreenTouch = evento
		if t.pressed:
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
			gesti.giu(100, m.position)
		else:
			gesti.su(100, m.position)
	elif evento is InputEventMouseMotion and ((evento as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		gesti.muovi(100, (evento as InputEventMouseMotion).position)


# ---------------------------------------------------------------- fine partita

## HOOKS.over: il risultato e la via d'uscita (la schermata di fine partita della PWA, showOver, arriva con la tappa M5.4).
func _mostra_fine() -> void:
	var g: StatoPartita = sim.g
	_fine = VBoxContainer.new()
	_fine.set_anchors_preset(Control.PRESET_CENTER)
	var l: Label = Label.new()
	l.text = "%s  %d - %d  %s" % ["Vittoria!" if g.score[0] > g.score[1] else "Sconfitta", int(g.score[0]), int(g.score[1]), ""]
	l.add_theme_font_size_override("font_size", 28)
	_fine.add_child(l)
	var b: Button = Button.new()
	b.text = "Esci"
	b.pressed.connect(_esci)
	_fine.add_child(b)
	add_child(_fine)


func _esci() -> void:
	get_tree().change_scene_to_file("res://app/main.tscn")


func _exit_tree() -> void:
	if sessione != null:
		sessione.chiudi()   # contratto C4: la partita non resta in memoria
		sessione = null
