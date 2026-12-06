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


## La bisezione di ut_stats valuta l'Overall decine di volte per giocatore: con i dizionari di Overall.rate era la parte
## più costosa della preparazione delle rose (catalogo di Ultimate Team, forze dei club, carriera). Qui le statistiche
## stanno in un array nello stesso ordine di Overall.KEYS e i pesi in array nello stesso ordine di Overall.ROLE_W: ogni
## somma ripete le stesse moltiplicazioni e addizioni, nello stesso ordine, quindi il risultato è identico bit per bit.
## Le tabelle nascono con la classe e poi si leggono soltanto: anche il thread della mappa Precocita chiama ut_stats.
static var _indici_ruolo: Dictionary[String, PackedInt32Array] = _crea_indici()
static var _pesi_ruolo: Dictionary[String, PackedFloat64Array] = _crea_pesi()


static func _crea_indici() -> Dictionary[String, PackedInt32Array]:
	var out: Dictionary[String, PackedInt32Array] = {}
	for r: String in Overall.ROLE_W:
		var indici: PackedInt32Array = PackedInt32Array()
		for k: String in Overall.ROLE_W[r]:
			indici.append(Overall.KEYS.find(k))
		out[r] = indici
	return out


static func _crea_pesi() -> Dictionary[String, PackedFloat64Array]:
	var out: Dictionary[String, PackedFloat64Array] = {}
	for r: String in Overall.ROLE_W:
		var pesi: PackedFloat64Array = PackedFloat64Array()
		var w: Dictionary = Overall.ROLE_W[r]
		for k: String in w:
			pesi.append(float(w[k]))
		out[r] = pesi
	return out


## Il valore di ogni statistica con la media b: Js.arrotonda e il limite 25-99, scritti nel ciclo perché in GDScript una
## chiamata per ognuna delle dodici statistiche, a ogni passo della bisezione, costerebbe più del calcolo. (b + scarto) + rumore:
## stesso ordine delle somme di prima.
static func _imposta(valori: PackedFloat64Array, b: float, scarti: PackedFloat64Array, rumore: PackedFloat64Array) -> void:
	for i in valori.size():
		var x: float = b + scarti[i] + rumore[i]
		var r: float = floorf(x)
		if x - r >= 0.5:
			r += 1.0
		valori[i] = clampf(r, 25, 99)


## Gli estremi producono le stesse statistiche in tutto l'intervallo
## quando ogni valore dopo arrotondamento e clamp è identico.
static func _stesso_esito(lo: float, hi: float, scarti: PackedFloat64Array, rumore: PackedFloat64Array) -> bool:
	for i in scarti.size():
		var x: float = lo + scarti[i] + rumore[i]
		var r: float = floorf(x)
		if x - r >= 0.5:
			r += 1.0
		var y: float = hi + scarti[i] + rumore[i]
		var q: float = floorf(y)
		if y - q >= 0.5:
			q += 1.0
		if clampf(r, 25, 99) != clampf(q, 25, 99):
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
	var indici_r: PackedInt32Array = _indici_ruolo[rr]
	var pesi_r: PackedFloat64Array = _pesi_ruolo[rr]
	var indici_d: PackedInt32Array = _indici_ruolo["D"]
	var pesi_d: PackedFloat64Array = _pesi_ruolo["D"]
	var n_r: int = indici_r.size()
	var n_d: int = indici_d.size()
	var valori: PackedFloat64Array = PackedFloat64Array()
	valori.resize(Overall.KEYS.size())
	for i in 26:
		if i >= 10 and (i - 10) % 4 == 0 and _stesso_esito(lo, hi, scarti, rumore):
			break
		var mid: float = (lo + hi) / 2
		_imposta(valori, mid, scarti, rumore)
		# Overall.rate nel ruolo e da difensore, come prima: stesse somme nello stesso ordine.
		var t_r: float = 0.0
		for j in n_r:
			t_r += pesi_r[j] * valori[indici_r[j]]
		var sotto: bool = t_r < ovr
		if sotto:
			var t_d: float = 0.0
			for j in n_d:
				t_d += pesi_d[j] * valori[indici_d[j]]
			sotto = t_d < ovr
		if sotto:
			lo = mid
		else:
			hi = mid
	_imposta(valori, (lo + hi) / 2, scarti, rumore)
	var st: Dictionary = {}
	for i in Overall.KEYS.size():
		st[Overall.KEYS[i]] = int(valori[i])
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
