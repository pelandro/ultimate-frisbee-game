class_name TelaImmagine
extends RefCounted
## Una tela finta per le prove di parita': disegna i rettangoli del Pittore in un'immagine RGB, mescolando le trasparenze come il canvas.

var w: int
var h: int
var px: PackedByteArray

func _init(larghezza: int, altezza: int) -> void:
	w = larghezza
	h = altezza
	px = PackedByteArray()
	px.resize(w * h * 3)

func draw_rect(r: Rect2, c: Color, _pieno: bool = true, _spessore: float = -1.0, _aa: bool = false) -> void:
	var x0: int = maxi(0, int(round(r.position.x)))
	var y0: int = maxi(0, int(round(r.position.y)))
	var x1: int = mini(w, int(round(r.position.x + r.size.x)))
	var y1: int = mini(h, int(round(r.position.y + r.size.y)))
	var a: float = c.a
	var rgb: Array = [c.r * 255.0, c.g * 255.0, c.b * 255.0]
	for y in range(y0, y1):
		for x in range(x0, x1):
			var i: int = (y * w + x) * 3
			for k in 3:
				px[i + k] = int(round(rgb[k] * a + px[i + k] * (1.0 - a))) if a < 1.0 else int(round(rgb[k]))

func draw_string(_f: Variant, _p: Vector2, _t: String, _al: int = 0, _w: float = -1, _d: int = 16, _c: Color = Color.WHITE) -> void:
	pass


## Quanti pixel sono diversi da un'immagine attesa (RGB), oltre la tolleranza per canale.
func diversi(atteso: PackedByteArray, tolleranza: int) -> int:
	var n: int = 0
	for i in range(0, atteso.size(), 3):
		if absi(atteso[i] - px[i]) > tolleranza or absi(atteso[i + 1] - px[i + 1]) > tolleranza or absi(atteso[i + 2] - px[i + 2]) > tolleranza:
			n += 1
	return n
