class_name ContestoCarriera
extends RefCounted
## Cio' che una funzione di carriera riceve oltre allo stato: il generatore del caso (mai quello globale, regola «Caso») e i ganci verso l'esterno
## (salvare, avvisare l'interfaccia). Nel dominio non si usano Node, file o orologio: chi chiama collega i ganci. Vuoti = spenti.

var rng: Rng
## Per le prove di crescita (PWA: tools/bilanci/pagina-carriera.js): chi «gioca bene» ha piu' forza nelle sue partite simulate e piu' esperienza. Nel gioco restano 0 e 1.
var vantaggio: float = 0.0
var xp: float = 1.0
var salva: Callable   # PWA: persist()
var eco_kc: Dictionary = {"key": "", "v": 1.0}   # PWA: ecoKC, il peso economico calcolato una volta a stagione
var mercato: Callable   # PWA: buildMarket(): il mercato del giocatore, chiamato con (sv, ctx); `Mercato.collega` lo mette
var eu_campo: Callable   # PWA: euField(lk, top, fourth): chi va all'EUCF (le prime 3 + la quarta piu' forte tra i campionati: arriva con M9). Vuoto = solo le prime 3 italiane
var eu_blocca: Callable   # PWA: euBeforeNewSeason(): l'EUCF da giocare blocca la nuova stagione (M9). Vuoto = mai
var riconoscimento: Callable   # PWA: ricGive(sr), il riconoscimento del menu iniziale (interfaccia)
var estero: Callable   # PWA: mkAbroad(t, R, visti): un giocatore vero di un club straniero, chiamato con (sv, t, R, visti); vuoto = nessuno
var lega_offerta: Callable   # PWA: crossLgOffer(): offerta di lavoro di un club di un'altra lega, a inizio stagione; chiamato con (sv, ctx); `LegaIncrociata.collega` lo mette (vuoto = nessuna offerta)
var lega_tick: Callable   # PWA: crossLgTick(): scadenza delle offerte e scambi di giocatori, dopo ogni partita; chiamato con (sv, ctx)
var cgk: Dictionary = {"key": "", "v": 1.0}   # PWA: cgk, la crescita calcolata una volta a giornata (carGrowK)
var serie_k: Dictionary = {"key": "", "v": 0.0}   # solo app: il livello della serie per la resa degli allenamenti (Potenziali.livello_serie), una volta a giornata


func _init(seme: int = 0) -> void:
	rng = Rng.new(seme)


## L'esperienza di una partita simulata, moltiplicata per `xp` (nel gioco resta com'e').
func scala_xp(parti: Dictionary) -> Dictionary:
	if xp != 1.0:
		for k in parti:
			parti[k] *= xp
	return parti


func salva_ora() -> void:
	if salva.is_valid():
		salva.call()
var stadio_oro: Callable   # PWA: premiStadio(): chi sostiene il gioco ha acceso lo Stadio d'Oro (interfaccia). Vuoto = mai
