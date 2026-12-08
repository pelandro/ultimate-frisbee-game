class_name RaggiUt
extends Control
## I raggi di luce che girano dietro il disco mentre il pacchetto si carica, e dietro una carta Epica o Leggendaria appena girata (apertura dei pacchetti di Ultimate Team).
## Solo grafica, disegnata a codice. Efficienza: lo spicchio si costruisce una volta; a ogni passo dell'animazione cambiano solo angolo e forza (un Tween), e il disegno
## ruota lo stesso spicchio con draw_set_transform: niente array o nodi creati per fotogramma. Si ridisegna solo mentre l'animazione cambia qualcosa.

const QUANTI: int = 12   # raggi (meta' nel colore, meta' bianchi e piu' tenui)

var colore: Color = Color.WHITE
## Lunghezza dei raggi in pixel, dal centro del riquadro (possono uscire dal riquadro: il disegno non e' tagliato).
var raggio: float = 120.0
var angolo: float = 0.0:
	set(v):
		angolo = v
		queue_redraw()
## 0 spenti, 1 pieni: insieme crescono la luce e la lunghezza.
var forza: float = 0.0:
	set(v):
		forza = v
		queue_redraw()
var _spicchio: PackedVector2Array


func _init(c: Color = Color.WHITE, r: float = 120.0) -> void:
	colore = c
	raggio = r
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var largo: float = r * tan(PI / float(QUANTI) * 0.45)
	_spicchio = PackedVector2Array([Vector2.ZERO, Vector2(r, -largo), Vector2(r, largo)])


func _draw() -> void:
	if forza <= 0.0:
		return
	var c: Vector2 = size / 2.0
	var scala: float = 0.55 + 0.45 * forza
	# l'alone: tre cerchi sovrapposti, piu' chiari verso il centro
	for i in 3:
		var a: Color = colore
		a.a = 0.16 * forza
		draw_circle(c, raggio * scala * (0.62 - 0.17 * float(i)), a)
	var forte: Color = colore
	forte.a = 0.42 * forza
	var tenue: Color = Color(1, 1, 1, 0.16 * forza)
	for i in QUANTI:
		draw_set_transform(c, angolo + TAU * float(i) / float(QUANTI), Vector2(scala, scala))
		draw_colored_polygon(_spicchio, forte if i % 2 == 0 else tenue)
	draw_set_transform(Vector2.ZERO)
