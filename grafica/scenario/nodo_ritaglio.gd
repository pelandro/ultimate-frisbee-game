class_name NodoRitaglio
extends Node2D
## Un nodo che disegna ritagliato a un rettangolo (ctx.clip della PWA): Godot ritaglia un intero elemento di disegno, non una parte, quindi le cose da ritagliare
## (il cambio di scritta dei LED dei cartelloni) si disegnano in nodi come questo, uno per cartellone che scorre.

var fn: Callable = Callable()
var _pit: Pittore


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	RenderingServer.canvas_item_set_clip(get_canvas_item(), true)


## Disegna `f(pittore)` ritagliato a `area` (coordinate del nodo, che sta nell'origine del padre).
func mostra(area: Rect2, f: Callable) -> void:
	visible = true
	fn = f
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, area)
	queue_redraw()


func _draw() -> void:
	if _pit == null:
		_pit = Pittore.new(self)
	if fn.is_valid():
		fn.call(_pit)
