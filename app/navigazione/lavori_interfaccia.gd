class_name LavoriInterfaccia
extends Node
## Un solo budget per la preparazione in scena. I lavori pronti avanzano a turno.
## Un passo in attesa cede il resto del fotogramma agli altri.

signal passo_lento(id: int, nome: String, durata_us: int)

enum Esito { AVANZATO, ATTESA, FINITO }

const BUDGET_US: int = 4500

## Il budget si applica tra i passi. Gli strumenti possono misurare ogni callback.
var budget_us: int = BUDGET_US
var profila: bool = false
var statistiche: Dictionary = {}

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
		_fine = Time.get_ticks_usec() + maxi(1, budget_us)
	return Time.get_ticks_usec() < _fine


func registra(id: int, nome: String, durata_us: int, esito: int) -> void:
	var chiave: String = "%d/%s" % [id, nome]
	if not statistiche.has(chiave) and statistiche.size() >= 128:
		statistiche.erase(statistiche.keys()[0])
	var dati: Dictionary = statistiche.get_or_add(chiave, {
		"callback": 0, "passi": 0, "attese": 0, "oltre_budget": 0,
		"totale_us": 0, "massimo_us": 0, "campioni_us": PackedInt32Array(),
	})
	dati["callback"] += 1
	dati["passi"] += int(esito != Esito.ATTESA)
	dati["attese"] += int(esito == Esito.ATTESA)
	dati["oltre_budget"] += int(durata_us > budget_us)
	dati["totale_us"] += durata_us
	dati["massimo_us"] = maxi(dati["massimo_us"], durata_us)
	if dati["callback"] <= 1024:
		dati["campioni_us"].append(durata_us)
	if durata_us > budget_us:
		passo_lento.emit(id, nome, durata_us)


func _process(_delta: float) -> void:
	var attesa: Array[int] = []
	while not _turni.is_empty() and c_e_tempo():
		var id: int = _turni.pop_front()
		var passo: Callable = _lavori[id]
		if not passo.is_valid():
			_lavori.erase(id)
			continue
		var inizio: int = Time.get_ticks_usec() if profila else 0
		var esito: int = passo.call()
		if profila:
			var durata: int = Time.get_ticks_usec() - inizio
			registra(id, str(passo.get_method()), durata, esito)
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
