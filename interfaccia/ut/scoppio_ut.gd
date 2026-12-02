class_name ScoppioUt
extends Control
## Uno scoppio di quadratini colorati che parte dal centro del riquadro (apertura dei pacchetti di Ultimate Team: carte rare, epiche e leggendarie). Si toglie da solo quando finisce.
## Solo grafica: niente numeri casuali del motore (il caso e' uno suo) e nessun effetto sulla partita.

var _pezzi: Array = []   # {p: Vector2, v: Vector2, t: float, durata: float, colore: Color, lato: float}
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## `quanti` quadratini nel `colore` dato (con qualche bianco in mezzo), lanciati con `forza` pixel al secondo.
func avvia(colore: Color, quanti: int, forza: float) -> void:
	for i in quanti:
		var ang: float = _caso.randf() * TAU
		var vel: float = forza * (0.35 + _caso.randf() * 0.65)
		_pezzi.append({"p": Vector2.ZERO, "v": Vector2(cos(ang), sin(ang)) * vel + Vector2(0.0, -forza * 0.25), "t": 0.0, "durata": 0.55 + _caso.randf() * 0.5,
			"colore": colore if i % 4 != 0 else Color.WHITE, "lato": 3.0 + float(_caso.randi() % 3)})
	set_process(true)


func _process(dt: float) -> void:
	var vivi: Array = []
	for z in _pezzi:
		z["t"] += dt
		if z["t"] < z["durata"]:
			z["v"] += Vector2(0.0, 380.0) * dt   # cadono piano
			z["p"] += z["v"] * dt
			vivi.append(z)
	_pezzi = vivi
	queue_redraw()
	if _pezzi.is_empty():
		queue_free()


func _draw() -> void:
	var c: Vector2 = size / 2.0
	for z in _pezzi:
		var a: float = 1.0 - float(z["t"]) / float(z["durata"])
		var col: Color = z["colore"]
		col.a = clampf(a * 1.5, 0.0, 1.0)
		var l: float = z["lato"]
		draw_rect(Rect2(c + (z["p"] as Vector2) - Vector2(l, l) / 2.0, Vector2(l, l)), col)
