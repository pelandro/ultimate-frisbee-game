class_name StratoMondo
extends Node2D
## La base degli strati trattenuti della scenografia disegnati in coordinate del mondo (cartelloni, bordocampo e fondi campo): camera tutta sua (stessa scala, origine fissa) e
## spostamento di un numero intero di pixel, quindi i pixel sono quelli che disegnerebbe la PWA. Si ridisegna quando cambiano scala (con soglia durante gli zoom), stadio,
## divise, modo di gioco, tratto di campo visibile e quando cambia la «firma» di cio' che si muove. Chi la estende decide cosa si vede (`_si_vede`), la firma (`_firma`),
## la chiave del contesto (`_chiave_contesto`) e cosa disegnare (`_disegna_tutto`).

const MARGINE_X: float = 30.0
const FINESTRA: float = 14.0
const ATTESA_ZOOM: int = 10
const SOGLIA_ZOOM: float = 0.07

## Durante lo zoom lo strato si ridisegna solo se la scala cambia di piu' di `soglia_zoom` e al piu' ogni `attesa_zoom` + 1 fotogrammi (chi costa molto le alza).
var soglia_zoom: float = SOGLIA_ZOOM
var attesa_zoom: int = ATTESA_ZOOM
var vista: VistaPartita
var cam_sc: CameraPartita = CameraPartita.new()
var scena: Scena = Scena.new()
var _chiave: Array = []
var _firma_ora: PackedInt32Array = PackedInt32Array()
var _s_disegnata: float = 0.0
var _attesa: int = 0
var _x_lo: float = -1e9
var _x_hi: float = 1e9
var _visto: int = -1
var redraw_n: int = 0
var redraw_us: int = 0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scena.cam = cam_sc
	_inizia()


## Per chi estende: crea i suoi oggetti (dopo che `scena` e' pronta).
func _inizia() -> void:
	pass


## Per chi estende: un numero che dice cosa si vede ora (0 = niente: lo strato si nasconde). Un cambio di valore ridisegna.
func _si_vede(_cam: CameraPartita) -> int:
	return 1


func _firma(_cam: CameraPartita) -> PackedInt32Array:
	return PackedInt32Array()


func _chiave_contesto(_g: StatoPartita) -> Array:
	return []


func _disegna_tutto() -> void:
	pass


## Dal ciclo dell'app, dopo l'aggiornamento della camera.
func aggiorna() -> void:
	var cam: CameraPartita = vista.cam
	var g: StatoPartita = vista.stato
	var vede: int = _si_vede(cam)
	if vede == 0:
		visible = false
		_visto = 0
		return
	visible = true
	var cambia: bool = vede != _visto
	_visto = vede
	var in_zoom: bool = cam.z_p < 1.0 or absf(cam.dz) > 0.0005
	if absf(cam.s - _s_disegnata) > 1e-6:
		if in_zoom and _s_disegnata > 0.0 and (absf(cam.s - _s_disegnata) < soglia_zoom * _s_disegnata or _attesa < attesa_zoom):
			_attesa += 1
		elif vista.posto_per_ridisegno(int(redraw_us / maxi(1, redraw_n)) if redraw_n > 0 else 4000):
			cambia = true
	var k: Array = [vista._chiave_look, g.mode == "banner", g.in_match, int(g.wx), g.dir[0]] + _chiave_contesto(g)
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
	var f: PackedInt32Array = _firma(cam)
	if f != _firma_ora:
		_firma_ora = f
		cambia = true
	if cambia:
		queue_redraw()
	# durante lo zoom lo strato si ingrandisce di colpo in tutte e due le direzioni (e si riancora al bordo del campo): cosi' panchine, cartelloni e fondi restano attaccati al campo
	var r: float = cam.s / _s_disegnata
	scale = Vector2(r, r)
	position = Vector2(int(Js.arrotonda(-MARGINE_X * cam.s)) - cam.cx, int(Js.arrotonda(cam.oyi - r * StratoScenario.ALTEZZA_SOPRA)))


func _prepara() -> void:
	if vista == null or vista.stato == null or vista.look.is_empty():
		return
	var g: StatoPartita = vista.stato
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
	if vista == null or vista.stato == null or vista.look.is_empty():
		return
	_prepara()
	var t0: int = Time.get_ticks_usec()
	_disegna_tutto()
	redraw_n += 1
	redraw_us += Time.get_ticks_usec() - t0
	vista.ultimo_disegno_us += Time.get_ticks_usec() - t0
