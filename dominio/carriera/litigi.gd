class_name Litigi
extends RefCounted
## I litigi nello spogliatoio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non li ha). Sotto 50 di affiatamento, dopo una partita due giocatori possono litigare. Piu' l'affiatamento
## e' basso, piu' il litigio e' probabile, grave e costoso:
##   sotto 50 (lieve):    pena in campo piccola; fanno pace da soli se l'affiatamento risale, altrimenti dopo 3 partite interviene il club
##   sotto 40:            pena media; pace da sola possibile, il club interviene dopo 3 partite (costa di piu')
##   sotto 30 (serio):    pena alta; NON si risolve da solo, il club interviene alla seconda partita (costa ancora di piu')
##   sotto 20 (gravissimo): pena altissima; non si risolve da solo e alla partita dopo il club cede uno dei due (quello con l'Overall piu' basso), rimettendoci meta' del suo valore
## La gravita' e' quella dell'affiatamento al momento del litigio e puo' solo salire. Lo stato sta in `sv.d["lit"]` ({a, b, c0, n, t}): si salva con la carriera e nei salvataggi vecchi manca.

const SOGLIE: Array[float] = [50.0, 40.0, 30.0, 20.0]   # la gravita' t e' quante soglie l'affiatamento ha passato, meno una
const PROBABILITA: Array[float] = [0.12, 0.25, 0.4, 0.6]   # a partita, per gravita'
const PENA: Array[float] = [0.5, 1.0, 1.5, 2.0]   # punti di forma in meno in partita, per ognuno dei due
const MALUS_SIMULATA: Array[float] = [0.15, 0.3, 0.45, 0.6]   # punti di forza in meno nelle partite simulate
const PARTITE_MAX: Array[int] = [3, 3, 2, 1]   # partite dopo le quali il club interviene
const COSTO_CLUB: Array[float] = [15.0, 25.0, 40.0, 0.0]   # in crediti, per il fattore della serie
const AFFIATAMENTO_CLUB: Array[float] = [8.0, 8.0, 10.0, 12.0]
const SALITA: float = 6.0   # di quanto deve crescere l'affiatamento perche' facciano pace da soli (4 a Facile e Medio)
const SALITA_FACILE: float = 4.0
const PACE_ALTA: float = 50.0   # oppure basta che torni a questo valore
const QUOTA_CESSIONE: float = 0.5   # della valutazione, nella cessione forzata (gravita' 3)
# Le battute dei due giocatori (le dicono nella vignetta e nell'avviso), una coppia per gravita'; e, una partita prima dell'intervento del club, l'avvertimento.
const FRASI_LITE: Array = [
	["Ma che passaggio era? Così non si gioca!", "Se ti smarcassi ogni tanto, te la passerei!"],
	["Basta, mi hai stufato! Sbagli sempre tu!", "Io? Impara a giocare di squadra!"],
	["Ripetilo se hai il coraggio!", "Lo ripeto quando vuoi!"],
	["Ti faccio nero, vieni qua!", "Ti aspetto, fatti sotto!"],
]
const FRASI_AVVISO: Array[String] = ["Mister, tra noi due non è cambiato niente.", "O ci pensa il club alla prossima partita, o qui non si risolve."]
const TITOLI_LITE: Array[String] = ["Lite nello spogliatoio", "Lite accesa", "Si mettono le mani addosso", "Rissa nello spogliatoio"]
## Cosa succede, per gravita' (le righe della vignetta): pena in campo (PENA), come finisce (SALITA, PARTITE_MAX) e a che prezzo.
const EFFETTI_LITE: Array = [
	["In campo: −0,5 di forma ai due.", "Pace da soli se l’affiatamento sale di 4 (di 6 da Difficile) o torna a 50.", "Altrimenti dopo 3 partite interviene il club e paga."],
	["In campo: −1 di forma ai due.", "Pace da soli se l’affiatamento sale di 4 (di 6 da Difficile) o torna a 50.", "Altrimenti dopo 3 partite interviene il club, a un costo maggiore."],
	["In campo: −1,5 di forma ai due.", "Non si risolve da solo.", "Alla seconda partita interviene il club, a un costo ancora maggiore."],
	["In campo: −2 di forma ai due.", "Non si risolve da solo.", "Alla partita dopo il club cede il meno forte dei due, a metà del suo valore."],
]
const NOMI: Array[String] = ["lieve", "medio", "serio", "gravissimo"]


## Quanto deve risalire l'affiatamento perche' i due facciano pace da soli: 4 punti a Facile e Medio (un allenamento e due partite bastano), 6 nelle altre difficolta'.
static func salita(sv: StatoCarriera) -> float:
	return SALITA_FACILE if int(Forza.car_diff(sv)["ai"]) <= 1 else SALITA


## La gravita' per un affiatamento: -1 se non c'e' rischio di litigi.
static func gravita(chem: float) -> int:
	var t: int = -1
	for i in SOGLIE.size():
		if chem < SOGLIE[i]:
			t = i
	return t


static func attivo(sv: StatoCarriera) -> Variant:
	var l: Variant = sv.d.get("lit")
	return l if l is Dictionary else null


## I nomi dei due che litigano e sono ancora in rosa (vuota se non c'e' nessun litigio).
static func coppia(sv: StatoCarriera) -> Array:
	var l: Variant = attivo(sv)
	if l == null:
		return []
	return [l["a"], l["b"]].filter(func(n: String) -> bool: return RosaLinee.by_full(sv, n) >= 0)


