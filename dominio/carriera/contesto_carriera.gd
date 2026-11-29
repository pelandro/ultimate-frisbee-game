class_name ContestoCarriera
extends RefCounted
## Cio' che una funzione di carriera riceve oltre allo stato: il generatore del caso (mai quello globale, regola «Caso») e i ganci verso l'esterno
## (salvare, avvisare l'interfaccia). Nel dominio non si usano Node, file o orologio: chi chiama collega i ganci. Vuoti = spenti.

var rng: Rng
var salva: Callable   # PWA: persist()
var eco_kc: Dictionary = {"key": "", "v": 1.0}   # PWA: ecoKC, il peso economico calcolato una volta a stagione
var riconoscimento: Callable   # PWA: ricGive(sr), il riconoscimento del menu iniziale (interfaccia)
var estero: Callable   # PWA: mkAbroad(t, R, visti): un giocatore vero di un club straniero (dati degli altri campionati, tappa M9); vuoto = nessuno
var cgk: Dictionary = {"key": "", "v": 1.0}   # PWA: cgk, la crescita calcolata una volta a giornata (carGrowK)


func _init(seme: int = 0) -> void:
	rng = Rng.new(seme)


func salva_ora() -> void:
	if salva.is_valid():
		salva.call()
