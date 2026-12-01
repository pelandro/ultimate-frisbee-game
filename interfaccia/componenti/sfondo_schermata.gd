class_name SfondoSchermata
extends Control
## Lo sfondo delle schermate della PWA: sfumatura azzurro grigio e righe da vecchio schermo (22-tema-azzurro.css, .screen).

const ALTO: Color = Color("#4a678f")
const MEZZO: Color = Color("#3d5779")
const BASSO: Color = Color("#2f4463")
const META_ALTEZZA: float = 0.38


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w: float = size.x
	var m: float = floorf(size.y * META_ALTEZZA)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, m), Vector2(0, m)]), PackedColorArray([ALTO, ALTO, MEZZO, MEZZO]))
	draw_polygon(PackedVector2Array([Vector2(0, m), Vector2(w, m), Vector2(w, size.y), Vector2(0, size.y)]), PackedColorArray([MEZZO, MEZZO, BASSO, BASSO]))
	var y: float = 0.0
	while y < size.y:
		draw_rect(Rect2(0, y, w, 2), Color(0, 0, 0, 0.06))
		y += 4.0
