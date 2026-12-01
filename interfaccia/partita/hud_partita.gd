class_name HudPartita
extends Control
## L'HUD della partita: pulsante di pausa, pulsanti di gioco (schemi, cambi, simula meta, timeout, marcatura, salta), pulsanti di difesa (tuffo, handblock),
## scatto sotto uno sparo, messaggi di stato e il tasto «Salta» di scene e replay. PWA: updateHUD (20-ui/04-hud.js) e la barra di 01-campo-hud.html.
## Provvisorio nell'aspetto (il tema definitivo e i margini sicuri vengono dalla tappa M6): la logica di quando ogni pulsante compare e' quella della PWA.
## Ogni pulsante da' un comando alla sessione (SessioneMotore.comando): niente stato della partita si scrive da qui.

signal pausa_chiesta
signal segnala_chiesta   # «!»: salva gli ultimi secondi (PWA: bSeg)
signal schemi_chiesti
signal cambi_chiesti
signal timeout_chiesto

var ses: SessioneMotore
var _pausa: Button
var _segnala: Button
var _ctrl: HBoxContainer
var _schemi: Button
var _cambi: Button
var _sim_meta: Button
var _timeout: Button
var _marcatura: Button
var _salta_dif: Button
var _tuffo: Button
var _blocca: Button
var _scatto: Button
var _salta: Button
var _hint: Label
var _fase: Label
var _scatto_giu: bool = false
var _stili: Dictionary = {}   # l'ultimo stile dato a ogni pulsante: lo stile si rifa' solo quando cambia (rifarlo a ogni fotogramma costava molto)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa = TemaPixel.pulsante("II")
	ancora(_pausa, 1.0, 0.0, -62, 3, 52, 22)
	_pausa.add_theme_font_size_override("font_size", 18)
	_pausa.pressed.connect(func() -> void: pausa_chiesta.emit())
	add_child(_pausa)
	_segnala = TemaPixel.pulsante("!")
	_segnala.name = "segnala"
	ancora(_segnala, 0.0, 0.0, 10, 3, 34, 22)
	_segnala.add_theme_font_size_override("font_size", 18)
	_segnala.pressed.connect(func() -> void: segnala_chiesta.emit())
	add_child(_segnala)
	_ctrl = HBoxContainer.new()
	_ctrl.add_theme_constant_override("separation", 8)
	ancora(_ctrl, 0.0, 1.0, 12, -44, 10, 34)
	add_child(_ctrl)
	_schemi = _bottone("Schemi", func() -> void: schemi_chiesti.emit())
	_cambi = _bottone("Cambi", func() -> void: cambi_chiesti.emit())
	_sim_meta = _bottone("Simula meta", func() -> void: ses.comando("simula_meta"))
	_timeout = _bottone("Timeout", func() -> void: timeout_chiesto.emit())
	_marcatura = _bottone("", func() -> void: ses.comando("marcatura"))
	_salta_dif = _bottone("Salta ▸▸", func() -> void: ses.comando("salta_difesa"))
	# difesa: a sinistra il tuffo, a destra l'handblock (i pulsanti rotondi della PWA; qui quadrati a gradini, provvisori)
	_tuffo = _gioco("TUFFO", Vector2(-190, -78), func() -> void: ses.comando("pulsante_difesa", [true]))
	_blocca = _gioco("BLOCCA", Vector2(-118, -78), func() -> void: ses.comando("pulsante_difesa", [false]))
	_scatto = _gioco("SCATTO", Vector2(-62, -78), Callable())
	_scatto.button_down.connect(func() -> void:
		_scatto_giu = true
		ses.comando("tieni", [true]))
	_scatto.button_up.connect(func() -> void:
		_scatto_giu = false
		ses.comando("tieni", [false]))
	_salta = TemaPixel.pulsante("Salta")
	ancora(_salta, 1.0, 0.0, -150, 62, 140, 28)
	_salta.pressed.connect(_salta_scena)
	add_child(_salta)
	_hint = TemaPixel.etichetta("", 24)
	ancora(_hint, 0.5, 0.0, -140, 34, 280, 28)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color.BLACK, Color.WHITE, 2, Vector2(10, 2)))
	add_child(_hint)
	_fase = TemaPixel.etichetta("", 18, Color("#dde6f1"))
	ancora(_fase, 0.0, 0.0, 10, 30, 200, 22)
	add_child(_fase)