## Punti di forma in meno in partita per ognuno dei due (0 senza litigio).
static func pena(sv: StatoCarriera) -> float:
	var l: Variant = attivo(sv)
	return float(PENA[int(l["t"])]) if (l != null and not coppia(sv).is_empty()) else 0.0


static func malus_simulata(sv: StatoCarriera) -> float:
	var l: Variant = attivo(sv)
	return float(MALUS_SIMULATA[int(l["t"])]) if (l != null and not coppia(sv).is_empty()) else 0.0


## Dopo ogni partita (da `Dinamica.dyn_after_match`): fa nascere un litigio o fa avanzare quello in corso.
static func dopo_partita(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if RegolePwa.solo_pwa:
		return
	var l: Variant = attivo(sv)
	if l != null:
		_avanza(sv, l)
		return
	var t: int = gravita(sv.chem)
	if t < 0 or sv.squad.size() < 8 or ctx.rng.prossimo() > float(PROBABILITA[t]):
		return
	var sani: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0)
	if sani.size() < 2:
		return
	var i: int = int(floorf(ctx.rng.prossimo() * sani.size()))
	var a: Dictionary = sani[i]
	sani.remove_at(i)
	var b: Dictionary = sani[int(floorf(ctx.rng.prossimo() * sani.size()))]
	sv.d["lit"] = {"a": a["full"], "b": b["full"], "c0": sv.chem, "n": 0, "t": t}
	var n1: String = Notizie.pname(a)
	var n2: String = Notizie.pname(b)
	var frasi: Array = FRASI_LITE[t]
	Notizie.alert_add(sv, "mood", "%s: «%s» %s: «%s»" % [n1, frasi[0], n2, frasi[1]], {"imp": true})
	sv.d["vig"] = {"k": "litigio%d" % t, "t": TITOLI_LITE[t], "s": "", "e": EFFETTI_LITE[t], "f": [a["full"], b["full"]], "r": [[n1, frasi[0]], [n2, frasi[1]]]}


static func _avanza(sv: StatoCarriera, l: Dictionary) -> void:
	var a: int = RosaLinee.by_full(sv, str(l["a"]))
	var b: int = RosaLinee.by_full(sv, str(l["b"]))
	if a < 0 or b < 0:   # uno dei due non e' piu' in squadra
		sv.d["lit"] = null
		return
	var n1: String = Notizie.pname(sv.squad[a])
	var n2: String = Notizie.pname(sv.squad[b])
	l["t"] = maxi(int(l["t"]), gravita(sv.chem))   # se l'affiatamento scende ancora il litigio si aggrava
	var t: int = int(l["t"])
	l["n"] = int(l["n"]) + 1
	if t <= 1 and (sv.chem >= float(l["c0"]) + salita(sv) or sv.chem >= PACE_ALTA):
		sv.d["lit"] = null
		sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
		Notizie.alert_add(sv, "mood", "%s e %s hanno fatto pace da soli: l’affiatamento è risalito." % [n1, n2])
	elif int(l["n"]) >= int(PARTITE_MAX[t]):
		_il_club_interviene(sv, l, a, b, n1, n2)
	elif int(l["n"]) == int(PARTITE_MAX[t]) - 1:
		Notizie.alert_add(sv, "mood", "%s: «%s» %s: «%s»" % [n1, FRASI_AVVISO[0], n2, FRASI_AVVISO[1]], {"imp": true})
		sv.d["vig"] = {"k": "litigio%d" % t, "t": "Lo spogliatoio è ancora in tensione", "s": "", "e": ["Alla prossima partita interverrà il club."], "f": [str(l["a"]), str(l["b"])], "r": [[n1, FRASI_AVVISO[0]], [n2, FRASI_AVVISO[1]]]}


static func _il_club_interviene(sv: StatoCarriera, l: Dictionary, a: int, b: int, n1: String, n2: String) -> void:
	var t: int = int(l["t"])
	sv.d["lit"] = null
	if t >= 3 and sv.squad.size() > RosaLinee.SQ_MIN + 1:
		var via: Dictionary = sv.squad[a] if Overall.ovr_x(sv.squad[a]) <= Overall.ovr_x(sv.squad[b]) else sv.squad[b]
		var incasso: int = int(Js.arrotonda(float(Economia.sell_value(sv, via)) * QUOTA_CESSIONE))
		VitaGiocatori.keep_former(sv, via)
		sv.cash += incasso
		VitaGiocatori.leave_squad(sv, [via["full"]])
		sv.chem = clampf(sv.chem + float(AFFIATAMENTO_CLUB[3]), 0.0, 100.0)
		sv.mor = clampf(sv.mor - 3.0, 0.0, 100.0)
		Notizie.alert_add(sv, "mood", "Il litigio tra %s e %s è fuori controllo: il club cede %s (incassa solo %d crediti, metà del suo valore). Lo spogliatoio ritrova un po’ di calma." % [n1, n2, Notizie.pname(via), incasso])
		return
	var costo: int = mini(int(Js.arrotonda(float(COSTO_CLUB[mini(t, 2)]) * float(Economia.SR_K[sv.sr]))), maxi(0, sv.cash))
	sv.cash -= costo
	sv.chem = clampf(sv.chem + float(AFFIATAMENTO_CLUB[t]), 0.0, 100.0)
	Notizie.alert_add(sv, "mood", "Il club è intervenuto nel litigio tra %s e %s: incontro con i due giocatori (−%d crediti), affiatamento in risalita." % [n1, n2, costo])
