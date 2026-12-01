class_name InsegnaTitolo
extends Control
## L'insegna della schermata del titolo (PWA: .hl.ttl in 22-tema-azzurro.css): «PIXEL ULTIMATE» su una riga, dentro una targa con il filo d'oro, e sotto il disco
## che va avanti e indietro (discCross). Con «riduci animazioni» il disco sta fermo. Se c'e' spazio il disco lo prende il giocatore in tuffo (TuffoTitolo).

## Il disco: rettangoli [x, y, larghezza, altezza, colore] su una griglia di 240 x 120 (ttlDisc della PWA).
const DISCO: Array = [
	[48, 96, 144, 24, "#00000066"],
	[48, 0, 144, 24, "#10131f"], [0, 24, 24, 24, "#10131f"], [24, 24, 24, 24, "#eef3fa"], [48, 24, 24, 24, "#ffffff"], [72, 24, 96, 24, "#5f93e6"], [168, 24, 48, 24, "#eef3fa"], [216, 24, 24, 24, "#10131f"],
	[0, 48, 24, 24, "#10131f"], [24, 48, 24, 24, "#9cadc6"], [48, 48, 144, 24, "#cfdbeb"], [192, 48, 24, 24, "#9cadc6"], [216, 48, 24, 24, "#10131f"],
	[24, 72, 192, 24, "#10131f"],
]
const GIRO: float = 4.5   # secondi di un andare e tornare

var _corpo: int
var _disco_l: float
var _targa: Vector2
var _t: float = GIRO * 0.25
var _fermo: bool
var _preso: Array = []   # [centro, larghezza, gradi, bordo] in coordinate dello schermo quando il disco lo tiene il giocatore in tuffo
var _centro_ora: Vector2 = Vector2.ZERO


## schermo: la misura dello spazio utile; il carattere segue l'altezza (come 9.5vh), senza uscire in larghezza.
func _init(schermo: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo = int(clampf(schermo.y * 0.095, 22.0, 46.0))
	_corpo = mini(_corpo, int((schermo.x - 90.0) / 15.0))
	_disco_l = clampf(schermo.y * 0.16, 60.0 if schermo.y >= 320.0 else 36.0, 96.0)
	var f: FontFile = TemaPixel.font(TemaPixel.FONT_NUMERI)
	var larga: float = f.get_string_size("PIXEL ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	_targa = Vector2(larga + clampf(schermo.x * 0.06, 32.0, 60.0), _corpo + 2.0 * clampf(schermo.y * 0.035, 10.0, 18.0))
	custom_minimum_size = Vector2(_targa.x + 12.0, _targa.y + 8.0 + _disco_l * 0.5 + 12.0)
	_fermo = Animazioni.ridotto()
	set_process(not _fermo)


## Il fondo della targa, dall'alto di questo nodo.
func fondo_targa() -> float:
	return 6.0 + _targa.y + 3.0


## Il centro del disco mentre fluttua, in coordinate dello schermo.
func centro_disco() -> Vector2:
	return global_position + (_centro_ora if _centro_ora != Vector2.ZERO else Vector2(size.x / 2.0, 6.0 + _targa.y + 12.0 + 60.0 * _disco_l / 240.0))


func tieni_disco(centro: Vector2, larghezza: float, gradi: float, bordo: float) -> void:
	_preso = [centro, larghezza, gradi, bordo]
	queue_redraw()


func lascia_disco() -> void:
	if not _preso.is_empty():
		_preso = []
		queue_redraw()


## Il disco e' in mano al giocatore (o gli sta andando incontro).
func disco_preso() -> bool:
	return not _preso.is_empty()


func _process(delta: float) -> void:
	_t = fmod(_t + delta, GIRO)
	queue_redraw()


func _draw() -> void:
	var o: Vector2 = Vector2(floorf((size.x - _targa.x) / 2.0), 6.0)
	var r: Rect2 = Rect2(o, _targa)
	draw_rect(Rect2(r.position + Vector2(-3, 8), r.size + Vector2(6, 0)), Color(0, 0, 0, 0.25))
	draw_rect(r, Color("#2f4463cc"))
	draw_rect(r.grow(-1.5), TemaPixel.BORDO, false, 3.0)
	draw_rect(r.grow(1.5), TemaPixel.ACCENT, false, 3.0)
	var f: FontFile = TemaPixel.font(TemaPixel.FONT_NUMERI)
	var primo: float = f.get_string_size("PIXEL ", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	var tutto: float = f.get_string_size("PIXEL ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	var base: Vector2 = Vector2(o.x + floorf((_targa.x - tutto) / 2.0), o.y + floorf((_targa.y + _corpo) / 2.0))
	var ombra: Vector2 = Vector2(4, 4)
	draw_string(f, base + ombra, "PIXEL", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.BLACK)
	draw_string(f, base, "PIXEL", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.WHITE)
	draw_string(f, base + Vector2(primo, 0) + ombra, "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.BLACK)
	draw_string(f, base + Vector2(primo, 0), "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, TemaPixel.ACCENT)
	if not _preso.is_empty():   # lo tiene il giocatore: fermo in mano, con il bordo da adesivo a presa fatta
		var kp: float = float(_preso[1]) / 240.0
		var dove: Vector2 = (_preso[0] as Vector2) - global_position
		var bordo: float = _preso[3]
		if bordo > 0.0:
			_disco(dove + Vector2(bordo + 4.0, bordo + 4.0), kp, _preso[2], bordo, Color(10 / 255.0, 20 / 255.0, 40 / 255.0, 0.45))
			_disco(dove, kp, _preso[2], bordo, Color.WHITE)
		_disco(dove, kp, _preso[2], 0.0, null)
		return
	# il disco: da sinistra a destra e ritorno, un po' inclinato
	var v: float = 0.5 - 0.5 * cos(TAU * _t / GIRO)   # 0 -> 1 -> 0, con partenze e arrivi morbidi
	var k: float = _disco_l / 240.0
	var passo: float = _disco_l / 96.0
	var spost: Vector2 = Vector2(0, 0) if _fermo else Vector2(lerpf(-260.0, 170.0, v), lerpf(-4.0, -14.0, v)) * passo
	spost.x = clampf(spost.x, -(size.x - _disco_l) / 2.0, (size.x - _disco_l) / 2.0)
	_centro_ora = Vector2(size.x / 2.0, o.y + _targa.y + 12.0 + 60.0 * k) + spost
	_disco(_centro_ora, k, 0.0 if _fermo else lerpf(-6.0, 6.0, v), 0.0, null)


## Il disco centrato in `centro`. `allarga`: di quanti punti dello schermo si gonfia ogni rettangolo (bordo e ombra), con un colore solo.
func _disco(centro: Vector2, k: float, gradi: float, allarga: float, tinta: Variant) -> void:
	draw_set_transform(centro, deg_to_rad(gradi), Vector2(k, k))
	var g: float = allarga / k
	for q in DISCO:
		if tinta != null and str(q[4]).length() > 7:
			continue   # l'ombra sotto il disco non fa bordo
		draw_rect(Rect2(q[0] - 120.0 - g, q[1] - 60.0 - g, q[2] + 2.0 * g, q[3] + 2.0 * g), Color(str(q[4])) if tinta == null else tinta)
	draw_set_transform(Vector2.ZERO)
