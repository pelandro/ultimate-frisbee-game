class_name Tendenza
extends RefCounted
## La freccia di tendenza di un giocatore della tua rosa (scelta dell'app, docs/DIFFERENZE-NOTE.md): in crescita (verde), stabile (giallo), in calo (arancione).
## Guarda solo l'Overall che si vede, mai il potenziale: confronta l'Overall di oggi con quello di FINESTRA partite fa (l'estate conta come una partita,
## cosi' l'eta' che pesa si vede subito e resta visibile per buona parte della stagione). Per non farla tremolare, una freccia cambia solo quando la
## differenza supera la soglia di entrata e torna stabile solo quando scende sotto quella di uscita (isteresi).
## Stato in `p.tnd` = {h: gli Overall osservati (il piu' vecchio per primo), s: -1, 0, 1}. Nei salvataggi vecchi manca: si parte stabili.

const FINESTRA: int = 10
const ENTRA: float = 0.8   # punti di Overall nella finestra per accendere la freccia
const ESCE: float = 0.4   # sotto questo torna stabile
const NOMI: Array[String] = ["in calo", "stabile", "in crescita"]


static func _stato(p: Dictionary) -> Dictionary:
	if not (p.get("tnd") is Dictionary):
		p["tnd"] = {"h": [snappedf(Overall.ovr_x(p), 0.01)], "s": 0}
	return p["tnd"]


## -1 in calo, 0 stabile, 1 in crescita.
static func verso(p: Dictionary) -> int:
	return int(_stato(p)["s"])


static func nome(p: Dictionary) -> String:
	return NOMI[verso(p) + 1]


## Registra l'Overall di adesso (dopo ogni partita, giocata o simulata, e dopo l'estate) e aggiorna la freccia.
static func osserva(p: Dictionary) -> void:
	var t: Dictionary = _stato(p)
	var h: Array = t["h"]
	h.append(snappedf(Overall.ovr_x(p), 0.01))
	while h.size() > FINESTRA + 1:
		h.pop_front()
	var d: float = float(h[-1]) - float(h[0])
	var s: int = int(t["s"])
	if d >= ENTRA:
		s = 1
	elif d <= -ENTRA:
		s = -1
	elif (s == 1 and d < ESCE) or (s == -1 and d > -ESCE):
		s = 0
	t["s"] = s


static func osserva_rosa(sv: StatoCarriera) -> void:
	if RegolePwa.solo_pwa:
		return
	for p in sv.squad:
		osserva(p)
