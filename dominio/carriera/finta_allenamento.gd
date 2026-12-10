class_name FintaAllenamento
extends RefCounted
## Il falso allenamento individuale (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non ce l'ha). Con il morale basso, quando fai allenare un giocatore da solo, puo' saltare la seduta e mandare
## una foto finta per fregare la societa': la seduta non vale nulla per lui e la societa' lo multa, cosi' il morale scende ancora e basta.
## Sotto MORALE_MAX la probabilita' parte da P_BASE e cresce di P_STEP per ogni punto di morale in meno, fino a P_MAX. Dal morale 40 in su non succede mai.

## Le probabilita' sono state abbassate (erano 0,06 + 0,007 a punto, fino a 0,2: con tre lavori individuali a settimana capitava quasi sempre).
## In piu' (Imprevisti): al massimo una foto falsa a settimana per tutta la squadra e una a stagione per giocatore.
const MORALE_MAX: float = 40.0
const P_BASE: float = 0.04
const P_STEP: float = 0.004
const P_MAX: float = 0.12
const MULTA_MORALE: float = 4.0
const FRASI: Array[String] = ["Mister, eccomi in palestra: guarda la foto!", "Quella foto è un falso: multa, e il morale ne risente."]


## La probabilita' che un giocatore salti la seduta individuale con questo morale.
static func probabilita(mor: float) -> float:
	if mor >= MORALE_MAX or RegolePwa.solo_pwa:
		return 0.0
	return minf(P_MAX, P_BASE + (MORALE_MAX - mor) * P_STEP)


## Tira il dado per un giocatore in allenamento individuale. Se salta: morale in giu', notizia e vignetta in attesa. Ritorna vero se ha saltato.
static func prova(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> bool:
	var pr: float = probabilita(sv.mor)
	if pr <= 0.0 or not Imprevisti.finta_possibile(sv, str(p["full"])) or ctx.rng.prossimo() >= pr:
		return false
	Imprevisti.segna_finta(sv, str(p["full"]))
	sv.mor = clampf(sv.mor - MULTA_MORALE, 0.0, 100.0)
	var n: String = Notizie.pname(p)
	Notizie.alert_add(sv, "mood", "%s: «%s» Società: «%s»" % [n, FRASI[0], FRASI[1]], {"imp": true})
	sv.d["vig"] = {"k": "finta", "t": "Foto falsa", "s": "Ha saltato l’allenamento e ha mandato una foto finta.", "e": ["Salta l’allenamento.", "Morale −4 per la multa della società."],
		"f": [str(p["full"])], "r": [[n, FRASI[0]], ["Società", FRASI[1]]]}
	return true
