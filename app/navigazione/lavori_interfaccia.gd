class_name LavoriInterfaccia
extends Node
## Un solo budget per la preparazione in scena. I lavori pronti avanzano a turno.
## Un passo in attesa cede il resto del fotogramma agli altri.

enum Esito { AVANZATO, ATTESA, FINITO }

const BUDGET_US: int = 4500

var _lavori: Dictionary[int, Callable] = {}
var _turni: Array[int] = []
var _frame: int = -1
var _fine: int = 0


func _ready() -> void:
	# Gli eventi, i cambi scena e le normali elaborazioni dei controlli vengono prima.
	process_priority = 20
	set_process(not _turni.is_empty())


func accoda(id: int, passo: Callable) -> void:
	if not _lavori.has(id):
		_turni.append(id)
	_lavori[id] = passo
	set_process(true)


func annulla(id: int) -> void:
	_lavori.erase(id)
	_turni.erase(id)


func c_e_tempo() -> bool:
	var frame: int = Engine.get_process_frames()
	if frame != _frame:
		_frame = frame
		_fine = Time.get_ticks_usec() + BUDGET_US
	return Time.get_ticks_usec() < _fine


func _process(_delta: float) -> void:
	var attesa: Array[int] = []
	while not _turni.is_empty() and c_e_tempo():
		var id: int = _turni.pop_front()
		var passo: Callable = _lavori[id]
		if not passo.is_valid():
			_lavori.erase(id)
			continue
		var esito: int = passo.call()
		if _lavori.get(id) != passo or _turni.has(id):
			continue  # il passo ha sostituito o annullato il lavoro
		match esito:
			Esito.AVANZATO:
				_turni.append(id)
			Esito.ATTESA:
				attesa.append(id)
			Esito.FINITO:
				_lavori.erase(id)
	for id in attesa:
		if _lavori.has(id) and not _turni.has(id):
			_turni.append(id)
	set_process(not _turni.is_empty())
