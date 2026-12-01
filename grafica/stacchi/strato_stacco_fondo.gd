class_name StratoStaccoFondo
extends Node2D
## Lo sfondo delle scene laterali (tribune, pubblico, cartelloni) su uno strato suo, sotto il resto della scena. Disegnarlo costa migliaia di rettangoli,
## quindi si rifa' solo quando serve: se scorre al massimo un fotogramma si' e uno no, se e' fermo dieci volte al secondo (esultanza e bandiere).
## Nella PWA si ridisegna a ogni fotogramma: l'aspetto e' lo stesso.

const OGNI_FERMO: float = 0.1

var disegno: DisegnoStacco
var _dati: Array = []     ## [w, y, altezza dei cartelloni, u, scorrimento, esultanza, tempo]
var _chiave: Array = []   ## cio' che si vede nell'ultimo disegno
var _quando: float = -1.0
var _fotogramma: int = -10


## Chiesto da DisegnoStacco a ogni fotogramma. `adesso`: il tempo della scena.
func chiedi(dati: Array, adesso: float, scossa: Vector2) -> void:
	position = scossa
	_dati = dati
	var chiave: Array = [dati[0], roundi(float(dati[4]) * float(dati[3])), dati[5]]
	var n: int = Engine.get_process_frames()
	if _quando >= 0.0 and adesso >= _quando:
		var fermo: bool = chiave == _chiave and not bool(dati[5])
		if (fermo and adesso - _quando < OGNI_FERMO) or n - _fotogramma < 2:
			return
	_chiave = chiave
	_quando = adesso
	_fotogramma = n
	queue_redraw()


## Una scena nuova: lo sfondo di prima non vale piu'.
func azzera() -> void:
	_quando = -1.0
	_dati = []


func _draw() -> void:
	if disegno == null or _dati.is_empty():
		return
	var prima: Pittore = disegno.sc.p
	disegno.sc.p = Pittore.new(self)
	disegno.tribune.disegna(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5], _dati[6])
	disegno.sc.p = prima
