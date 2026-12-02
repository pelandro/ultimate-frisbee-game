class_name CostruzioneProgressiva
extends Node
## Crea righe in ordine sul thread principale. Il callback avanza restituendo true.
## Una nuova lista sostituisce la precedente. Quando esce il proprietario esce anche il lavoro.

signal completata

var _passo: Callable
var _indice: int
var _totale: int


func _ready() -> void:
	if _passo.is_valid():
		Navigazione.lavori.accoda(get_instance_id(), _prossima)


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())


func in_corso() -> bool:
	return _passo.is_valid()


func avvia(totale: int, passo: Callable, subito: int = 0) -> void:
	_passo = passo
	_totale = totale
	_indice = 0
	if not is_inside_tree():
		return
	Navigazione.lavori.annulla(get_instance_id())
	for i in mini(_totale, subito):
		if not Navigazione.lavori.c_e_tempo() or not _passo.call(_indice):
			break
		_indice += 1
	if _indice == _totale:
		_finita()
	else:
		Navigazione.lavori.accoda(get_instance_id(), _prossima)


func _prossima() -> int:
	if _indice < _totale:
		if not _passo.call(_indice):
			return LavoriInterfaccia.Esito.ATTESA
		_indice += 1
		if _indice < _totale:
			return LavoriInterfaccia.Esito.AVANZATO
	_finita()
	return LavoriInterfaccia.Esito.FINITO


func _finita() -> void:
	_passo = Callable()
	completata.emit()
