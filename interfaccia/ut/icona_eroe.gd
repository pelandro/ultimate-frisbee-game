class_name IconaEroe
extends Control
## L'icona a pixel di un eroe dei Superpoteri (10x8). PWA: HERO_ICON, heroIconSvg (20-ui/20-superpoteri.js).

const HERO_ICON: Dictionary = {   # o contorno, c pelle dell'animale, e occhio giallo, k nero, w bianco, b muso
	"lupo": [".o......o.", "oco....oco", "occcccccco", "occeccecco", "occcccccco", ".occkkcco.", "..occwwo..", "...oooo..."],
	"giraffa": ["..k.k.....", "..o.o.....", ".occco....", ".oceccooo.", ".occcccbbo", "..oooccooo", "...occo...", "...occo..."],
	"polpo": ["...oooo...", "..occcco..", ".occcccco.", "occwkcwkco", ".occcccco.", ".oc.oc.co.", "oc..oc..co", "o...o....o"],
	"ghiaccio": ["....oo....", "...oiio...", "..oiwiio..", ".oiiiiiio.", "oooooooooo", "..osksko..", "..owwwwo..", "...owwo..."],
	"mietitore": ["..oooo.lll", ".ovvvvo..l", "ovqqqqvo.n", "ovxqqxvo.n", "ovqqqqvo.n", "ovqkkqvo.n", ".ovvvvo..n", "..oooo...n"],
	"vento": [".....ggg..", "gggggg..g.", ".......gg.", "..........", ".gggggggg.", ".........g", "ggggggg.g.", ".......g.."],
	"tempo": ["..oooooo..", ".oaaaaaao.", "oaaawaaaao", "oaaawaaaao", "oaaawwwaao", "oaaaaaaaao", ".oaaaaaao.", "..oooooo.."],
	"tele": ["..oooooo..", ".oppdppdo.", "oppdppppdo", "opdppdpppo", ".oppppdpo.", "..osssso..", "..okskso..", "...oooo..."],
	"clone": [".ss...gg..", ".ss...gg..", "uuuu.gggg.", "uuuu.gggg.", ".uu...gg..", ".kk...hh..", ".kk...hh..", "k..k.h..h."],   # il vero e, accanto, la copia trasparente
}
# la pelle dell'animale (PWA: HERO_LOOK[k].skin)
const PELLE: Dictionary = {"lupo": "#6e5f50", "giraffa": "#e9b44c", "polpo": "#b25fe0"}
const COLORI: Dictionary = {"a": "#ffd23f", "g": "#bff3ff", "i": "#3d7fd6", "v": "#2a1d3a", "q": "#e9e4d2", "x": "#c45cff", "l": "#c9d1db", "n": "#7a5634", "u": "#2f7bff", "h": "#62bcd8",
	"o": "#0b0d12", "k": "#0b0d12", "w": "#ffffff", "b": "#c98a3a", "p": "#f29ac0", "d": "#c8608f", "s": "#f0c9a4"}

var eroe: String


func _init(k: String = "lupo", dimensione: Vector2 = Vector2(40, 32)) -> void:
	eroe = k
	custom_minimum_size = dimensione
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not HERO_ICON.has(eroe):
		return
	var lato: float = minf(size.x / 10.0, size.y / 8.0)
	var da: Vector2 = (size - Vector2(10, 8) * lato) / 2.0
	var righe: Array = HERO_ICON[eroe]
	for y in righe.size():
		var riga: String = righe[y]
		for x in riga.length():
			var c: String = riga[x]
			var colore: String = ""
			if c == "c":
				colore = PELLE.get(eroe, "")
			elif c == "e":
				colore = "#ff3b2f" if eroe == "lupo" else "#ffd23f"
			else:
				colore = COLORI.get(c, "")
			if colore != "":
				draw_rect(Rect2(da + Vector2(x, y) * lato, Vector2(lato, lato)), Color(colore))
