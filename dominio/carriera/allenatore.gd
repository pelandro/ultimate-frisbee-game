class_name Allenatore
extends RefCounted
## Il tuo allenatore: nome, cognome e volto scelti a inizio carriera. PWA: COACH_FACES, COACH_N, COACH_S, coachClean, coachRandom, coachNorm, coachName, coachTitle, coachFace, coachInit
## (30-carriera/24-allenatore.js), compreso il subentro a una squadra in crisi (reliefOffer, reliefStart).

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


## PWA: reliefOffer(sr,not). Una delle cinque squadre piu' deboli della serie (diversa da quella gia' proposta).
static func relief_offer(sr: String, escludi: Variant, ctx: ContestoCarriera) -> String:
	var team: Dictionary = Dati.italia()["team"]
	var serie: Array = (Dati.italia()["serie"][sr] as Array).duplicate()
	var c: Array = Js.ordina_stabile(serie, func(a: String, b: String) -> float: return float(team[a]["power"]) - float(team[b]["power"])).slice(0, 5).filter(func(n: String) -> bool: return n != escludi)
	return c[int(floorf(ctx.rng.prossimo() * float(c.size())))]


## PWA: reliefStart(). Gioca «a vuoto» tutte le giornate tranne l'ultima, finche' la squadra non e' davvero in zona crisi (le ultime tre); poi imposta l'obiettivo salvezza.
static func relief_start(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var names: Array = sv.d["mem"][sv.sr]
	var n: int = names.size()
	var sched: Array = sv.d["sched"]
	var R: int = sched.size()
	var ui: int = names.find(sv.team)
	var rk: int = n
	var largo: int = Forza.car_len(sv)
	for t in 30:
		sv.d["tab"] = Calendario.fresh_tab(names)
		sv.d["res"] = []
		var pl: float = minf(0.9, float(t) / 20.0)   # se la squadra non vuole proprio sprofondare, dai tentativi successivi perde qualche partita in piu'
		for r in R - 1:
			for ij in sched[r]:
				var i: int = ij[0]
				var j: int = ij[1]
				var a: String = names[i]
				var b: String = names[j]
				var sc: Array = Campionato.sim_power(sv, ctx, a, b)
				var sa: int = sc[0]
				var sb: int = sc[1]
				if (i == ui or j == ui) and ctx.rng.prossimo() < pl:
					var lo: int = int(floorf(ctx.rng.prossimo() * float(largo - 3)))
					sa = lo if i == ui else largo
					sb = largo if i == ui else lo
				Calendario.add_res(sv.d["tab"], a, b, sa, sb)
				if i == ui:
					sv.d["res"].append({"opp": b, "su": sa, "so": sb})
				elif j == ui:
					sv.d["res"].append({"opp": a, "su": sb, "so": sa})
		rk = Calendario.ranking(sv.d["tab"], names).find(sv.team) + 1
		if rk > n - 3:
			break   # penultima, terzultima o ultima: abbastanza in crisi
	sv.round = R - 1
	sv.d["w0"] = sv.d["tab"][sv.team]["w"]
	sv.d["sgp"] = R - 1   # le giornate prima del tuo arrivo la squadra le ha giocate (e si e' allenata)
	Campionato.league_advance(sv, ctx)   # le altre serie arrivano alla stessa altezza della stagione
	sv.mor = 45.0
	sv.d["chem"] = 40
	sv.d["obj"] = {"rel": 1, "tgt": n - Campionato.PROMO, "txt": "Salvezza (non tra le ultime %d)" % Campionato.PROMO, "exp": rk, "reward": int(Js.arrotonda(float(36 + Campionato.PROMO * 4) * float(Economia.SR_K[sv.sr])))}
	sv.d["sp"] = null
	Sponsor.sp_offer(sv, ctx)   # anche qui gli sponsor offrono tre contratti sull'obiettivo salvezza
	var pts: int = int(sv.d["tab"][sv.team]["pts"])
	var sicura: String = Calendario.ranking(sv.d["tab"], names)[n - Campionato.PROMO - 1]
	var gap: int = int(sv.d["tab"][sicura]["pts"]) - pts
	Notizie.news(sv, "%s ha nominato %s nuovo allenatore: %dª su %d a una giornata dalla fine%s." % [sv.team, nome(sv), rk, n, (", %d %s dalla salvezza" % [gap, "punti" if gap > 1 else "punto"]) if gap > 0 else ", appena sopra la zona retrocessione"])
	Notizie.alert_add(sv, "club", "%s ha nominato %s nuovo allenatore. Siete %dª su %d a una giornata dalla fine: serve la salvezza." % [sv.team, nome(sv), rk, n])
