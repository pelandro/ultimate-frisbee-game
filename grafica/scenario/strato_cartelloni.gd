class_name StratoCartelloni
extends Node2D
## I cartelloni a bordo campo (PWA: 20-ui/18-cartelloni.js, chiamati da drawStands e drawSideline) come strato trattenuto: stesso schema della scenografia (coordinate del
## mondo, camera tutta sua, spostato di un numero intero di pixel). Sta dopo il pubblico alla GPU, perche' i cartelloni coprono i piedi della prima fila. Due file:
## in alto, davanti alla tribuna (si vede se il bordo alto del campo e' sotto la barra), e in basso, sotto il campo (si vede se il bordo basso e' sullo schermo).
## Si ridisegna quando cambiano scala, stadio, divise, modo di gioco o tratto di campo, e quando cambia un LED (cambio di scritta, lampeggio alla meta).

const MARGINE_X: float = 30.0
const FINESTRA: float = 14.0
const ATTESA_ZOOM: int = 8
const SOGLIA_ZOOM: float = 0.04
const SOTTO_CAMPO: int = 14   # la fila in basso sta 14 pixel sotto il bordo del campo

var vista: VistaPartita
var cam_sc: CameraPartita = CameraPartita.new()
var scena: Scena = Scena.new()
var cartelloni: Cartelloni
var _chiave: Array = []
var _firma: PackedInt32Array = PackedInt32Array()
var _s_disegnata: float = 0.0
var _attesa: int = 0
var _x_lo: float = -1e9
var _x_hi: float = 1e9
var _alta: bool = false
var _bassa: bool = false
var _pool: Array[NodoRitaglio] = []
var redraw_n: int = 0
var redraw_us: int = 0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scena.cam = cam_sc
	cartelloni = Cartelloni.new(scena)


## Dal ciclo dell'app, dopo l'aggiornamento della camera.
func aggiorna() -> void:
	var cam: CameraPartita = vista.cam
	var g: StatoPartita = vista.sim.g
	var alta: bool = cam.oyi > cam.bar                              # come drawStands: se il bordo alto del campo e' sotto la barra c'e' qualcosa da vedere
	var bassa: bool = cam.syw(Campo.FIELD_W) <= cam.vh              # come drawSideline: if(y1>VH)return
	if not alta and not bassa:
		visible = false
		_alta = false
		_bassa = false
		return
	visible = true
	var cambia: bool = alta != _alta or bassa != _bassa
	_alta = alta
	_bassa = bassa
	var in_zoom: bool = cam.z_p < 1.0 or absf(cam.dz) > 0.0005
	if absf(cam.s - _s_disegnata) > 1e-6:
		if in_zoom and _s_disegnata > 0.0 and (absf(cam.s - _s_disegnata) < SOGLIA_ZOOM * _s_disegnata or _attesa < ATTESA_ZOOM):
			_attesa += 1
		else:
			cambia = true
	var k: Array = [vista._chiave_look, g.mode == "banner", g.in_match, int(g.wx)]
	if k != _chiave:
		_chiave = k
		cambia = true
	var visibile_m: float = cam.vw / cam.s
	if cam.x < _x_lo + 4.0 or cam.x + visibile_m > _x_hi - 4.0:
		cambia = true
	if cambia:
		_attesa = 0
		_s_disegnata = cam.s
		var c: CameraPartita = cam_sc
		c.s = cam.s
		c.bar = 0
		c.cx = int(Js.arrotonda(-MARGINE_X * cam.s))
		c.oyi = int(StratoScenario.ALTEZZA_SOPRA)
		c.vw = int(ceil((Campo.FIELD_L + 2.0 * MARGINE_X) * cam.s))
		c.vh = int(StratoScenario.ALTEZZA_SOPRA + ceil((Campo.FIELD_W + 40.0) * cam.s))
		_x_lo = cam.x - FINESTRA
		_x_hi = cam.x + visibile_m + FINESTRA
	_prepara()
	var f: PackedInt32Array = cartelloni.firma(alta, bassa)
	if f != _firma:
		_firma = f
		cambia = true
	if cambia:
		queue_redraw()
	scale = Vector2(cam.s / _s_disegnata, 1.0)
	position = Vector2(int(Js.arrotonda(-MARGINE_X * cam.s)) - cam.cx, cam.oyi - int(StratoScenario.ALTEZZA_SOPRA))


func _prepara() -> void:
	if vista == null or vista.sim == null or vista.look.is_empty():
		return
	var g: StatoPartita = vista.sim.g
	var s: Scena = scena
	s.p = vista.pittore_strato(self)
	s.g = g
	s.pal = vista.look["pal"]
	s.uni = vista.look["uni"]
	s.v = Stadio.venue_now(g)
	s.lv = Stadio.vn_lv(s.v)
	s.wx = int(g.wx)
	s.land = str(s.v.get("land", "IT"))
	s.tick = float(g.tick)
	s.x_lo = _x_lo
	s.x_hi = _x_hi


func _draw() -> void:
	if vista == null or vista.sim == null or vista.look.is_empty():
		return
	_prepara()
	var t0: int = Time.get_ticks_usec()
	scena.ritagli = []
	if _alta:
		cartelloni.fila_alta(cam_sc.syw(0.0))
	if _bassa:
		cartelloni.fila_bassa(cam_sc.syw(Campo.FIELD_W) + SOTTO_CAMPO, null)
	var r: Array = scena.ritagli
	while _pool.size() < r.size():
		var nodo: NodoRitaglio = NodoRitaglio.new()
		add_child(nodo)
		_pool.append(nodo)
	for i in _pool.size():
		if i < r.size():
			_pool[i].mostra(r[i]["area"], r[i]["fn"])
		else:
			_pool[i].visible = false
	scena.ritagli = []
	redraw_n += 1
	redraw_us += Time.get_ticks_usec() - t0
	vista.ultimo_disegno_us += Time.get_ticks_usec() - t0
