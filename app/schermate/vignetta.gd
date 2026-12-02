class_name Vignetta
extends Control
## La vignetta disegnata che accompagna una scusa o un litigio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non ha le vignette): una scena a pixel con gli omini e,
## sotto, le battute dei giocatori nei fumetti. Si disegna con rettangoli e poligoni, senza immagini. Tipi: litigio, rave, judo, basket, fumo, ferie.

const LARGHEZZA: float = 360.0
const ALTEZZA: float = 112.0
const PELLE: Color = Color("#f1c9a0")
const MAGLIE: Array[Color] = [Color("#e0463c"), Color("#3c7be0")]

var tipo: String = "litigio"


func _init(t: String = "litigio") -> void:
	tipo = t
	custom_minimum_size = Vector2(LARGHEZZA, ALTEZZA)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## La vignetta con le battute sotto: `righe` e' [[nome, frase], ...].
static func pannello(t: String, righe: Array) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.add_child(Vignetta.new(t))
	for r: Array in righe:
		col.add_child(_fumetto(str(r[0]), str(r[1])))
	return col


static func _fumetto(nome: String, frase: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#f4f1e6"), Color("#10131c"), 2, Vector2(10, 5))
	p.add_theme_stylebox_override("panel", s)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	p.add_child(riga)
	var n: Label = TemaPixel.etichetta(nome + ":", 14, Color("#a0281f"), true)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	riga.add_child(n)
	var f: Label = TemaPixel.etichetta("«" + frase + "»", 17, Color("#10131c"))
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(f)
	return p


func _draw() -> void:
	match tipo:
		"rave":
			_rave()
		"judo":
			_judo()
		"basket":
			_basket()
		"fumo":
			_fumo()
		"ferie":
			_ferie()
		_:
			_litigio()
	draw_rect(Rect2(Vector2.ZERO, Vector2(LARGHEZZA, ALTEZZA)), Color("#10131c"), false, 3.0)


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


## Un omino a pixel: i piedi stanno in (x, y). `braccia`: -1 giu', 0 in avanti, 1 in alto. `occhi`: 0 aperti, 1 stanchi (mezzi chiusi), 2 arrabbiati.
func _omino(x: float, y: float, maglia: Color, dir: int = 1, braccia: int = 1, occhi: int = 0, k: float = 1.0) -> void:
	var u: float = 4.0 * k
	_r(x - 2.5 * u, y - 4.0 * u, 2.0 * u, 4.0 * u, Color("#23314f"))   # gambe
	_r(x + 0.5 * u, y - 4.0 * u, 2.0 * u, 4.0 * u, Color("#23314f"))
	_r(x - 3.0 * u, y - 9.0 * u, 6.0 * u, 5.0 * u, maglia)   # busto
	var ay: float = {-1: y - 5.0 * u, 0: y - 8.0 * u, 1: y - 12.0 * u}[braccia]
	_r(x - 4.5 * u, ay if braccia != 0 else y - 8.0 * u, 1.5 * u, 4.0 * u, PELLE)
	_r(x + 3.0 * u, ay if braccia != 0 else y - 8.0 * u, 1.5 * u, 4.0 * u, PELLE)
	_r(x - 2.0 * u, y - 14.0 * u, 4.0 * u, 5.0 * u, PELLE)   # testa
	_r(x - 2.0 * u, y - 14.5 * u, 4.0 * u, 1.5 * u, Color("#3b2a1e"))   # capelli
	var ex: float = x + (0.2 * dir) * u
	if occhi == 1:
		_r(ex - 1.4 * u, y - 11.6 * u, 1.0 * u, 0.5 * u, Color("#10131c"))
		_r(ex + 0.6 * u, y - 11.6 * u, 1.0 * u, 0.5 * u, Color("#10131c"))
	else:
		_r(ex - 1.4 * u, y - 12.0 * u, 0.9 * u, 0.9 * u, Color("#10131c"))
		_r(ex + 0.6 * u, y - 12.0 * u, 0.9 * u, 0.9 * u, Color("#10131c"))
	if occhi == 2:   # sopracciglia a V
		draw_line(Vector2(ex - 1.8 * u, y - 13.0 * u), Vector2(ex - 0.3 * u, y - 12.4 * u), Color("#10131c"), 2.0)
		draw_line(Vector2(ex + 1.8 * u, y - 13.0 * u), Vector2(ex + 0.3 * u, y - 12.4 * u), Color("#10131c"), 2.0)
	_r(ex - 0.8 * u, y - 10.4 * u, 1.6 * u, 0.5 * u, Color("#7a2a22"))   # bocca


func _litigio() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#3a4a66"))
	for i in 6:   # gli armadietti dello spogliatoio
		_r(8.0 + i * 60.0, 10, 52, 66, Color("#56688a"))
		_r(12.0 + i * 60.0, 14, 44, 3, Color("#2a3650"))
		_r(46.0 + i * 60.0, 40, 5, 12, Color("#c9d6ea"))
	_r(0, 92, LARGHEZZA, 20, Color("#2a3650"))   # panca/pavimento
	_omino(120, 96, MAGLIE[0], 1, 1, 2, 1.25)
	_omino(240, 96, MAGLIE[1], -1, 1, 2, 1.25)
	var fulmine: PackedVector2Array = PackedVector2Array([Vector2(172, 22), Vector2(190, 22), Vector2(180, 46), Vector2(194, 46), Vector2(164, 90), Vector2(172, 56), Vector2(160, 56)])
	draw_colored_polygon(fulmine, Color("#ffd23f"))
	for p: Vector2 in [Vector2(96, 30), Vector2(264, 30)]:   # i segni di rabbia
		draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), Color("#e0463c"), 3.0)
		draw_line(p + Vector2(6, -6), p + Vector2(-6, 6), Color("#e0463c"), 3.0)


