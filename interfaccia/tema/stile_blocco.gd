class_name StileBlocco
extends StyleBox
## Il riquadro «a blocco» della PWA (22-tema-azzurro.css): bordo, sfumatura di luce in alto, filo chiaro interno, spessore sotto il pulsante o ombra dietro il pannello.
## Spessore, alone e ombra si disegnano fuori dal rettangolo, come le box-shadow: non spostano niente nell'impaginazione.

@export_storage var fondo: Color = Color.TRANSPARENT
@export_storage var bordo: Color = Color.TRANSPARENT
@export_storage var spessore: int = 2
@export_storage var luce: float = 0.0   # quanto bianco in alto (sfumatura fino al 60% dell'altezza)
@export_storage var filo: float = 0.0   # filo chiaro di 3 pixel sotto il bordo superiore
@export_storage var ombra_dentro: float = 0.0   # filo scuro di 3 pixel sopra il bordo inferiore
@export_storage var base: int = 0   # spessore in basso, del colore `colore_base`
@export_storage var colore_base: Color = Color.TRANSPARENT
@export_storage var alone: int = 0   # contorno esterno del colore `colore_base` (pannelli)
@export_storage var ombra: int = 0   # ombra spostata in basso a destra (pannelli)
@export_storage var giu: int = 0   # pulsante premuto: il blocco scende


func margini(m: Vector2) -> void:
	content_margin_left = m.x
	content_margin_right = m.x
	content_margin_top = m.y + giu
	content_margin_bottom = maxf(0.0, m.y - giu)


func _draw(tela: RID, area: Rect2) -> void:
	var r: Rect2 = Rect2(area.position + Vector2(0, giu), area.size)
	if ombra > 0:
		_pieno(tela, Rect2(r.position + Vector2(ombra, ombra), r.size).grow(alone), Color(0, 0, 0, 0.28))
	if alone > 0:
		_pieno(tela, r.grow(alone), colore_base)
	if base > 0:
		_pieno(tela, Rect2(r.position.x, r.end.y, r.size.x, base), colore_base)
	_pieno(tela, r, bordo)
	var d: Rect2 = r.grow(-spessore)
	_pieno(tela, d, fondo)
	if luce > 0.0:
		var h: float = floorf(d.size.y * 0.6)
		var punti: PackedVector2Array = PackedVector2Array([d.position, Vector2(d.end.x, d.position.y), Vector2(d.end.x, d.position.y + h), Vector2(d.position.x, d.position.y + h)])
		var su: Color = Color(1, 1, 1, luce)
		var sotto: Color = Color(1, 1, 1, 0)
		RenderingServer.canvas_item_add_polygon(tela, punti, PackedColorArray([su, su, sotto, sotto]))
	if filo > 0.0:
		_pieno(tela, Rect2(d.position, Vector2(d.size.x, 3)), Color(1, 1, 1, filo))
	if ombra_dentro > 0.0:
		_pieno(tela, Rect2(d.position.x, d.end.y - 3, d.size.x, 3), Color(0, 0, 0, ombra_dentro))


func _pieno(tela: RID, r: Rect2, c: Color) -> void:
	if c.a > 0.0 and r.size.x > 0.0 and r.size.y > 0.0:
		RenderingServer.canvas_item_add_rect(tela, r, c)
