class_name ContestoCarriera
extends RefCounted
## Cio' che una funzione di carriera riceve oltre allo stato: il generatore del caso (mai quello globale, regola «Caso») e i ganci verso l'esterno
## (salvare, avvisare l'interfaccia). Nel dominio non si usano Node, file o orologio: chi chiama collega i ganci. Vuoti = spenti.

var rng: Rng
var salva: Callable   # PWA: persist()
var eco_kc: Dictionary = {"key": "", "v": 1.0}   # PWA: ecoKC, il peso economico calcolato una volta a stagione
var mercato: Callable   # PWA: buildMarket(): il mercato del giocatore (dipende dai dati degli altri campionati, tappa M9)
var eu_campo: Callable   # PWA: euField(lk, top, fourth): chi va all'EUCF (le prime 3 + la quarta piu' forte tra i campionati: arriva con M9). Vuoto = solo le prime 3 italiane
var eu_blocca: Callable   # PWA: euBeforeNewSeason(): l'EUCF da giocare blocca la nuova stagione (M9). Vuoto = mai
var riconoscimento: Callable   # PWA: ricGive(sr), il riconoscimento del menu iniziale (interfaccia)
var estero: Callable   # PWA: mkAbroad(t, R, visti): un giocatore vero di un club straniero (dati degli altri campionati, tappa M9); vuoto = nessuno
var cgk: Dictionary = {"key": "", "v": 1.0}   # PWA: cgk, la crescita calcolata una volta a giornata (carGrowK)


func _init(seme: int = 0) -> void:
	rng = Rng.new(seme)


func salva_ora() -> void:
	if salva.is_valid():
		salva.call()
