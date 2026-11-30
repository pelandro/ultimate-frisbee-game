class_name FormatiLeghe
extends RefCounted
## I campionati europei: quali sono, i club di ognuno e il loro livello. PWA: LN_DEF, LN_OLD, LN_CL, LN_BY, LN_NAMES, lnInitialTier, lnClubRows (37-leghe/01-formati.js).
## Qui solo i dati derivati che servono alle rose; le fasi della stagione (gironi, playoff, promozioni) sono in `StagioneLega`.

static var _by: Dictionary = {}
static var _ids: Array = []


## PWA: LN_IDS. Le leghe nell'ordine dei dati.
static func ids() -> Array:
	if _ids.is_empty():
		_ids = (Dati.leghe()["def"] as Dictionary).keys()
	return _ids


## PWA: LN_DEF[lk].
static func def(lk: String) -> Dictionary:
	return Dati.leghe()["def"][lk]


## PWA: lnInitialTier(lk,t). Il livello di partenza di un club dei dati (il Regno Unito riunisce N2 in N1; il Belgio ha la mappa dei vecchi livelli).
static func initial_tier(lk: String, t: String) -> String:
	if lk == "UK" and t == "N2":
		return "N1"
	if lk == "BE":
		var m: Dictionary = Dati.leghe()["old"]["BE"]["map"]
		return str(m[t]) if m.has(t) and Js.vero(m[t]) else t
	return t


## PWA: LN_BY. club -> {lk, t (livello), g (girone dei dati), p (forza iniziale)}.
static func by() -> Dictionary:
	if _by.is_empty():
		var cl: Dictionary = Dati.leghe()["cl"]
		var ovr_pow: Dictionary = Dati.ovr()["pow"]
		var fix: Dictionary = Dati.leghe()["pow_fix"]
		for lk in ids():
			for r in cl[lk]:
				var n: String = r[0]
				var p: Variant = ovr_pow.get(n)
				if not Js.vero(p):
					p = fix.get(n)
				if not Js.vero(p):
					p = r[3]
				_by[n] = {"lk": lk, "t": initial_tier(lk, str(r[1])), "g": r[2], "p": p}
	return _by


## PWA: LN_NAMES. Tutti i club delle leghe europee.
static func names() -> Array:
	var out: Array = []
	var cl: Dictionary = Dati.leghe()["cl"]
	for lk in ids():
		for r in cl[lk]:
			out.append(r[0])
	return out


## PWA: lnWomen(lk) (parte). La lega e' femminile.
static func donne(lk: String) -> bool:
	return Js.vero(def(lk).get("w"))
