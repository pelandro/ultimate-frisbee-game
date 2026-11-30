class_name PacchettiUt
extends RefCounted
## I pacchetti di Ultimate Team: modello delle rarita' (puro calcolo). PWA: UT_TIER, UT_BAND, UT_PQ, UT_PITY, UT_PQN, utTier, utPackTiers, utTierOvr, UT_LINES, UT_UP_MAX, UT_UP_LINE, utUpCost, utUpWhy, utDoUp
## (10-sim/16-pacchetti.js).
## Qualita' del pacchetto q: 0 iniziale o base, 1 comprato con i gettoni, 2-5 premio del turno superato (piu' si va avanti, meglio e'), 6 vittoria del torneo. Ogni carta pesca prima la rarita'
## (tabella UT_PQ), poi l'Overall dentro la fascia. Due garanzie riducono il caso: dal pacchetto di qualita' 2 c'e' sempre almeno un Raro, in quello dei campioni almeno un Epico; «paracadute»: dopo
## UT_PITY pacchetti senza Epici o Leggende, il successivo ne contiene di sicuro uno. Il caso e' un `Rng` (come `Math.random` della PWA nel punto in cui la funzione viene chiamata).

const UT_TIER: Array[String] = ["com", "unc", "rar", "epi", "leg"]
const UT_BAND: Dictionary = {"com": [38, 49], "unc": [50, 64], "rar": [65, 79], "epi": [80, 89], "leg": [90, 96]}
## probabilita' (%) di Comune, Non comune, Raro, Epico, Leggenda per qualita'
const UT_PQ: Array = [[72.0, 16.0, 9.0, 2.5, 0.5], [60.0, 24.0, 12.0, 3.2, 0.8], [50.0, 28.0, 16.0, 5.0, 1.0], [40.0, 30.0, 21.0, 7.0, 2.0], [30.0, 30.0, 28.0, 10.0, 2.0], [20.0, 30.0, 34.0, 13.0, 3.0], [0.0, 25.0, 45.0, 24.0, 6.0]]
const UT_PITY: int = 6
const UT_PQN: Array[String] = ["Pacchetto base", "Pacchetto acquistato", "Pacchetto bronzo", "Pacchetto argento", "Pacchetto oro", "Pacchetto platino", "Super pacchetto"]


## PWA: utTier(q,rng). La rarita' di una carta (0 Comune ... 4 Leggenda).
static func ut_tier(q: int, rng: Rng) -> int:
	var t: Array = UT_PQ[clampi(q, 0, 6)]
	var r: float = rng.prossimo() * 100.0
	for i in 5:
		r -= float(t[i])
		if r < 0.0:
			return i
	return 0


## PWA: utPackTiers(q,n,pity,rng). Le rarita' delle n carte di un pacchetto di qualita' q; pity = pacchetti consecutivi senza Epici. Ritorna {tiers (in ordine crescente), pity (il nuovo valore)}.
static func ut_pack_tiers(q: int, n: int, pity: int, rng: Rng) -> Dictionary:
	var out: Array = []
	for i in n:
		out.append(ut_tier(q, rng))
	var raise: Callable = func(minimo: int) -> void:
		if int(out.max()) < minimo:
			var k: int = 0
			for i in range(1, n):
				if out[i] < out[k]:
					k = i
			out[k] = minimo   # la carta peggiore sale alla rarita' garantita
	if q >= 2:
		raise.call(2)
	if q >= 6 or pity + 1 >= UT_PITY:
		raise.call(3)
	var np: int = 0 if int(out.max()) >= 3 else pity + 1
	return {"tiers": Js.ordina_stabile(out, func(a: int, b: int) -> float: return float(a - b)), "pity": np}


## PWA: utTierOvr(t,rng). L'Overall dentro la fascia della rarita': i valori bassi sono piu' comuni.
static func ut_tier_ovr(t: int, rng: Rng) -> int:
	var b: Array = UT_BAND[UT_TIER[t]]
	return int(Js.arrotonda(float(b[0]) + float(int(b[1]) - int(b[0])) * MathJs.pow(rng.prossimo(), 1.6)))


## PWA: UT_LINES. I potenziamenti specializzati: ogni potenziamento alza un gruppo di statistiche (a meta' sopra 85).
const UT_LINES: Dictionary = {
	"t": {"n": "Tiro", "keys": ["lan", "buc", "spa"], "g": 4},
	"a": {"n": "Atletico", "keys": ["vel", "sca", "agi", "sal", "res"], "g": 3},
	"d": {"n": "Difesa", "keys": ["dif", "tuf"], "g": 4},
	"m": {"n": "Mani e testa", "keys": ["pre", "vis"], "g": 4},
}
const UT_UP_MAX: int = 4   # potenziamenti al massimo per carta
const UT_UP_LINE: int = 2   # al massimo per linea


## PWA: utUpCost(p). Il prezzo in gettoni del prossimo potenziamento.
static func ut_up_cost(p: Dictionary) -> int:
	return int(Js.arrotonda(12.0 + maxf(0.0, float(p["ovr"]) - 50.0) * 2.2 + float(int(p.get("up", 0))) * 10.0))


## PWA: utUpWhy(p,l). Perche' non si puo' potenziare («carta al massimo», «linea al massimo» o vuoto).
static func ut_up_why(p: Dictionary, l: String) -> String:
	if int(p.get("up", 0)) >= UT_UP_MAX:
		return "carta al massimo"
	var ul: Variant = p.get("ul")
	if ul is Dictionary and int(ul.get(l, 0)) >= UT_UP_LINE:
		return "linea al massimo"
	return ""


## PWA: utDoUp(p,l). Applica un potenziamento alla carta.
static func ut_do_up(p: Dictionary, l: String) -> void:
	var L: Dictionary = UT_LINES[l]
	if not (p.get("ul") is Dictionary):
		p["ul"] = {"t": 0, "a": 0, "d": 0, "m": 0}
	for k in L["keys"]:
		var s: int = int(p["s"][k])
		p["s"][k] = mini(99, s + (maxi(1, int(floorf(float(L["g"]) / 2.0))) if s >= 85 else int(L["g"])))
	p["ul"][l] = int(p["ul"][l]) + 1
	p["up"] = int(p.get("up", 0)) + 1
	p["ovr"] = Overall.ovr(p)
