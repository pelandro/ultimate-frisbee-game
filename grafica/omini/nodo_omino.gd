class_name NodoOmino
extends Node2D
## Un giocatore in campo come strato trattenuto (piano, sezione 3.5): ombra, cerchi, omino e barretta dell'energia registrati una volta
## (RegistroDisegno) e ripetuti da Godot finche' la posa non cambia; quando il giocatore si sposta soltanto cambia la posizione del nodo.

var registro: RegistroDisegno = RegistroDisegno.new()
var chiave: Array = []
var ancora: Vector2i = Vector2i.ZERO   # dove stava il giocatore quando il disegno e' stato registrato
var mano: Vector2i = Vector2i.ZERO     # la mano vicina, relativa all'ancora (il disco in mano la segue)


func _draw() -> void:
	registro.ridisegna(self)   # i rettangoli sono registrati dove stava il giocatore; lo spostamento lo fa position