## Ancora un controllo a un punto dello schermo (ax, ay in 0..1) con una distanza (ox, oy) e una misura (w, h) in pixel logici.
static func ancora(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox + w
	c.offset_bottom = oy + h


func _bottone(testo: String, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo)
	b.pressed.connect(azione)
	_ctrl.add_child(b)
	return b


func _gioco(testo: String, pos: Vector2, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo)
	ancora(b, 1.0, 1.0, pos.x, pos.y, 66, 50)
	b.add_theme_font_size_override("font_size", 18)
	if azione.is_valid():
		b.button_down.connect(azione)
	add_child(b)
	return b


## Cambia lo stile di un pulsante solo se e' diverso da quello che ha gia'.
func _stile(b: Button, tipo: String) -> void:
	if _stili.get(b) != tipo:
		_stili[b] = tipo
		TemaPixel.stile_pulsante(b, tipo)


func _testo(b: Button, t: String) -> void:
	if b.text != t:
		b.text = t


func _salta_scena() -> void:
	if ses.replay.on != null:
		ses.comando("salta_replay")
	else:
		ses.comando("stacco_salta")


## True se la posizione (in pixel logici della finestra) cade su un pulsante visibile: i gesti sul campo la ignorano.
func copre(pos: Vector2) -> bool:
	for c in [_pausa, _segnala, _schemi, _cambi, _sim_meta, _timeout, _marcatura, _salta_dif, _tuffo, _blocca, _scatto, _salta]:
		var b: Control = c
		if b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	return false


## PWA: updateHUD(dt), la parte dei pulsanti e dei messaggi.
func aggiorna() -> void:
	var s: MatchSim = ses.sim
	var g: StatoPartita = s.g
	var cmd: ComandiGiocatore = ses.comandi
	var gioco: bool = g.mode == "play" or g.mode == "banner" or g.mode == "ready"
	var chiuso: bool = g.scheme_open or g.paused == true
	var visibile: bool = gioco and not g.scheme_open
	_pausa.visible = visibile and g.in_match
	_segnala.visible = g.in_match
	var in_scena: bool = g.mode == "cine" or ses.replay.on != null
	_salta.visible = in_scena and g.primi != "catchDive"
	if in_scena:
		_testo(_salta, "Salta il replay" if ses.replay.on != null else "Salta")
	var ready_ok: bool = g.mode == "ready" and g.drill == null and not Js.vero(g.primi)
	_ctrl.visible = visibile
	_schemi.visible = g.mode == "ready" and g.drill == null and (not Js.vero(g.primi) or g.primi == "schemi")
	_cambi.visible = ready_ok
	_sim_meta.visible = ready_ok
	var difesa: bool = cmd.in_defense()
	var man: bool = s.defman()
	var hb_pronto: bool = difesa and s.lanci.hb_window() != null and g.hb_att == null
	var tuffo_pronto: bool = difesa and g.dive_win != null and not g.dive_win["done"]
	_timeout.visible = visibile and s.tmo.can_timeout(0) and not chiuso and not g.auto and g.freeze <= 0.0 and g.zoom_hold != true
	_salta_dif.visible = visibile and cmd.can_skip_def()
	_marcatura.visible = visibile and difesa
	_testo(_marcatura, "Marcatura: anticipo" if int(g.dmode[0]) == 1 else "Marcatura: contenimento")
	_stile(_marcatura, "acceso" if int(g.dmode[0]) == 1 else "hud")
	_tuffo.visible = visibile and difesa and (man or tuffo_pronto)
	_blocca.visible = visibile and difesa and man
	_stile(_tuffo, "acceso" if tuffo_pronto else "hud")
	_stile(_blocca, "acceso" if hb_pronto else "hud")
	var spr: bool = g.mode == "play" and g.flight != null and Js.vero(g.flight.get("sparo")) and g.sprint != null and g.pull == null   # scatto: solo sui lanci lunghi
	_scatto.visible = visibile and spr
	if spr:
		_stile(_scatto, "acceso" if (g.hold and g.sprint["p"].st > 3.0) else "hud")
	elif _scatto_giu:
		_scatto_giu = false
	# messaggi di stato: solo il conto alla rovescia e il disco da raccogliere
	var hint: String = ""
	if g.mode == "ready" and int(g.pull_team) == 1 and not g.scheme_open:
		hint = "Pull avversario tra %d" % maxi(1, ceili(g.ready_t))
	if g.mode == "play" and g.holder != null and g.flight == null and g.walk != null and not Js.vero(g.walk.get("line")):
		hint = "Si raccoglie il disco"
	_hint.visible = visibile and hint != ""
	_hint.text = hint
	var h: GiocatoreSim = g.holder
	var owner: Variant = g.flight["team"] if g.flight != null else (h.t if h != null else null)
	var fase: String = ""
	if g.mode == "play" and g.drill == null:
		fase = "Pull" if g.pull != null else ("Attacco" if owner == 0 else ("Difesa" if owner == 1 else "Disco libero"))
	_fase.text = fase
	_fase.visible = visibile and fase != ""
