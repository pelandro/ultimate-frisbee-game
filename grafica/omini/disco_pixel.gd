class_name DiscoPixel
extends RefCounted
## Il disco a pixel (fuori da disegno_omini.gd per non farlo crescere troppo).

## PWA: pdiscSprite(x,y,spin,sz,tl,inv). Disco a pixel: sz 0 in mano, 1 in volo basso, 2 in volo alto; tl inclinazione; inv capovolto (hammer).
static func disegna(p: Pittore, xf: float, yf: float, spin: float, sz: int, tl: int, inv: bool) -> void:
	var x: int = _ri(xf)
	var y: int = _ri(yf)
	var w: int = 11 if sz == 2 else (9 if sz == 1 else 7)
	var h: int = 4 if sz == 2 else 3
	var h0: int = -(h >> 1)
	var rows: Array = []
	for r in h:
		var sh: int = (tl if r < 2 else -tl) if h == 4 else (tl if r == 0 else (-tl if r == h - 1 else 0))
		rows.append([x - (w >> 1) + sh, y + h0 + r, w])
	if sz != 0:
		p.span_grow(rows, 2, "rgba(22,26,43,.42)")
	p.span_grow(rows, 1, Pittore.OUT)
	var top: String = "#b9c6d8" if inv else "#ffffff"
	var bot: String = "#ffffff" if inv else "#b9c6d8"
	for i in rows.size():
		var rw: Array = rows[i]
		p.px(rw[0], rw[1], rw[2], 1, bot if i == h - 1 else "#f6f8f4")
	p.px(rows[0][0] + 1, rows[0][1], w - 2, 1, top)
	var m: Array = rows[h >> 1]
	p.px(m[0] + posmod(int(spin) % (w - 2) + (w - 2), w - 2), m[1], 2, 1, "#7f9bd0")


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))
