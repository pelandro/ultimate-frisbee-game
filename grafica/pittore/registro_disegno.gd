class_name RegistroDisegno
extends RefCounted
## Una tela finta per il Pittore: conserva i rettangoli invece di disegnarli. Serve agli strati trattenuti (piano, sezione 3.5): un omino si
## «disegna» qui solo quando cambia la posa, e il suo nodo ripete i rettangoli a ogni fotogramma senza costo di script.

var rett: Array[Rect2] = []
var colori: PackedColorArray = PackedColorArray()


func draw_rect(r: Rect2, c: Color, _pieno: bool = true, _spessore: float = -1.0, _aa: bool = false) -> void:
	rett.append(r)
	colori.append(c)


func svuota() -> void:
	rett.clear()
	colori.clear()


## Ripete i rettangoli su una tela vera (nel suo _draw()), spostati di (dx, dy).
func ridisegna(su: CanvasItem, dx: float = 0.0, dy: float = 0.0) -> void:
	var o: Vector2 = Vector2(dx, dy)
	for i in rett.size():
		var r: Rect2 = rett[i]
		su.draw_rect(Rect2(r.position + o, r.size), colori[i])
