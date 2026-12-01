class_name ProvaCarica
extends Control
## PWA: la prova del caricamento nella scheda «Comandi» (#sTest, #sDist, updTest): si tiene premuto il cerchio e l'anello si riempie con la distanza.

const TB: float = 60.0

var _imp: Node
var _inizio: int = -1
var _d: float = 0.0
var _cerchio: Control
var _metri: Label


func _init(imp: Node) -> void:
	_imp = imp
	custom_minimum_size = Vector2(130, TB + 44)
	_cerchio = Control.new()
	_cerchio.name = "cerchio"
	_cerchio.anchor_left = 0.5
	_cerchio.anchor_right = 0.5
	_cerchio.offset_left = -TB / 2.0
	_cerchio.offset_right = TB / 2.0
	_cerchio.offset_top = 8.0
	_cerchio.offset_bottom = 8.0 + TB
	_cerchio.draw.connect(_disegna)
	_cerchio.gui_input.connect(_tocco)
	add_child(_cerchio)
	_metri = TemaPixel.etichetta("Prova", 20, Color.WHITE)
	_metri.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metri.anchor_right = 1.0
	_metri.offset_top = TB + 18.0
	_metri.offset_bottom = TB + 44.0
	add_child(_metri)
	set_process(false)


func premuta() -> bool:
	return _inizio >= 0


func _tocco(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (e as InputEventMouseButton).pressed:
			avvia()
		else:
			ferma()
		_cerchio.accept_event()


func avvia() -> void:
	_inizio = Time.get_ticks_msec()
	set_process(true)
	_process(0.0)


## Rilasciando resta scritta l'ultima distanza.
func ferma() -> void:
	_inizio = -1
	set_process(false)
	_cerchio.queue_redraw()


func _process(_delta: float) -> void:
	_d = GestiPartita.distanza_carica((Time.get_ticks_msec() - _inizio) / 1000.0, int(_imp.ottieni("carica_velocita")), int(_imp.ottieni("carica_rallentamento")))
	_metri.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_metri.text = "%d m" % int(Js.arrotonda(_d)) + ((" · " + Traduttore.tr_testo("sparo")) if _d >= Campo.SPARO_D else "")
	_cerchio.queue_redraw()


## PWA: .tbtn con l'anello (.ring): i trattini a 20 m e a SPARO_D, il riempimento da bianco a verde.
func _disegna() -> void:
	var c: Vector2 = Vector2(TB, TB) / 2.0
	var r: float = TB * 0.44
	_cerchio.draw_circle(c, TB / 2.0, Color("#2e4361"))
	_cerchio.draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.55), TB * 0.11)
	if premuta():
		var p: float = clampf(_d / GestiPartita.CH_MAX, 0.0, 1.0)
		_cerchio.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * p, 48, Color8(int(255 - 192 * p), int(255 - 46 * p), int(255 - 124 * p)), TB * 0.09)
	for m in [GestiPartita.CH_D1, Campo.SPARO_D]:
		var dir: Vector2 = Vector2.from_angle(-PI / 2.0 + m / GestiPartita.CH_MAX * TAU)
		_cerchio.draw_line(c + dir * TB * 0.37, c + dir * TB * 0.51, Color.WHITE, 2.0)
	_cerchio.draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), Color.WHITE, 3.0)   # la freccia del pulsante
	_cerchio.draw_polyline(PackedVector2Array([c + Vector2(4, -8), c + Vector2(12, 0), c + Vector2(4, 8)]), Color.WHITE, 3.0)
