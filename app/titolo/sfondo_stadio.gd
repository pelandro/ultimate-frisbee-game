class_name SfondoStadio
extends Control
## Lo stadio vuoto dietro la schermata del titolo (PWA: titleBg, 90-avvio/01-ciclo-principale.js): lo stesso disegno della partita, senza giocatori e senza nomi nelle mete,
## con tutto il campo inquadrato. La «partita» che gli serve e' finta e solo sua: non gioca e non tocca la simulazione di nessuno. Sopra c'e' il velo del menu
## (22-tema-azzurro.css, #title): azzurro in alto e in basso, due riflettori negli angoli, righe da vecchio schermo.

const INTERVALLO: float = 1.0 / 30.0

var _accumulato: float = 0.0
var _da_disegnare: bool = true
var _ridotte: bool = false
var _ricontrolla_a: int = 0
var _sim: MatchSim
var _sessione: SessioneMotore
var _cam: CameraPartita = CameraPartita.new()
var _contenitore: SubViewportContainer
var _vp: SubViewport
var _vista: VistaPartita
var _velo: Velo


class Velo:
	extends Control

	const ALTEZZE: Array[float] = [0.0, 0.34, 0.62, 1.0]
	const COLORI: Array = ["#3f5a80f0", "#3d5779b0", "#2f446340", "#1e2a3dd8"]
	var _luce: GradientTexture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1.0, 0.98, 0.86, 0.55))
		g.set_color(1, Color(1.0, 0.98, 0.86, 0.0))
		g.set_offset(1, 0.7)
		_luce = GradientTexture2D.new()
		_luce.gradient = g
		_luce.fill = GradientTexture2D.FILL_RADIAL
		_luce.fill_from = Vector2(0.5, 0.5)
		_luce.fill_to = Vector2(1.0, 0.5)
		_luce.width = 128
		_luce.height = 128

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		for i in range(ALTEZZE.size() - 1):
			var a: float = floorf(h * ALTEZZE[i])
			var b: float = floorf(h * ALTEZZE[i + 1])
			var ca: Color = Color(str(COLORI[i]))
			var cb: Color = Color(str(COLORI[i + 1]))
			draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(w, a), Vector2(w, b), Vector2(0, b)]), PackedColorArray([ca, ca, cb, cb]))
		for x in [0.1, 0.9]:   # i riflettori: ellisse 30% x 45% centrata un po' sopra il bordo
			var r: Vector2 = Vector2(w * 0.30, h * 0.45)
			draw_texture_rect(_luce, Rect2(Vector2(w * x, -h * 0.08) - r, r * 2.0), false)
		var y: float = 0.0
		while y < h:
			draw_rect(Rect2(0, y, w, 2), Color(0, 0, 0, 0.06))
			y += 4.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true


func _ready() -> void:
	_sim = MatchSim.new()
	_sim.rng = Rng.new(1)
	_sessione = SessioneMotore.new(_sim)
	_contenitore = SubViewportContainer.new()
	_contenitore.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_contenitore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenitore.stretch = false
	add_child(_contenitore)
	_vp = SubViewport.new()
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_contenitore.add_child(_vp)
	_vista = VistaPartita.new()
	_vista.solo_scenario = true
	_vp.add_child(_vista)
	_vista.prepara(_sim, _cam, _sessione.comandi)
	_velo = Velo.new()
	add_child(_velo)
	resized.connect(_ridimensiona)
	_ridimensiona()


func _exit_tree() -> void:
	if _sessione != null:
		_sessione.chiudi()
		_sessione = null


## Mette un nodo sul campo, sotto il velo del menu.
func sul_campo(nodo: Control) -> void:
	add_child(nodo)
	move_child(nodo, _velo.get_index())


## Il buffer a pixel come in partita; la camera ferma al centro del campo.
func _ridimensiona() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var dim: Dictionary = SchermoPixel.per_riquadro(size, get_viewport().get_final_transform().get_scale().y)
	var pxs: float = dim["k"]
	_vp.size = Vector2i(dim["vw"], dim["vh"])
	_contenitore.size = Vector2(dim["vw"], dim["vh"])
	_contenitore.scale = Vector2(pxs, pxs)
	_cam.dimensioni(dim["vw"], dim["vh"], 0)
	_cam.snap = true
	_cam.aggiorna(_sim.g, 0.0)
	_cam.x = (Campo.FIELD_L - _cam.vw / _cam.s) / 2.0
	_cam.cx = int(Js.arrotonda(_cam.x * _cam.s))
	_velo.position = Vector2.ZERO
	_velo.size = size
	_da_disegnare = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var ora: int = Time.get_ticks_msec()
	if ora >= _ricontrolla_a:
		var ridotte: bool = Animazioni.ridotto()
		_da_disegnare = _da_disegnare or ridotte != _ridotte
		_ridotte = ridotte
		_ricontrolla_a = ora + 1000  # su Android la lettura delle preferenze di sistema attraversa JNI
	if _ridotte:
		if _da_disegnare:
			_disegna()
		return
	var dt: float = clampf(delta, 0.0, 0.05)
	_sim.g.tick = float(_sim.g.tick) + dt   # la velocità di nuvole e pubblico resta la stessa
	_accumulato += dt
	if _da_disegnare or _accumulato >= INTERVALLO:
		_disegna()
		_accumulato = fmod(_accumulato, INTERVALLO)

func _disegna() -> void:
	_da_disegnare = false
	_vista.aggiorna()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