func _rave() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#1b0f3a"))
	var colori: Array[Color] = [Color("#ff3fa4", 0.55), Color("#3fd2ff", 0.55), Color("#ffd23f", 0.55)]
	for i in 3:   # i fasci di luce
		var x: float = 60.0 + i * 120.0
		draw_colored_polygon(PackedVector2Array([Vector2(180, 0), Vector2(x - 30, ALTEZZA), Vector2(x + 30, ALTEZZA)]), colori[i])
	draw_circle(Vector2(180, 14), 11, Color("#c9d6ea"))   # la palla a specchi
	draw_line(Vector2(180, 0), Vector2(180, 4), Color("#c9d6ea"), 2.0)
	_r(0, 96, LARGHEZZA, 16, Color("#2a1a55"))
	_omino(180, 98, MAGLIE[0], 1, 1, 1, 1.3)
	for p: Vector2 in [Vector2(90, 50), Vector2(270, 40), Vector2(300, 74), Vector2(60, 76)]:   # le note
		draw_circle(p, 5, Color("#ffffff"))
		_r(p.x + 4, p.y - 16, 2, 16, Color("#ffffff"))


func _judo() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#d9c9a0"))
	_r(0, 70, LARGHEZZA, 42, Color("#5e9a4a"))   # il tatami
	for i in 8:
		draw_line(Vector2(i * 48.0, 70), Vector2(i * 48.0 - 30, ALTEZZA), Color("#3f7a33"), 2.0)
	_r(20, 12, 70, 36, Color("#ffffff"))   # il cartello della lezione
	draw_rect(Rect2(20, 12, 70, 36), Color("#10131c"), false, 2.0)
	_r(28, 24, 54, 6, Color("#e0463c"))
	_omino(180, 100, Color("#f4f1e6"), 1, 0, 0, 1.3)
	_r(180 - 12, 100 - 4.0 * 5.2 - 8, 24, 5, Color("#10131c"))   # la cintura nera


func _basket() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#8fd0ff"))
	_r(0, 88, LARGHEZZA, 24, Color("#6aa84f"))
	_r(280, 20, 6, 70, Color("#56688a"))   # il canestro
	_r(262, 14, 30, 22, Color("#ffffff"))
	draw_rect(Rect2(262, 14, 30, 22), Color("#10131c"), false, 2.0)
	draw_arc(Vector2(262, 40), 12, 0.0, PI, 10, Color("#ff8a2a"), 3.0)
	draw_circle(Vector2(236, 78), 11, Color("#ff8a2a"))   # il pallone
	draw_arc(Vector2(236, 78), 11, 0.0, TAU, 16, Color("#10131c"), 2.0)
	draw_line(Vector2(225, 78), Vector2(247, 78), Color("#10131c"), 2.0)
	_omino(150, 100, MAGLIE[1], -1, 1, 2, 1.3)
	_r(150 + 2, 100 - 10, 11, 10, Color("#ffffff"))   # la caviglia fasciata
	for p: Vector2 in [Vector2(182, 84), Vector2(196, 74)]:   # «ahi!»
		draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color("#ffd23f"), 3.0)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color("#ffd23f"), 3.0)


func _fumo() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#4b5568"))
	_r(0, 92, LARGHEZZA, 20, Color("#323a4a"))
	_omino(180, 98, MAGLIE[0], 1, -1, 1, 1.3)
	var nuvole: Array = [Vector2(150, 24), Vector2(172, 16), Vector2(196, 22), Vector2(214, 30), Vector2(140, 42), Vector2(226, 48)]
	for p: Vector2 in nuvole:   # la testa annebbiata
		draw_circle(p, 14, Color("#c9d0dc", 0.8))
	for i in 4:   # onde di nebbia
		var y: float = 62.0 + i * 8.0
		draw_polyline(PackedVector2Array([Vector2(40, y), Vector2(70, y - 4), Vector2(100, y), Vector2(130, y - 4)]), Color("#c9d0dc", 0.5), 3.0)
		draw_polyline(PackedVector2Array([Vector2(240, y), Vector2(270, y - 4), Vector2(300, y), Vector2(330, y - 4)]), Color("#c9d0dc", 0.5), 3.0)


func _ferie() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#8fd0ff"))
	draw_circle(Vector2(310, 26), 18, Color("#ffd23f"))   # il sole
	_r(0, 62, LARGHEZZA, 20, Color("#3a8fd1"))   # il mare
	_r(0, 82, LARGHEZZA, 30, Color("#f0dca0"))   # la sabbia
	_r(60, 30, 6, 56, Color("#7a5230"))   # la palma
	for a: float in [-2.6, -2.0, -1.0, -0.4]:
		draw_line(Vector2(63, 32), Vector2(63, 32) + Vector2(cos(a), sin(a)) * 30.0, Color("#3f9a3a"), 5.0)
	_omino(170, 100, MAGLIE[0], 1, 0, 0, 1.3)
	_r(205, 84, 30, 20, Color("#a0281f"))   # la valigia
	draw_rect(Rect2(205, 84, 30, 20), Color("#10131c"), false, 2.0)
	_r(214, 78, 12, 6, Color("#10131c"))
