class_name Vignetta
extends Control
## La vignetta disegnata che accompagna una scusa o un litigio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non ha le vignette): una scena a pixel con gli omini e,
## sotto, le battute dei giocatori nei fumetti. Si disegna con rettangoli e poligoni, senza immagini. Tipi: litigio, rave, judo, basket, fumo, ferie.

const LARGHEZZA: float = 360.0
const ALTEZZA: float = 112.0
const SCALA: int = 4   # gli omini sono pixel-art come in partita: si disegnano piccoli e si ingrandiscono
const KIT_ROSSO: Dictionary = {"shirt": "#ff4b4b", "shorts": "#1f2740", "socks": "#ff4b4b", "shoe": "#18202e"}
const KIT_BLU: Dictionary = {"shirt": "#2f7bff", "shorts": "#f2f5fa", "socks": "#2f7bff", "shoe": "#18202e"}
const KIT_BIANCO: Dictionary = {"shirt": "#f4f1e6", "shorts": "#f4f1e6", "socks": "#f4f1e6", "shoe": "#18202e"}
const SPECIALI: Array[String] = ["Anonimo", "Società"]   # chi parla senza nome vero: si traduce

var tipo: String = "litigio"
var looks: Array = []   # gli aspetti dei giocatori che compaiono (dal nome completo); vuoto = omino qualunque
var _tela: Node2D
var _pittore: Pittore
var _omini: DisegnoOmini


func _init(t: String = "litigio", aspetti: Array = []) -> void:
	tipo = t
	looks = aspetti
	custom_minimum_size = Vector2(LARGHEZZA, ALTEZZA)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(int(LARGHEZZA) / SCALA, int(ALTEZZA) / SCALA)
	vista.transparent_bg = true
	vista.disable_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vista)
	_tela = Node2D.new()
	vista.add_child(_tela)
	_pittore = Pittore.new(_tela)
	_omini = DisegnoOmini.new(_pittore, CameraPartita.new(), Effetti.new())
	_omini.pal = Stadio.PAL_BASE
	_tela.draw.connect(_disegna_omini)
	var quadro: TextureRect = TextureRect.new()
	quadro.texture = vista.get_texture()
	quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quadro)


## La vignetta con le battute sotto: `righe` e' [[nome, frase], ...]; `effetto` e' la riga gialla con cio' che succede; `aspetti` gli aspetti dei giocatori.
static func pannello(t: String, righe: Array, effetto: String = "", aspetti: Array = []) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.add_child(Vignetta.new(t, aspetti))
	for r: Array in righe:
		col.add_child(_fumetto(str(r[0]), str(r[1])))
	if effetto != "":
		var e: Label = TemaPixel.etichetta(effetto, 17, TemaPixel.ACCENT)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(e)
	return col


