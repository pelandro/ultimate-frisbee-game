class_name Allenamenti
extends RefCounted
## Allenamenti: quattro indirizzi (Tecnica, Atletismo, Difesa, Tattica), ognuno migliora un gruppo di statistiche e costa condizione. PWA: 12-allenamenti-rose.js (CATS, trainCategory, trainExpect...).
## Valgono per un giocatore in campo (GiocatoreSim) e per la scheda di una rosa (Dictionary).

const CATS: Array = [{"id": "tec", "name": "Tecnica", "keys": ["lan", "buc", "spa", "pre"]}, {"id": "atl", "name": "Atletismo", "keys": ["vel", "sca", "agi", "sal", "res"]},
	{"id": "dif", "name": "Difesa", "keys": ["dif", "tuf"]}, {"id": "tat", "name": "Tattica", "keys": ["vis"]}]
const TRAIN_COST: float = 7.0    # condizione persa con l'allenamento di squadra
const TRAIN_COST1: float = 5.0   # con quello singolo
const REST_GAIN: float = 18.0    # recuperata col Recupero
const TRAIN_K: float = 0.95      # resa di una seduta rispetto alla taratura iniziale


## PWA: catLevel(p,c).
static func cat_level(p: Variant, c: Dictionary) -> float:
	var t: float = 0.0
	for k in c["keys"]:
		t += p.get("s")[k]
	return Js.arrotonda(t / c["keys"].size())


## PWA: trainGain(t).
static func train_gain(tal: float) -> float:
	return 3.0 if tal >= 90.0 else (2.0 if tal >= 80.0 else 1.0)


static func _spec_keys(p: Variant) -> Variant:
	var sp: Variant = p.get("spec")
	return Progressione.SPECS[sp]["keys"] if (sp != null and Progressione.SPECS.has(sp)) else null


static func _pts(p: Variant, c: Dictionary, boost: float, sb: float) -> float:
	var tal: float = 0.0
	for k in c["keys"]:
		tal += Progressione.tal_of(p, k)
	tal /= c["keys"].size()
	var dev: Variant = p.get("dev")
	return TRAIN_K * (0.8 + train_gain(tal) * 0.4) * (dev if (dev != null and dev != 0.0) else 1.0) * sqrt(Progressione.age_mul(p.get("age"))) * (0.55 if c["keys"].size() < 3 else 1.0) * (boost if boost != 0.0 else 1.0) * (1.0 + sb)


## PWA: trainCategory(p,c,boost,random). Una seduta: punti in media 1,6 per un talento normale a 24-27 anni, di piu' per i giovani, quasi nulla vicino al massimo.
static func train_category(rng: Rng, p: Variant, c: Dictionary, boost: float = 1.0) -> Dictionary:
	var gained: Dictionary = {}
	var sb: float = Progressione.spec_bonus(p, c["keys"])   # indirizzo personale: piu' punti, e i punti vanno alle sue statistiche
	var sp: Variant = _spec_keys(p)
	var st: Dictionary = p.get("s")
	var pts: float = _pts(p, c, boost, sb)
	var n: int = int(floorf(pts))
	if rng.prossimo() < pts - n:
		n += 1
	for i in n:
		var el: Array = []
		for k in c["keys"]:
			if st[k] < Progressione.cap_x(p, k):
				el.append(k)
		if el.is_empty():
			break
		var t: float = 0.0
		var ws: Array = []
		for k in el:
			var r: float = clampf((Progressione.cap_x(p, k) - st[k]) / 10.0, 0.08, 1.0) * (1.0 + 2.0 * Progressione.spec_room(p) if (sp != null and sp.has(k)) else 1.0)
			t += r
			ws.append(r)
		var rr: float = rng.prossimo() * t
		var kk: String = el[0]
		for j in el.size():
			rr -= ws[j]
			if rr <= 0.0:
				kk = el[j]
				break
		if rng.prossimo() > clampf((Progressione.cap_x(p, kk) - st[kk]) / 6.0, 0.2, 1.0) * Progressione.lvl_f(st[kk]):
			continue   # vicino al massimo il punto puo' non arrivare
		gained[kk] = (gained[kk] if gained.has(kk) else 0) + 1
		st[kk] += 1
	var changes: Array = []
	var gain: int = 0
	for k in gained:
		changes.append({"k": k, "to": st[k], "from": st[k] - gained[k], "gain": gained[k]})
		gain += gained[k]
	var tutti_al_massimo: bool = true
	for k in c["keys"]:
		if st[k] < Progressione.cap_x(p, k):
			tutti_al_massimo = false
	return {"p": p, "c": c, "changes": changes, "gain": gain, "spec": sb > 0.0, "why": "ok" if gain > 0 else ("cap" if tutti_al_massimo else "none")}


## PWA: trainExpect(p,c,boost). Punti ATTESI da una seduta (media, senza toccare il giocatore).
static func train_expect(p: Variant, c: Dictionary, boost: float = 1.0) -> float:
	if c["keys"].is_empty():
		return 0.0
	var sb: float = Progressione.spec_bonus(p, c["keys"])
	var sp: Variant = _spec_keys(p)
	var st: Dictionary = p.get("s")
	var pts: float = _pts(p, c, boost, sb)
	var el: Array = []
	for k in c["keys"]:
		if st[k] < Progressione.cap_x(p, k):
			el.append(k)
	if el.is_empty():
		return 0.0
	var t: float = 0.0
	var e: float = 0.0
	for k in el:
		var r: float = clampf((Progressione.cap_x(p, k) - st[k]) / 10.0, 0.08, 1.0) * (1.0 + 2.0 * Progressione.spec_room(p) if (sp != null and sp.has(k)) else 1.0)
		t += r
		e += r * clampf((Progressione.cap_x(p, k) - st[k]) / 6.0, 0.2, 1.0) * Progressione.lvl_f(st[k])
	return pts * e / t


## PWA: trainRisk(p). Rischio di infortunio in allenamento: nullo con buona condizione, fino al 6% a condizione zero.
static func train_risk(p: Variant) -> float:
	var cd: Variant = p.get("cond")
	return clampf((45.0 - (100.0 if cd == null else float(cd))) / 45.0, 0.0, 1.0) * 0.06
