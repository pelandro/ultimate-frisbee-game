class_name Potenza
extends RefCounted
## LA formula di forza delle squadre (una sola per tutte le leghe: docs/CONTRATTI.md) e il livello dei 7 titolari.
## PWA: PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js).
## Potenza = 60% media dei 7 migliori + 35% dall'8o al 14o + 5% dal 15o al 21o; un posto vuoto vale il piu' debole meno PW_GAP (almeno 25).
## Il LIVELLO (rosterLevel) e' un'altra cosa: media dei 7 titolari (3 handler e 4 cutter). Non si confrontano tra loro.

const PW_W: Array[float] = [0.60, 0.35, 0.05]
const PW_GAP: int = 8
const PW_LV: int = 2


## PWA: mean9 = ovrX (forza di un giocatore = Overall nel suo ruolo)
static func mean9(o: Dictionary) -> float:
	return Overall.ovr_x(o)


## PWA: powerOfVals
static func power_of_vals(vals: Array) -> float:
	var a: Array = Js.ordina_stabile(vals, func(x: float, y: float) -> float: return y - x).slice(0, 21)
	if a.is_empty():
		return 0.0
	var fill: float = maxf(25, a[a.size() - 1] - PW_GAP)
	var s: float = 0.0
	var i: int = 0
	for g in 3:
		var t: float = 0.0
		for k in 7:
			t += a[i] if i < a.size() else fill
			i += 1
		s += PW_W[g] * t / 7
	return s


## PWA: rosterPower
static func roster_power(lista: Array) -> float:
	return power_of_vals(lista.map(func(o: Dictionary) -> float: return mean9(o)))


static func _contiene(lista: Array, o: Dictionary) -> bool:   # Array.includes sugli oggetti: per identita', non per contenuto
	for x in lista:
		if is_same(x, o):
			return true
	return false


## PWA: pickSeven. In campo i migliori 3 handler e i migliori 4 cutter; se ne mancano, i migliori rimasti.
static func pick_seven(lista: Array, ruolo_di: Callable, valore_di: Callable) -> Array:
	var per_valore: Callable = func(a: Dictionary, b: Dictionary) -> float: return valore_di.call(b) - valore_di.call(a)
	var h: Array = Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return ruolo_di.call(o) == "H"), per_valore).slice(0, 3)
	var c: Array = Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return ruolo_di.call(o) == "C"), per_valore).slice(0, 4)
	var scelti: Array = h + c
	if scelti.size() < 7:
		var resto: Array = Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return not _contiene(scelti, o)), per_valore)
		scelti = scelti + resto.slice(0, 7 - scelti.size())
	return scelti


## PWA: bestSeven (handler prima, poi cutter)
static func best_seven(lista: Array) -> Array:
	var sette: Array = pick_seven(lista, func(o: Dictionary) -> String: return o["r"], mean9)
	return Js.ordina_stabile(sette, func(a: Dictionary, b: Dictionary) -> float: return (0 if a["r"] == "H" else 1) - (0 if b["r"] == "H" else 1))


## PWA: rosterLevel
static func roster_level(lista: Array) -> float:
	var b: Array = best_seven(lista)
	var s: float = 0.0
	for o in b:
		s += mean9(o)
	return s / b.size()