static func _fumetto(nome: String, frase: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#f4f1e6"), Color("#10131c"), 2, Vector2(10, 5))
	p.add_theme_stylebox_override("panel", s)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	p.add_child(riga)
	var n: Label = TemaPixel.etichetta(nome + ":", 14, Color("#a0281f"), true)
	if not SPECIALI.has(nome):
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	riga.add_child(n)
	var f: Label = TemaPixel.etichetta("«" + frase + "»", 17, Color("#10131c"))
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(f)
	return p


func _look(i: int) -> Dictionary:
	return looks[i] if i < looks.size() else Aspetto.DEF_LOOK


## Un omino di partita (stesso disegno di DisegnoOmini) con i piedi in (x, y) di vignetta.
func _omino(x: float, y: float, kit: Dictionary, i: int, f: int, cp: Dictionary) -> void:
	_omini.puppet(x / SCALA, y / SCALA, kit, _look(i), f, "cel", 0.0, 0.0, 0.0, {"cp": cp, "ca": -1.0})


func _disegna_omini() -> void:
	var p: Pittore = _pittore
	match tipo:
		"rave":
			_omino(180, 98, KIT_ROSSO, 0, 1, {"view": 2, "ab": 1, "hop": 0, "h": [[4, -7], [-4, -7]], "lg": [[-2, 0], [2, 0]]})
		"judo":
			_omino(180, 100, KIT_BIANCO, 0, 1, {"view": 0, "crouch": 1, "h": [[6, -2], [5, -4]], "lg": [[-3, 0], [3, 0]]})
			p.px(176.0 / SCALA, 76.0 / SCALA, 9, 1, "#161a2b")   # la cintura nera
		"basket":
			_omino(150, 100, KIT_BLU, 0, 1, {"view": 0, "h": [[5, -8], [3, -8]], "lg": [[-1, 0], [2, 3]]})
			p.px(160.0 / SCALA, 92.0 / SCALA, 3, 4, "#ffffff")   # la caviglia fasciata
		"fumo":
			_omino(180, 98, KIT_ROSSO, 0, 1, {"view": 2, "ab": 1, "h": [[3, 6], [-3, 6]], "lg": [[-2, 0], [2, 0]]})
			p.px(181.0 / SCALA, 45.0 / SCALA, 7, 1, "#f4f1e6")   # il mozzicone in bocca
			p.px(188.0 / SCALA, 45.0 / SCALA, 1, 1, "#ff6a2a")
			p.px(189.0 / SCALA, 39.0 / SCALA, 1, 3, "#c9d0dc")
		"ferie":
			_omino(170, 100, KIT_ROSSO, 0, 1, {"view": 2, "ab": 1, "h": [[3, 6], [-6, 2]], "lg": [[-2, 0], [2, 0]]})
		"finta":
			_omino(180, 100, KIT_BLU, 0, 1, {"view": 2, "ab": 1, "h": [[4, -7], [-4, -7]], "lg": [[-2, 0], [2, 0]]})
			p.px(170.0 / SCALA, 44.0 / SCALA, 10, 7, "#f4f1e6")   # la foto: un omino al bilanciere
			p.px(171.0 / SCALA, 45.0 / SCALA, 8, 5, "#8fd0ff")
			p.px(173.0 / SCALA, 48.0 / SCALA, 4, 1, "#161a2b")
		_:
			_omino(115, 96, KIT_ROSSO, 0, 1, {"view": 0, "h": [[6, -3], [4, -4]], "lg": [[-2, 0], [2, 0]]})
			_omino(245, 96, KIT_BLU, 1, -1, {"view": 0, "h": [[6, -3], [4, -4]], "lg": [[-2, 0], [2, 0]]})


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
		"finta":
			_finta()
		_:
			_litigio()
	draw_rect(Rect2(Vector2.ZERO, Vector2(LARGHEZZA, ALTEZZA)), Color("#10131c"), false, 3.0)


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _litigio() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#3a4a66"))
	for i in 6:   # gli armadietti dello spogliatoio
		_r(8.0 + i * 60.0, 10, 52, 66, Color("#56688a"))
		_r(12.0 + i * 60.0, 14, 44, 3, Color("#2a3650"))
		_r(46.0 + i * 60.0, 40, 5, 12, Color("#c9d6ea"))
	_r(0, 92, LARGHEZZA, 20, Color("#2a3650"))   # panca/pavimento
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
	for p: Vector2 in [Vector2(182, 84), Vector2(196, 74)]:   # «ahi!»
		draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color("#ffd23f"), 3.0)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color("#ffd23f"), 3.0)


func _fumo() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#4b5568"))
	_r(0, 92, LARGHEZZA, 20, Color("#323a4a"))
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
	_r(205, 84, 30, 20, Color("#a0281f"))   # la valigia
	draw_rect(Rect2(205, 84, 30, 20), Color("#10131c"), false, 2.0)
	_r(214, 78, 12, 6, Color("#10131c"))


func _finta() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#6d5a7a"))
	_r(0, 92, LARGHEZZA, 20, Color("#3d3047"))
	_r(220, 52, 90, 44, Color("#8a6f9a"))   # il divano
	_r(220, 40, 90, 14, Color("#a089b0"))
	draw_circle(Vector2(100, 40), 16, Color("#ffd23f", 0.9))   # la finestra col sole: fuori e' giorno, lui non e' in palestra
	for p: Vector2 in [Vector2(80, 24), Vector2(300, 24)]:
		draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color("#ffd23f"), 3.0)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color("#ffd23f"), 3.0)
