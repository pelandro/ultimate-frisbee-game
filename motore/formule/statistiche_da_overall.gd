class_name StatisticheDaOverall
extends RefCounted
## Statistiche di un giocatore con l'Overall voluto, esatto: il ruolo da' il profilo (handler = lanci, cutter = fisico, defender = difesa e agilita'),
## che a livelli alti si appiattisce; si cerca per bisezione la media che da' proprio quell'Overall. Il rumore usa il generatore del giocatore.
## PWA: UT_OFF, utStats, statsLineaDifesa (10-sim/22-statistiche-da-overall.js).

const UT_OFF: Dictionary = {
	"D": {"lan": -8, "buc": -9, "spa": -9, "vis": 1, "dif": 13, "sal": 6, "sca": 5, "tuf": 8, "vel": 6, "res": 5, "pre": -3, "agi": 6},
	"H": {"lan": 8, "buc": 8, "spa": 8, "vis": 5, "dif": -7, "sal": -7, "sca": -7, "tuf": -7, "vel": -7, "res": -7, "pre": -2, "agi": -5},
	"C": {"lan": -9, "buc": -9, "spa": -9, "vis": -3, "dif": 7, "sal": 7, "sca": 7, "tuf": 7, "vel": 7, "res": 7, "pre": 6, "agi": 7},
	# profilo «bilanciato» (26-ruolo-bilanciato.js): a meta' tra handler e cutter, round((H + C) / 2). Lo usano le giocatrici Women con mete e assist simili
	"B": {"lan": 0, "buc": 0, "spa": 0, "vis": 1, "dif": 0, "sal": 0, "sca": 0, "tuf": 0, "vel": 0, "res": 0, "pre": 2, "agi": 1},
}


static func _imposta(st: Dictionary, b: float, scarti: PackedFloat64Array, rumore: PackedFloat64Array) -> void:
	for i in Overall.KEYS.size():
		st[Overall.KEYS[i]] = int(clampf(Js.arrotonda(b + scarti[i] + rumore[i]), 25, 99))


## Gli estremi producono le stesse statistiche in tutto l'intervallo
## quando ogni valore dopo arrotondamento e clamp è identico.
static func _stesso_esito(lo: float, hi: float, scarti: PackedFloat64Array, rumore: PackedFloat64Array) -> bool:
	for i in Overall.KEYS.size():
		var minore: float = clampf(Js.arrotonda(lo + scarti[i] + rumore[i]), 25, 99)
		var maggiore: float = clampf(Js.arrotonda(hi + scarti[i] + rumore[i]), 25, 99)
		if minore != maggiore:
			return false
	return true


## PWA: utStats(role, ovr, rng)
static func ut_stats(ruolo: String, ovr: float, rng: Rng) -> Dictionary:
	var sc: float = maxf(0.2, 1.0 - (ovr - 60.0) / 45.0) if ovr >= 60 else 1.0
	var off: Dictionary = UT_OFF[ruolo]
	var scarti: PackedFloat64Array = PackedFloat64Array()
	var rumore: PackedFloat64Array = PackedFloat64Array()
	# Il prodotto è invariato lungo la ricerca. Le due somme restano separate,
	# nello stesso ordine, per conservare i risultati ai limiti di arrotondamento.
	for k: String in Overall.KEYS:
		scarti.append(float(off[k]) * sc)
		rumore.append((rng.prossimo() - 0.5) * 8.0)
	var lo: float = 0.0
	var hi: float = 150.0
	var rr: String = "H" if ruolo == "H" else "C"   # il valore della carta e' l'Overall nel ruolo, non la media di tutte le statistiche
	var st: Dictionary = {}
	for i in 26:
		if i >= 10 and (i - 10) % 4 == 0 and _stesso_esito(lo, hi, scarti, rumore):
			break
		var mid: float = (lo + hi) / 2
		_imposta(st, mid, scarti, rumore)
		if Overall.rate(st, rr) < ovr and Overall.rate(st, "D") < ovr:
			lo = mid
		else:
			hi = mid
	_imposta(st, (lo + hi) / 2, scarti, rumore)
	return st


static func _miglior_lancio(st: Dictionary, discendente: bool) -> String:
	var migliore: String = "lan"
	for k in ["buc", "spa"]:
		if (st[k] > st[migliore]) if discendente else (st[k] < st[migliore]):
			migliore = k
	return migliore


## PWA: statsLineaDifesa(st, ovr). Handler che gioca soprattutto nella linea di difesa: stesso Overall, ma piu' difesa, agilita' e velocita'. Modifica st.
static func stats_linea_difesa(st: Dictionary, ovr: float) -> Dictionary:
	var target: float = ovr - 1.2
	var i: int = 0
	while i < 40 and Overall.rate(st, "D") < target:
		for k in ["dif", "agi", "vel", "tuf", "sca"]:
			st[k] = mini(99, st[k] + 1)
		var g: int = 0
		while g < 40 and Overall.rate(st, "H") > ovr + 0.4:
			var k2: String = _miglior_lancio(st, true)
			st[k2] = maxi(25, st[k2] - 1)
			g += 1
		i += 1
	var g2: int = 0
	while g2 < 40 and Overall.rate(st, "H") < ovr - 0.4:
		var k3: String = _miglior_lancio(st, false)
		st[k3] = mini(99, st[k3] + 1)
		g2 += 1
	return st
