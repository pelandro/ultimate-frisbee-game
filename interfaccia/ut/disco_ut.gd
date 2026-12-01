class_name DiscoUt
extends Control
## Il disco (frisbee) di un pacchetto di Ultimate Team, disegnato a codice (PWA: utDisc, UT_DISC in 40-modalita/05-ut-negozio.js). Piu' sale la qualita' del pacchetto (0-6), piu' il disco e' ricco: base grigio liscio,
## acquistato blu, bronzo, argento, oro e platino sempre piu' brillanti con stelle e scintille, il super disco e' arcobaleno. Al centro il numero di carte; `ruolo`: «H», «C» (pacchetti dedicati), «E» (accessori)
## o «S» (eroi) mettono un distintivo sul bordo.

## [bordo, fianco, superficie, riflesso, anelli] per qualita'
const COLORI: Array = [
	["#5a6275", "#9aa3b5", "#e4e8f0", "#ffffff", "#b4bccb"],
	["#244a86", "#4f86cf", "#bfdcff", "#ffffff", "#6f9fe0"],
	["#5e2f12", "#a8663a", "#e0a06a", "#ffd9b0", "#7a4320"],
	["#3d4659", "#8d97ab", "#e3e8f2", "#ffffff", "#6b7587"],
	["#7a4a00", "#e0a000", "#ffd23f", "#fff7b0", "#a86f00"],
	["#14566e", "#4fb8dc", "#c4f4ff", "#ffffff", "#2b8aa8"],
	["#3a1458", "#8a3fd0", "#ffffff", "#ffffff", "#ffffff"],
]

var qualita: int = 1:
	set(v):
		qualita = clampi(v, 0, 6)
		queue_redraw()
var numero: String = "":
	set(v):
		numero = v
		queue_redraw()
var ruolo: String = "":
	set(v):
		ruolo = v
		queue_redraw()


func _init(q: int = 1, n: String = "", r: String = "") -> void:
	qualita = q
	numero = n
	ruolo = r
	custom_minimum_size = Vector2(120, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ellisse(c: Vector2, rx: float, ry: float, riempi: Color, bordo: Color = Color.TRANSPARENT, sp: float = 0.0) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 40:
		var a: float = TAU * float(i) / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, riempi)
	if sp > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, bordo, sp, true)


func _stella(c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.3, -r * 0.3), c + Vector2(r, 0), c + Vector2(r * 0.3, r * 0.3), c + Vector2(0, r), c + Vector2(-r * 0.3, r * 0.3), c + Vector2(-r, 0), c + Vector2(-r * 0.3, -r * 0.3)])
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color.BLACK, 1.0)


func _draw() -> void:
	var k: float = minf(size.x / 120.0, size.y / 92.0)   # il disegno e' pensato su 120x92
	var o: Vector2 = Vector2((size.x - 120.0 * k) / 2.0, (size.y - 92.0 * k) / 2.0)
	draw_set_transform(o, 0.0, Vector2(k, k))
	var c: Array = COLORI[qualita]
	var nero: Color = Color.BLACK
	_ellisse(Vector2(60, 82), 46, 6, Color(0, 0, 0, 0.35))
	_ellisse(Vector2(60, 54), 54, 31, Color(c[0]), nero, 4.0)   # fianco (spessore del disco)
	_ellisse(Vector2(60, 48), 54, 31, Color(c[1]), nero, 4.0)   # bordo superiore
	var sup: Color = Color(c[2])
	if qualita == 6:
		sup = Color("#ff9f1c")   # il super disco e' un arcobaleno: qui una superficie calda con anelli chiari
	_ellisse(Vector2(60, 48), 45, 25, sup, nero, 2.0)
	var anelli: int = [1, 2, 2, 3, 3, 4, 4][qualita]
	for i in range(1, anelli + 1):
		var pts: PackedVector2Array = PackedVector2Array()
		for j in 41:
			var a: float = TAU * float(j) / 40.0
			pts.append(Vector2(60.0 + cos(a) * (45.0 - float(i) * 7.5), 48.0 + sin(a) * (25.0 - float(i) * 4.2)))
		draw_polyline(pts, Color(c[4]), 2.0, true)
	var riflesso: PackedVector2Array = PackedVector2Array()   # la curva M20 40 Q26 26 44 21
	for i in 11:
		var u: float = float(i) / 10.0
		riflesso.append(Vector2(20, 40) * (1.0 - u) * (1.0 - u) + Vector2(26, 26) * 2.0 * u * (1.0 - u) + Vector2(44, 21) * u * u)
	draw_polyline(riflesso, Color(c[3]), 3.0, true)
	if qualita >= 4:
		for p in [Vector2(16, 50), Vector2(104, 50), Vector2(34, 72), Vector2(86, 72)]:
			_stella(p, 5.0 if qualita >= 6 else 4.0, Color(c[3]))
	if qualita >= 5:
		for p in [Vector2(60, 19), Vector2(60, 77)]:
			_stella(p, 5.0, Color(c[3]))
		_stella(Vector2(98, 30), 3.0, Color.WHITE)
		_stella(Vector2(22, 66), 3.0, Color.WHITE)
	if qualita == 3:
		_stella(Vector2(100, 32), 3.0, Color.WHITE)
	var f: Font = TemaPixel.font(TemaPixel.FONT_TESTO)
	if numero != "":
		var y: float = 47.0 if ruolo != "" else 53.0   # la linea di base della scritta
		draw_string_outline(f, Vector2(60 - 24, y), numero, HORIZONTAL_ALIGNMENT_CENTER, 48, 26, 5, nero)
		draw_string(f, Vector2(60 - 24, y), numero, HORIZONTAL_ALIGNMENT_CENTER, 48, 26, Color.WHITE)
	if ruolo == "S":
		_ellisse(Vector2(60, 64), 10, 10, Color("#ffd23f"), nero, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(62, 56), Vector2(55, 65), Vector2(60, 65), Vector2(58, 72), Vector2(65, 63), Vector2(60, 63)]), nero)
	elif ruolo == "E":
		_ellisse(Vector2(60, 64), 10, 10, Color("#ff6fb5"), nero, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(55, 57), Vector2(59, 57), Vector2(59, 62), Vector2(62, 62), Vector2(66, 64), Vector2(66, 67), Vector2(55, 67)]), nero)
	elif ruolo != "":
		_ellisse(Vector2(60, 64), 8, 8, Color("#ff8a3d" if ruolo == "H" else "#3ddc97"), nero, 2.0)
		draw_string(f, Vector2(56, 68), ruolo, HORIZONTAL_ALIGNMENT_CENTER, 8, 11, nero)
