class_name IconaAccessorio
extends Control
## L'icona a pixel 12x12 di un accessorio dell'equipaggiamento (PWA: EQ_ICON e eqIcon, 40-modalita/07-ut-equipaggiamento.js).
## `rarita` 0-2 colora l'oggetto; -1 e' il posto vuoto (sagoma grigia). o contorno, m colore della rarita', l sua luce, d suo scuro, w bianco, k grigio scuro, s cinturino.

const EQ_ICON: Dictionary = {
	"boot": ["............", "...oooo.....", "...omlo.....", "...ommo.....", "...ommoooo..", "...ommmmmmo.", "..ommmlmmmmo", "..ommmmmmmmo", "..owwwwwwwwo", "..oooooooooo", "...k.k..k.k.", "............"],
	"drink": ["....oooo....", "...okkkko...", "...oooooo...", "...ommmmo...", "...omwmlo...", "...omwwmo...", "...ommwwo...", "...omwwmo...", "...omwmmo...", "...ommmmo...", "...oddddo...", "....oooo...."],
	"coach": ["....oooo....", "..ooddddoo..", "..owwwwwwo..", "..owkwwmwo..", "..owwkwwwo..", "..owkwkwwo..", "..owwwwwwo..", "..owwmwwwo..", "..owmwmwwo..", "..owwmwwwo..", "..oooooooo..", "............"],
	"glove": ["............", "..o.o.o.....", ".omomomo....", ".omomomo.o..", ".omomomoomo.", ".ommmmmmomo.", ".omlmmmmmo..", ".ommmmmmmo..", "..ommmmmo...", "..owwwwwo...", "..oooooo....", "............"],
	"band": ["............", "...ssssss...", "...ssssss...", "..oooooooo..", "..ommmmmmo..", "..owwwwwwo..", "..ommmmmmo..", "..oooooooo..", "...ssssss...", "...ssssss...", "...ssssss...", "............"],
	"prep": [".....oo.....", "....owwo....", "....oooo....", "..oommmmoo..", ".ommwwwwmmo.", ".omwwwkwwmo.", ".omwwwkwwmo.", ".omwwwkkwmo.", ".omwwwwwwmo.", ".ommwwwwmmo.", "..oommmmoo..", "....oooo...."],
}

var accessorio: String
var rarita: int


func _init(quale: String, quanto_rara: int, lato: float) -> void:
	accessorio = quale
	rarita = quanto_rara
	custom_minimum_size = Vector2(lato, lato)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _colori() -> Dictionary:
	if rarita < 0:
		var grigio: Color = Color("#4a5068")
		return {"o": Color("#262b3d"), "m": grigio, "l": grigio, "d": grigio, "w": Color("#5a6078"), "k": Color("#3b4252"), "s": Color("#33384a")}
	var m: Color = Color(str(ManichinoUt.COLORI_RARITA[rarita]))
	return {"o": Color("#0b0d12"), "m": m, "l": m.lightened(0.35), "d": m.darkened(0.3), "w": Color("#f4f6fb"), "k": Color("#3b4252"), "s": Color("#3d4352")}


func _draw() -> void:
	var q: float = floorf(minf(size.x, size.y) / 12.0)
	var inizio: Vector2 = ((size - Vector2(q, q) * 12.0) / 2.0).floor()
	var colori: Dictionary = _colori()
	var righe: Array = EQ_ICON[accessorio]
	for y in 12:
		for x in 12:
			var c: String = str(righe[y])[x]
			if c != ".":
				draw_rect(Rect2(inizio + Vector2(x, y) * q, Vector2(q, q)), colori[c])
