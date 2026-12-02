class_name Litigi
extends RefCounted
## I litigi nello spogliatoio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non li ha). Con l'affiatamento sotto SOGLIA, dopo una partita due giocatori possono litigare: la notizia e'
## l'avvertenza. Finche' dura, in campo rendono meno (PENA_LITIGIO nella forma del giorno) e la squadra ha un piccolo malus. Si risolve in due modi: se l'affiatamento risale in fretta
## fanno pace da soli; se dopo PARTITE_MAX partite e' ancora li', interviene il club (costa qualche credito e riporta un po' di affiatamento).
## Lo stato sta in `sv.d["lit"]` ({a, b, c0, n}), quindi si salva con la carriera; i salvataggi vecchi non lo hanno e vanno bene cosi'.

const SOGLIA: float = 35.0
const PROBABILITA: float = 0.4   # a partita, con l'affiatamento sotto soglia
const PARTITE_MAX: int = 3
const SALITA: float = 6.0   # di quanto deve crescere l'affiatamento perche' facciano pace da soli
const PACE_ALTA: float = 50.0   # oppure basta che torni a questo valore
const COSTO_CLUB: float = 20.0   # in crediti, per il fattore della serie
const AFFIATAMENTO_CLUB: float = 8.0
const MALUS_SIMULATA: float = 0.4   # punti di forza in meno nelle partite simulate


static func attivo(sv: StatoCarriera) -> Variant:
	var l: Variant = sv.d.get("lit")
	return l if l is Dictionary else null


## I nomi dei due che litigano e sono ancora in rosa (vuota se non c'e' nessun litigio).
static func coppia(sv: StatoCarriera) -> Array:
	var l: Variant = attivo(sv)
	if l == null:
		return []
	return [l["a"], l["b"]].filter(func(n: String) -> bool: return RosaLinee.by_full(sv, n) >= 0)


## Dopo ogni partita (da `Dinamica.dyn_after_match`): fa nascere un litigio o fa avanzare quello in corso.
static func dopo_partita(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var l: Variant = attivo(sv)
	if l != null:
		_avanza(sv, l)
		return
	if sv.chem >= SOGLIA or sv.squad.size() < 8 or ctx.rng.prossimo() > PROBABILITA:
		return
	var sani: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0)
	if sani.size() < 2:
		return
	var i: int = int(floorf(ctx.rng.prossimo() * sani.size()))
	var a: Dictionary = sani[i]
	sani.remove_at(i)
	var b: Dictionary = sani[int(floorf(ctx.rng.prossimo() * sani.size()))]
	sv.d["lit"] = {"a": a["full"], "b": b["full"], "c0": sv.chem, "n": 0}
	Notizie.alert_add(sv, "mood", "Avvertenza: %s e %s hanno litigato. Lo spogliatoio è teso e finché dura rendono meno in campo. Se l’affiatamento non risale, dovrà intervenire il club." % [Notizie.pname(a), Notizie.pname(b)], {"imp": true})


static func _avanza(sv: StatoCarriera, l: Dictionary) -> void:
	var a: int = RosaLinee.by_full(sv, str(l["a"]))
	var b: int = RosaLinee.by_full(sv, str(l["b"]))
	if a < 0 or b < 0:   # uno dei due non e' piu' in squadra
		sv.d["lit"] = null
		return
	var n1: String = Notizie.pname(sv.squad[a])
	var n2: String = Notizie.pname(sv.squad[b])
	l["n"] = int(l["n"]) + 1
	if sv.chem >= float(l["c0"]) + SALITA or sv.chem >= PACE_ALTA:
		sv.d["lit"] = null
		sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
		Notizie.alert_add(sv, "mood", "%s e %s hanno fatto pace da soli: l’affiatamento è risalito." % [n1, n2])
	elif int(l["n"]) >= PARTITE_MAX:
		var costo: int = mini(int(Js.arrotonda(COSTO_CLUB * float(Economia.SR_K[sv.sr]))), maxi(0, sv.cash))
		sv.cash -= costo
		sv.chem = clampf(sv.chem + AFFIATAMENTO_CLUB, 0.0, 100.0)
		sv.d["lit"] = null
		Notizie.alert_add(sv, "mood", "Il club è intervenuto nel litigio tra %s e %s: incontro con i due giocatori (−%d crediti), affiatamento in risalita." % [n1, n2, costo])
	elif int(l["n"]) == PARTITE_MAX - 1:
		Notizie.alert_add(sv, "mood", "%s e %s non hanno ancora fatto pace: alla prossima partita interverrà il club." % [n1, n2])
