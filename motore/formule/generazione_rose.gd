class_name GenerazioneRose
extends RefCounted
## Rose generate (squadre inventate: partita veloce, test, riempitivi). PWA: ROLES14, SEL, agePen, makeRoster (10-sim/12-allenamenti-rose.js).
## Le rose dei club veri (realRoster e le leghe) arrivano con il cancello G2 della tappa M3.

const ROLES14: Array[String] = ["H", "H", "H", "H", "H", "H", "C", "C", "C", "C", "C", "C", "C", "C"]
const SEL: float = 1.5   # i migliori 7 su 14 sono un po' sopra la media


static func _scarti(mano: bool) -> Dictionary:
	var scarti: Dictionary = {}
	for k in Overall.KEYS:
		var g: String = "L" if k in ["lan", "buc", "spa"] else ("V" if k == "vis" else "F")
		scarti[k] = (8 if g == "L" else (5 if g == "V" else -7)) if mano else (-9 if g == "L" else (-3 if g == "V" else 7))
	return scarti


## PWA: agePen. I giovanissimi (16-18) sono meno forti, con qualche eccezione.
static func age_pen(a: int, rng: Rng) -> int:
	if a >= 19:
		return -3 if a == 19 else (-1 if a == 20 else 0)
	if rng.prossimo() < 0.1:
		return 0
	return -14 if a == 16 else (-10 if a == 17 else -6)


## PWA: makeRoster(power, seedStr). 14 giocatori con eta', talenti e statistiche; stesso seme = stessa rosa.
static func make_roster(potenza: float, seme: String) -> Array:
	var rng: Rng = Rng.da_testo(seme)
	var nomi: Array = (Dati.generazione()["nomi"] as Array).duplicate()
	var fuori: Array = []
	var base: float = potenza - SEL
	var scarti_h: Dictionary = _scarti(true)
	var scarti_c: Dictionary = _scarti(false)
	var bonus_h: float = Overall.valuta(scarti_h, "H")
	var bonus_c: float = Overall.valuta(scarti_c, "C")
	# Conserva il contributo medio dei profili alla forza della squadra.
	var quota_handler: float = float(ROLES14.count("H")) / ROLES14.size()
	var bonus_medio: float = lerpf(bonus_c, bonus_h, quota_handler)
	var tg: Callable = func() -> int: return int(clampf(Js.arrotonda(potenza + 14 + rng.intervallo(-3, 6)), 70, 99))
	for ruolo in ROLES14:
		var mano: bool = ruolo == "H"
		var scarti: Dictionary = scarti_h if mano else scarti_c
		var b: float = base if RegolePwa.solo_pwa else base + bonus_medio - (bonus_h if mano else bonus_c)
		var u: float = rng.prossimo()
		var eta: int
		if u < 0.14:
			eta = 16 + int(floorf(rng.prossimo() * 3))
		elif u < 0.66:
			eta = 19 + int(floorf(rng.prossimo() * 7))
		else:
			eta = 26 + int(floorf(rng.prossimo() * 5))
		var pen: int = age_pen(eta, rng)
		var nome: String = nomi.pop_at(int(floorf(rng.prossimo() * nomi.size())))
		var o: Dictionary = {"n": nome, "r": ruolo, "age": eta}
		o["tl"] = tg.call()
		o["tf"] = tg.call()
		o["tv"] = tg.call()
		var s: Dictionary = {}
		for k in Overall.KEYS:
			var g: String = "L" if (k == "lan" or k == "buc" or k == "spa") else ("V" if k == "vis" else "F")
			var talento: int = o["tl"] if g == "L" else (o["tv"] if g == "V" else o["tf"])
			s[k] = int(clampf(Js.arrotonda(b + scarti[k] + pen + rng.intervallo(-6, 6)), 28, Progressione.cap_val(nome, k, talento)))
		o["s"] = s
		fuori.append(o)
	return fuori
