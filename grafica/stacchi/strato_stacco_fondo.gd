class_name StratoStaccoFondo
extends Node2D
## Tribuna e cartelloni su uno strato proprio. Riusa lo sfondo fermo; durante la corsa o l’esultanza segue il fotogramma del prato.

var disegno: DisegnoStacco
var _dati: Array = []     ## [w, y, altezza dei cartelloni, u, scorrimento, esultanza, tempo]
var _chiave: Array = []


func chiedi(dati: Array, scossa: Vector2) -> void:
	position = scossa
	var chiave: Array = dati.slice(0, 7 if dati[5] else 6)
	if disegno != null and StadioOro.attivo(disegno.sc.v):
		chiave.append(disegno.sc.tick)   # le stelle si muovono anche se la tribuna è ferma
	if chiave == _chiave:
		return
	_chiave = chiave
	_dati = dati
	queue_redraw()


## Una scena nuova: lo sfondo di prima non vale piu'.
func azzera() -> void:
	_chiave = []
	_dati = []


func _draw() -> void:
	if disegno == null or _dati.is_empty():
		return
	var prima: Pittore = disegno.sc.p
	disegno.sc.p = Pittore.new(self)
	disegno.tribune.disegna(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5], _dati[6])
	disegno.sc.p = prima
