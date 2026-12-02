class_name CostruzioneProgressiva
extends Node
## Crea le righe in ordine sul thread principale. Il callback avanza restituendo true.
## Una nuova lista sostituisce la precedente. Quando esce il proprietario esce anche il lavoro.

const BUDGET_US: int = 4500

signal completata

var _passo: Callable
var _indice: int
var _totale: int


func _init() -> void:
	set_process(false)


func avvia(totale: int, passo: Callable, subito: int = 0) -> void:
	_passo = passo
	_totale = totale
	_indice = 0
	set_process(true)
	if subito > 0 or totale == 0:
		_lavora(subito)


func _process(_delta: float) -> void:
	_lavora(_totale)


func _lavora(quante: int) -> void:
	var fine: int = Time.get_ticks_usec() + BUDGET_US
	var fino: int = mini(_totale, _indice + quante)
	while _indice < fino and Time.get_ticks_usec() < fine:
		if _passo.call(_indice):
			_indice += 1
	if _indice == _totale:
		set_process(false)
		_passo = Callable()
		completata.emit()
