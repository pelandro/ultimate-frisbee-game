class_name StratoCielo
extends Node2D
## Il cielo con le nuvole dietro le tribune: si muove piano (le nuvole scorrono), quindi si ridisegna a cadenza fissa, mentre le tribune sopra restano ferme.
## Usa la stessa scena dello strato delle tribune (camera, tavolozza, stadio).

var padre: StratoScenario


func _draw() -> void:
	if padre != null:
		padre.disegna_cielo(self)
