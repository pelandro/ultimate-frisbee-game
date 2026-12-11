class_name ManichinoUt
extends Control
## Il manichino a pixel scuro che indossa la divisa scelta e gli accessori equipaggiati (PWA: eqDoll, 40-modalita/07-ut-equipaggiamento.js): una griglia 32x54 con forme semplici, poi il contorno dove un pixel
## vuoto tocca la figura. `kit` = {s, p, c, b, m} come in `EquipaggiamentoUt`; `on` = {accessorio: rarita'}.

const W: int = 32
const H: int = 54
const COLORI_RARITA: Array = ["#9aa8a0", "#4da3ff", "#b36bff"]

var divisa_campo: Dictionary = {}
var sul_campo: bool = false
var in_tuffo: bool = false
var ritratto_skin: Texture2D
var kit: Dictionary = EquipaggiamentoUt.EQ_KIT0.duplicate():
	set(v):
		kit = v
		queue_redraw()
## La divisa Oro Nero dei premi, sopra quella scelta.
var oro: bool = false:
	set(v):
		oro = v
		queue_redraw()
var on: Dictionary = {}:
	set(v):
		on = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(120, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ombra(c: String, k: float) -> Color:
	return Pittore.colore(Pittore.shade(c, k))


func _disegna_divisa() -> void:
	var scala: float = maxf(1.0, floorf(minf(size.x / (34.0 if in_tuffo else 20.0), size.y / 30.0)))
	if sul_campo:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Stadio.PAL_BASE["grass"]))
		draw_rect(Rect2(Vector2(size.x * 0.75, 0), Vector2(size.x * 0.25, size.y)), Color(Stadio.PAL_BASE["grass2"]))
		draw_line(Vector2(size.x * 0.75, 0), Vector2(size.x * 0.75, size.y), Color(Stadio.PAL_BASE["line"]), 2.0)
	if ritratto_skin != null:
		var originale: Vector2 = ritratto_skin.get_size()
		var fattore: float = minf((size.x - 12.0) / originale.x, (size.y - 12.0) / originale.y)
		var misura: Vector2 = (originale * fattore).round()
		draw_texture_rect(ritratto_skin, Rect2(((size - misura) / 2.0).round(), misura), false)
		return
	var base: Vector2 = Vector2(roundf(size.x / 2.0), roundf(size.y / 2.0 + (4.0 if in_tuffo else 10.0) * scala))
	draw_set_transform(base, 0.0, Vector2.ONE * scala)
	var pittore: Pittore = Pittore.new(self)
	if in_tuffo:
		OminoInTuffo.disegna(pittore, -1.0, 0.0, divisa_campo, DisegnoOmini.DEF_LOOK, 1, 3.0)
		pittore.rett(13, -9, 3, 1, Color.WHITE)
	else:
		DisegnoOmini.new(pittore, null, null).puppet(0, 0, divisa_campo, DisegnoOmini.DEF_LOOK, 1, "idle", 0, 0, 0, {"view": 2})
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not divisa_campo.is_empty():
		_disegna_divisa()
		return
	var g: Array = []
	for y in H:
		var riga: Array = []
		riga.resize(W)
		riga.fill("")
		g.append(riga)
	var f: Callable = func(k: String) -> Variant: return COLORI_RARITA[on[k]] if on.has(k) else null
	var boot: Variant = f.call("boot")
	var glove: Variant = f.call("glove")
	var band: Variant = f.call("band")
	var drink: Variant = f.call("drink")
	var veste: Dictionary = EquipaggiamentoUt.EQ_KIT_ORO if oro else kit
	var C: Dictionary = {"b": Color("#2b2f3a"), "B": Color("#3d4352"), "b2": Color("#22252e"), "s": Color(veste["s"]), "s2": _ombra(veste["s"], -0.22), "t": Color(veste["b"]), "t2": _ombra(veste["b"], -0.22),
			"p": Color(veste["p"]), "p2": _ombra(veste["p"], -0.22), "c": Color(veste["c"]), "c2": _ombra(veste["c"], -0.22), "f": Color("#1a1d25"), "w": Color("#f4f6fb")}
	if str(veste["m"]) == "oro":
		C["f"] = Color(str(Stadio.KIT_ORO["shoe"]))
		C["f2"] = _ombra(str(Stadio.KIT_ORO["shoe"]), -0.3)
		C["m"] = Color(str(Stadio.KIT_ORO["man"]))
		C["m2"] = _ombra(str(Stadio.KIT_ORO["man"]), -0.25)
	if boot != null:
		C["f"] = Color(boot)
		C["f2"] = _ombra(boot, -0.3)
	if glove != null:
		C["g"] = Color(glove)
		C["g2"] = _ombra(glove, -0.3)
	if band != null:
		C["a"] = Color(band)
	if drink != null:
		C["d"] = Color(drink)
		C["d2"] = _ombra(drink, -0.3)
	var R: Callable = func(x: int, y: int, w: int, h: int, c: String) -> void:
		for j in range(y, y + h):
			for i in range(x, x + w):
				if j >= 0 and j < H and i >= 0 and i < W:
					g[j][i] = c
	for y in 14:
		for x in W:
			var dx: float = float(x) + 0.5 - 16.0
			var dy: float = float(y) + 0.5 - 7.5
			if dx * dx + dy * dy <= 31.0:
				g[y][x] = "b2" if dx > 2.2 else "b"   # testa tonda, senza volto
	R.call(12, 3, 2, 2, "B")
	R.call(11, 5, 1, 2, "B")
	R.call(14, 13, 4, 2, "b")
	R.call(17, 13, 1, 2, "b2")
	R.call(10, 15, 12, 13, "s")
	R.call(10, 15, 1, 1, "")
	R.call(21, 15, 1, 1, "")
	R.call(20, 16, 2, 12, "s2")
	R.call(10, 27, 12, 1, "s2")   # maglia
	R.call(7, 16, 3, 4, "s")
	R.call(8, 15, 2, 1, "s")
	R.call(22, 16, 3, 4, "s2")
	R.call(22, 15, 2, 1, "s2")   # maniche
	R.call(7, 20, 3, 9, "b")
	R.call(22, 20, 3, 9, "b")
	R.call(24, 20, 1, 9, "b2")
	R.call(9, 20, 1, 9, "b2")   # braccia
	if str(veste["m"]) != "uni":
		for y in range(15, 28):
			for x in range(10, 22):
				if g[y][x] == "s" or g[y][x] == "s2":
					if EquipaggiamentoUt.eq_pat_hit(str(veste["m"]), (float(x) - 9.5) / 12.0, (float(y) - 14.5) / 13.0):
						g[y][x] = "t" if g[y][x] == "s" else "t2"   # motivo della maglia
	if str(veste["m"]) == "oro":   # maniche e filetto dorati
		R.call(7, 16, 3, 4, "m")
		R.call(8, 15, 2, 1, "m")
		R.call(22, 16, 3, 4, "m2")
		R.call(22, 15, 2, 1, "m2")
		R.call(10, 28, 1, 6, "m")
		R.call(21, 28, 1, 6, "m2")
	if band != null:
		R.call(7, 21, 3, 2, "a")
	R.call(7, 29, 3, 3, "g" if glove != null else "b")
	R.call(22, 29, 3, 3, "g" if glove != null else "b")
	if glove != null:
		R.call(9, 29, 1, 3, "g2")
		R.call(24, 29, 1, 3, "g2")
	R.call(10, 28, 12, 6, "p")
	R.call(20, 28, 2, 6, "p2")
	R.call(15, 32, 2, 2, "")
	R.call(10, 33, 5, 1, "p2")
	R.call(17, 33, 5, 1, "p2")   # pantaloncini
	R.call(11, 34, 4, 8, "b")
	R.call(17, 34, 4, 8, "b")
	R.call(14, 34, 1, 8, "b2")
	R.call(20, 34, 1, 8, "b2")   # gambe
	R.call(11, 42, 4, 6, "c")
	R.call(17, 42, 4, 6, "c")
	R.call(14, 42, 1, 6, "c2")
	R.call(20, 42, 1, 6, "c2")
	R.call(11, 44, 4, 1, "c2")
	R.call(17, 44, 4, 1, "c2")   # calzettoni con la riga
	R.call(10, 48, 5, 3, "f")
	R.call(17, 48, 5, 3, "f")
	R.call(10, 48, 1, 1, "")
	R.call(21, 48, 1, 1, "")   # scarpe (scarpini se equipaggiati)
	if boot != null:
		R.call(10, 50, 5, 1, "f2")
		R.call(17, 50, 5, 1, "f2")
		R.call(11, 49, 2, 1, "w")
		R.call(19, 49, 2, 1, "w")
	if drink != null:
		R.call(23, 26, 4, 7, "d")
		R.call(23, 26, 4, 1, "w")
		R.call(26, 27, 1, 6, "d2")
		R.call(24, 28, 1, 3, "w")   # lattina nella mano destra
	var k: float = minf(size.x / float(W), size.y / float(H + 2))
	var o: Vector2 = Vector2((size.x - float(W) * k) / 2.0, 0.0)
	draw_rect(Rect2(o + Vector2(5.0 * k, float(H) * k), Vector2(22.0 * k, 2.0 * k)), Color(0, 0, 0, 0.35))
	for y in H:
		for x in W:
			var c: String = g[y][x]
			var colore: Color = Color.TRANSPARENT
			if c != "":
				colore = C.get(c, Color.TRANSPARENT)
			else:
				for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var yy: int = y + d[1]
					var xx: int = x + d[0]
					if yy >= 0 and yy < H and xx >= 0 and xx < W and g[yy][xx] != "":
						colore = Color("#0b0d12")   # contorno
						break
			if colore.a > 0.0:
				draw_rect(Rect2(o + Vector2(float(x) * k, float(y) * k), Vector2(k + 0.5, k + 0.5)), colore)
