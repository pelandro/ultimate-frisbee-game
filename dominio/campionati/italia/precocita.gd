class_name Precocita
extends RefCounted
## Precocita' dei giovani veri: per chi ha fino a PREC_AGE anni la fascia del margine di crescita dipende soprattutto da quanto e' avanti rispetto ai coetanei
## (livello di oggi meno livello della sua serie); una parte resta a caso (PREC_W). Le proporzioni delle fasce non cambiano.
## PWA: PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js).
## Livello «dominio»: costruisce la mappa chiamando RoseVere (motore), che a sua volta riceve questa funzione come parametro.

const PREC_AGE: int = 23
const PREC_W: float = 0.7

static var _mappa: Variant = null   # null = non ancora costruita; {} = in costruzione (le rose di prova usano la fascia a caso)


static func azzera() -> void:
	_mappa = null


## PWA: realPrec(full, age). Posizione tra i coetanei (0-1) oppure null.
static func valore(full: String, age: int) -> Variant:
	if age > PREC_AGE:
		return null
	if _mappa == null:
		_mappa = {}
		var tutti: Array = []
		var it: Dictionary = Dati.italia()
		for sr in ["A", "B", "C"]:
			for n in it["serie"][sr]:
				if not it["real"].has(n):
					continue
				var r: Array = RoseVere.real_roster(it["real"][n], "prec|" + n, Italia.real_opt(n, 7), valore)
				var lv: float = Potenza.roster_level(r)
				for o in r:
					if not o["gen"] and o["age"] <= PREC_AGE:
						tutti.append({"k": "%s|%d" % [o["full"], o["age"]], "age": o["age"], "z": Overall.ovr_x(o) - lv})
		var m: Dictionary = {}
		for x in tutti:
			var coetanei: Array = tutti.filter(func(y: Dictionary) -> bool: return absi(maxi(y["age"], 15) - maxi(x["age"], 15)) <= 1)
			var lo: int = 0
			var eq: int = 0
			for y in coetanei:
				if y["z"] < x["z"]:
					lo += 1
				elif y["z"] == x["z"]:
					eq += 1
			m[x["k"]] = (lo + eq / 2.0) / coetanei.size()
		_mappa = m
	return (_mappa as Dictionary).get("%s|%d" % [full, age])


## PWA: precMix(p, h). Mescola precocita' e caso e riporta il risultato a una distribuzione uniforme.
static func mescola(p: float, h: float) -> float:
	var a: float = PREC_W
	var b: float = 1 - PREC_W
	var x: float = a * p + b * h
	if x < b:
		return x * x / (2 * a * b)
	if x <= a:
		return (x - b / 2) / a
	return 1 - (1 - x) * (1 - x) / (2 * a * b)
