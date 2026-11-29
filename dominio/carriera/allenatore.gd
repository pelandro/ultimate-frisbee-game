class_name Allenatore
extends RefCounted
## Il tuo allenatore: nome, cognome e volto scelti a inizio carriera. PWA: COACH_FACES, COACH_N, COACH_S, coachClean, coachRandom, coachNorm, coachName, coachTitle, coachFace, coachInit
## (30-carriera/24-allenatore.js). Il subentro a una squadra in crisi (reliefOffer, reliefStart) arriva con la stagione e gli sponsor.

const FACCE: Array = [[1, 2, 0], [0, 3, 1], [2, 9, 2], [3, 0, 3], [4, 1, 4], [5, 13, 0], [6, 13, 1], [1, 6, 3], [0, 7, 4], [2, 12, 2], [3, 4, 1], [5, 10, 3]]   # [pelle, capelli, taglio]
const COACH_N: int = 14   # lunghezze massime di nome e cognome
const COACH_S: int = 16


## PWA: COACH_FACES. I dodici volti tra cui scegliere.
static func facce() -> Array:
	var g: Dictionary = Dati.generazione()
	var out: Array = []
	for f in FACCE:
		out.append({"hair": g["capelli"][f[1]], "skin": g["pelle"][f[0]], "style": f[2], "hs": 1, "bw": 1, "hd": 1})
	return out


## PWA: coachClean(t,max). Solo lettere, apostrofi, spazi, punti e trattini; spazi ripuliti; al massimo `max` caratteri.
static func clean(t: Variant, maxi_: int) -> String:
	var s: String = "" if t == null else (t if t is String else Js.stringa(t))
	var re: RegEx = RegEx.create_from_string("[^\\p{L}' .-]")
	s = re.sub(s, "", true)
	var sp: RegEx = RegEx.create_from_string("\\s+")
	s = sp.sub(s, " ", true).strip_edges()
	return s.left(maxi_)


## PWA: coachRandom(rnd). «Personaggio casuale»; rnd e' un Callable che restituisce un numero in [0,1).
static func random(rnd: Callable) -> Dictionary:
	var g: Dictionary = Dati.generazione()
	var nomi: Array = g["nomi"]
	var cogn: Array = g["cognomi"]
	var n: String = nomi[int(floorf(float(rnd.call()) * nomi.size()))]
	var s: String = cogn[int(floorf(float(rnd.call()) * cogn.size()))]
	var f: Array = facce()
	return {"n": n, "s": s, "lk": (f[int(floorf(float(rnd.call()) * f.size()))] as Dictionary).duplicate()}


## PWA: coachNorm(c,rnd). Nome e cognome ripuliti; quello che manca o non e' valido viene scelto a caso (il caso si estrae comunque, come nella PWA).
static func norm(c: Variant, rnd: Callable) -> Dictionary:
	var r: Dictionary = random(rnd)
	if c == null:
		return r
	var n: String = clean(c.get("n"), COACH_N)
	var s: String = clean(c.get("s"), COACH_S)
	var lk: Variant = c.get("lk")
	var look: Dictionary = r["lk"]
	if lk is Dictionary and lk.get("hair") and lk.get("skin"):
		look = Aspetto.DEF_LOOK.duplicate()
		look.merge(lk, true)
	return {"n": n if n != "" else r["n"], "s": s if s != "" else r["s"], "lk": look}


## PWA: coachName().
static func nome(sv: StatoCarriera) -> String:
	var c: Variant = sv.d.get("coach")
	return "%s %s" % [c["n"], c["s"]] if c is Dictionary else ""


## PWA: coachTitle().
static func titolo(sv: StatoCarriera) -> String:
	var c: Variant = sv.d.get("coach")
	return "Coach %s" % c["s"] if c is Dictionary else ""


## PWA: coachFace(lk). Posizione del volto tra i dodici (-1 se non e' uno di quelli).
static func faccia(lk: Variant) -> int:
	if not (lk is Dictionary):
		return -1
	var f: Array = facce()
	for i in f.size():
		if f[i]["hair"] == lk.get("hair") and f[i]["skin"] == lk.get("skin") and f[i]["style"] == lk.get("style"):
			return i
	return -1


## PWA: coachInit(). Un allenatore sempre uguale per la stessa carriera; la partenza e' «dal cuore» se non detto altro.
static func init(sv: StatoCarriera) -> void:
	if not sv.d.get("coach"):
		var r: Rng = Rng.new(Js.hash_str("coach|%s|%d" % [sv.team, sv.int0("seed")]))
		sv.d["coach"] = norm(null, func() -> float: return r.prossimo())
	if not sv.d.get("start"):
		sv.d["start"] = "cuore"
