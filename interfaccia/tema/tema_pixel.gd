class_name TemaPixel
extends RefCounted
## Il tema pixel dell'interfaccia: colori, font e riquadri della PWA (10-css/03-tema-retro.css, 02-base.css). Provvisorio nella tappa M5 (serve ai pannelli
## della partita); la tappa M6 lo completa con tutti i componenti (docs/PIANO-MIGRAZIONE-GODOT.md, sezione 3.6). Niente angoli tondi, niente sfumature.

const BG: Color = Color("#3d5779")
const PANEL: Color = Color("#2e4361")
const INK: Color = Color("#f4f4f4")
const MUTE: Color = Color("#d4deea")
const LINE: Color = Color("#6985ad")
const CHIP: Color = Color("#3f5a80")
const ACCENT: Color = Color("#ffd23f")
const ACCENT_INK: Color = Color("#2e4361")
const GOOD: Color = Color("#4fe58f")
const BAD: Color = Color("#ff6b70")
const SCRIM: Color = Color(22 / 255.0, 31 / 255.0, 45 / 255.0, 0.78)

const FONT_TESTO: String = "res://assets/fonti/jersey10.woff2"
const FONT_NUMERI: String = "res://assets/fonti/press_start_2p.woff2"
## Il font a colori della moneta: lo genera tools/grafica/genera-moneta.py dai pixel della PWA.
const FONT_MONETA: String = "res://assets/fonti/moneta.ttf"

static var _tema: Theme = null
static var _font: Dictionary = {}


static func font(file: String) -> FontFile:
	if not _font.has(file):
		var f: FontFile = load(file)
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		if file != FONT_MONETA:
			f.fallbacks = [font(FONT_MONETA)]   # la moneta al posto di «crediti» (il carattere TraduzioneGioco.MONETA)
		_font[file] = f
	return _font[file]


## Un riquadro piatto con bordo (come i pulsanti e i pannelli della PWA, a pixel).
static func riquadro(fondo: Color, bordo: Color, spessore: int = 2, margine: Vector2 = Vector2(10, 4)) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(0)
	s.anti_aliasing = false
	s.content_margin_left = margine.x
	s.content_margin_right = margine.x
	s.content_margin_top = margine.y
	s.content_margin_bottom = margine.y
	return s


## Un pulsante in un certo stile («hud»: nero con bordo bianco; «go»: giallo; «sec»: grigio-azzurro; «pericolo»: rosso).
static func stile_pulsante(b: Button, tipo: String) -> void:
	var fondo: Color = Color.BLACK
	var bordo: Color = Color.WHITE
	var testo: Color = Color.WHITE
	match tipo:
		"go":
			fondo = ACCENT
			bordo = Color.BLACK
			testo = ACCENT_INK
		"sec":
			fondo = CHIP
			bordo = LINE
			testo = INK
		"pericolo":
			fondo = CHIP
			bordo = BAD
			testo = BAD
		"acceso":
			fondo = ACCENT
			bordo = Color.BLACK
			testo = ACCENT_INK
	var m: Vector2 = Vector2(16, 5) if tipo == "go" else Vector2(10, 3)
	b.add_theme_stylebox_override("normal", riquadro(fondo, bordo, 2, m))
	b.add_theme_stylebox_override("hover", riquadro(fondo.lightened(0.08), bordo, 2, m))
	b.add_theme_stylebox_override("pressed", riquadro(fondo.darkened(0.12), bordo, 2, m))
	b.add_theme_stylebox_override("disabled", riquadro(fondo.darkened(0.4), bordo.darkened(0.4), 2, m))
	b.add_theme_stylebox_override("focus", riquadro(Color(0, 0, 0, 0), ACCENT, 2, m))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, testo)
	b.add_theme_color_override("font_disabled_color", testo.darkened(0.4))
	b.add_theme_font_override("font", font(FONT_TESTO))
	b.add_theme_font_size_override("font_size", 24 if tipo == "go" else 22)
	b.focus_mode = Control.FOCUS_NONE


static func pulsante(testo: String, tipo: String = "hud") -> Button:
	var b: Button = Button.new()
	b.text = testo
	if Traduttore.tr_testo(testo).length() > 30:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # un testo lungo va a capo invece di allargare il pulsante oltre lo schermo
	stile_pulsante(b, tipo)
	return b


static func etichetta(testo: String, dimensione: int = 24, colore: Color = INK, numeri: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = testo
	if Traduttore.tr_testo(testo).length() > 34:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # una riga lunga va a capo invece di allargare la schermata oltre lo schermo
	l.add_theme_font_override("font", font(FONT_NUMERI if numeri else FONT_TESTO))
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	return l


## Nelle righe fitte di pulsanti le altre lingue hanno parole piu' lunghe: carattere piu' piccolo perche' la riga stia nello schermo.
static func stringi_se_tradotto(b: Button, dimensione: int = 18) -> void:
	if Traduttore.lingua != "it":
		b.add_theme_font_size_override("font_size", dimensione)


## Un pannello (come .panel della PWA): fondo, bordo e margini.
static func pannello() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", riquadro(PANEL, LINE, 2, Vector2(14, 8)))
	return p


## Il fondo scuro dietro una finestra (.overlay della PWA).
static func velo() -> ColorRect:
	var c: ColorRect = ColorRect.new()
	c.color = SCRIM
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c
