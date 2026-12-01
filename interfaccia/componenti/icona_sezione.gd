class_name IconaSezione
extends Control
## Le icone delle sei sezioni della carriera, del tasto «Menu» e della schermata del titolo, con gli stessi tratti dei disegni della PWA (20-html/04b-guscio-carriera.html, su una griglia di 32).

const LATO: float = 32.0
## Per ogni icona: le spezzate (coordinate in fila) e i cerchi/archi [x, y, raggio, da, a] in gradi.
const DISEGNI: Dictionary = {
	"home": {"s": [[4, 15, 16, 5, 28, 15], [8, 13, 8, 27, 24, 27, 24, 13], [13, 27, 13, 20, 19, 20, 19, 27]], "a": []},
	"roster": {"s": [], "a": [[11, 11, 4.2, 0, 360], [22, 12, 3.4, 0, 360], [11, 26, 8, 180, 360], [22.8, 25.6, 5.6, 185, 360]]},
	"train": {"s": [[4, 12, 4, 20], [8, 9, 8, 23], [24, 9, 24, 23], [28, 12, 28, 20], [8, 16, 24, 16]], "a": []},
	"market": {"s": [[4, 12, 28, 12], [6, 12, 8, 6, 24, 6, 26, 12], [7, 12, 7, 26, 25, 26, 25, 12], [13, 26, 13, 19, 19, 19, 19, 26]], "a": []},
	"event": {"s": [[9, 5, 23, 5, 23, 12], [9, 12, 9, 5], [9, 8, 4, 8], [23, 8, 28, 8], [16, 19, 16, 24], [11, 27, 21, 27]], "a": [[16, 12, 7, 0, 180], [9, 8, 6, 90, 180], [23, 8, 6, 0, 90]]},
	"club": {"s": [[4, 28, 28, 28], [6, 28, 6, 13], [26, 28, 26, 13], [3, 13, 16, 4, 29, 13, 3, 13], [12, 28, 12, 19, 20, 19, 20, 28]], "a": []},
	"menu": {"s": [[4, 8, 28, 8], [4, 16, 28, 16], [4, 24, 28, 24]], "a": []},
	# la schermata del titolo (02-menu-impostazioni.html): coppa, disco (due ellissi), carte e tabellone del torneo
	"coppa": {"s": [[9, 5, 23, 5, 23, 12], [9, 12, 9, 5], [9, 8, 4, 8], [23, 8, 28, 8], [16, 19, 16, 24], [11, 27, 21, 27]], "a": [[16, 12, 7, 0, 180], [9, 8, 5, 90, 180], [23, 8, 5, 0, 90]]},
	"disco": {"s": [], "a": [], "e": [[16, 16, 13, 6.5], [16, 16, 6, 3]]},
	"carte": {"s": [[5, 9, 19, 9, 19, 28, 5, 28, 5, 9], [13, 9, 13, 4, 27, 4, 27, 23, 19, 23]], "a": []},
	"torneo": {"s": [[4, 6, 12, 6, 12, 14, 4, 14, 4, 6], [4, 18, 12, 18, 12, 26, 4, 26, 4, 18], [12, 10, 18, 10, 18, 22, 12, 22], [18, 16, 28, 16]], "a": []},
}

var nome: String
var colore: Color


func _init(quale: String, lato: float, tinta: Color) -> void:
	nome = quale
	colore = tinta
	custom_minimum_size = Vector2(lato, lato)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var k: float = minf(size.x, size.y) / LATO
	draw_set_transform((size - Vector2(LATO, LATO) * k) / 2.0, 0.0, Vector2(k, k))
	var d: Dictionary = DISEGNI[nome]
	for s in d["s"]:
		var punti: PackedVector2Array = PackedVector2Array()
		for i in range(0, s.size(), 2):
			punti.append(Vector2(s[i], s[i + 1]))
		draw_polyline(punti, colore, 2.4)
	for a in d["a"]:
		draw_arc(Vector2(a[0], a[1]), a[2], deg_to_rad(a[3]), deg_to_rad(a[4]), 20, colore, 2.4)
	for e in d.get("e", []):   # ellissi: [x, y, raggio orizzontale, raggio verticale]
		var giro: PackedVector2Array = PackedVector2Array()
		for i in 33:
			giro.append(Vector2(e[0] + cos(TAU * i / 32.0) * e[2], e[1] + sin(TAU * i / 32.0) * e[3]))
		draw_polyline(giro, colore, 2.4)
