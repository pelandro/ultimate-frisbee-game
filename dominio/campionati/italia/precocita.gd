class_name Precocita
extends RefCounted
## Precocita' dei giovani veri: per chi ha fino a PREC_AGE anni la fascia del margine di crescita dipende soprattutto da quanto e' avanti rispetto ai coetanei
## (livello di oggi meno livello della sua serie); una parte resta a caso (PREC_W). Le proporzioni delle fasce non cambiano.
## PWA: PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js).
## Livello «dominio»: costruisce la mappa chiamando RoseVere (motore), che a sua volta riceve questa funzione come parametro.

const PREC_AGE: int = 23
const PREC_W: float = MescolaPrecocita.PREC_W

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
		var per_eta: Dictionary = {}
		var it: Dictionary = Dati.italia()
		for sr in ["A", "B", "C"]:
			for n in it["serie"][sr]:
				if not it["real"].has(n):
					continue
				var r: Array = RoseVere.real_roster(it["real"][n], "prec|" + n, Italia.real_opt(n, 7), valore)
				var lv: float = Potenza.roster_level(r)
				for o in r:
					if not o["gen"] and o["age"] <= PREC_AGE:
						var eta: int = maxi(o["age"], 15)
						var z: float = Overall.ovr_x(o) - lv
						tutti.append({"k": "%s|%d" % [o["full"], o["age"]], "age": eta, "z": z})
						if not per_eta.has(eta):
							per_eta[eta] = []
						per_eta[eta].append(z)
		var m: Dictionary = {}
		for x in tutti:
			var n: int = 0
			var lo: int = 0
			var eq: int = 0
			for eta in range(x["age"] - 1, x["age"] + 2):
				var coetanei: Array = per_eta.get(eta, [])
				n += coetanei.size()
				for z in coetanei:
					if z < x["z"]:
						lo += 1
					elif z == x["z"]:
						eq += 1
			m[x["k"]] = (lo + eq / 2.0) / n
		_mappa = m
	return (_mappa as Dictionary).get("%s|%d" % [full, age])


## PWA: precMix(p, h): la formula sta nel motore (MescolaPrecocita), perche' la generazione delle rose vere la usa.
static func mescola(p: float, h: float) -> float:
	return MescolaPrecocita.mescola(p, h)
