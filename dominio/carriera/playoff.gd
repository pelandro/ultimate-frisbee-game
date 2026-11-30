class_name Playoff
extends RefCounted
## I playoff: Serie A = scudetto (semifinali tra le prime 4, finale, finale per il 3° posto); Serie B e C = spareggio per la seconda promozione (dal 2° al 5°).
## PWA: PO_NAME, poZone, poPlay, poLoser, poSimFinal, poSimAll, poResolve, PO_RD, poLabel (30-carriera/22-playoff.js).
## poBegin e poRecord chiudono la stagione (endSeason) e arrivano con la stagione.
## Forma di una partita: [a, b, punti a, punti b, vincitore]; di un esito: {kind, teams, semi, fin, win, runner, third}.

const PO_NAME: Dictionary = {"tit": "Playoff scudetto", "pro": "Spareggio promozione", "ln": "Fase finale"}
const PO_RD: Array[String] = ["Semifinale", "Finale", "Finale per il 3° posto"]


## PWA: poZone(sr,order). La zona playoff della serie (null se il girone e' troppo piccolo).
static func zone(sr: String, order: Dictionary) -> Variant:
	var o: Array = order.get(sr, [])
	if sr == "A":
		return {"kind": "tit", "teams": o.slice(0, 4)} if o.size() >= 8 else null
	return {"kind": "pro", "teams": o.slice(1, 5)} if o.size() >= 8 else null


## PWA: poPlay(a,b). Una partita di playoff simulata alla potenza delle squadre.
static func play(sv: StatoCarriera, ctx: ContestoCarriera, a: String, b: String) -> Array:
	var r: Dictionary = PartiteSimulate.sim_match(ctx.rng, Forza.team_pow(sv, a), Forza.team_pow(sv, b), 0, Forza.car_len(sv))
	return [a, b, r["a"], r["b"], a if r["a"] > r["b"] else b]


## PWA: poLoser(m).
static func loser(m: Array) -> String:
	return m[1] if m[4] == m[0] else m[0]


## PWA: poSimFinal(semi,kind,teams,third). Finale (e, in Serie A, finale per il 3° posto) simulate dopo le semifinali.
static func sim_final(sv: StatoCarriera, ctx: ContestoCarriera, semi: Array, kind: String, teams: Array, third: Variant = null) -> Dictionary:
	var f: Array = play(sv, ctx, semi[0][4], semi[1][4])
	var tr: Variant = null
	if kind == "tit":
		tr = third if third != null else play(sv, ctx, loser(semi[0]), loser(semi[1]))
	return {"kind": kind, "teams": teams, "semi": semi, "fin": f, "win": f[4], "runner": loser(f), "third": tr}


## PWA: poSimAll(z). Tutto il tabellone simulato.
static func sim_all(sv: StatoCarriera, ctx: ContestoCarriera, z: Dictionary) -> Dictionary:
	var t: Array = z["teams"]
	var s0: Array = play(sv, ctx, t[0], t[3])
	var s1: Array = play(sv, ctx, t[1], t[2])
	return sim_final(sv, ctx, [s0, s1], z["kind"], t)


## PWA: poResolve(sr,order). Il tabellone dell'altra serie, o del tuo se non ci sei dentro: sempre simulato; quello gia' giocato (poRes) vale cosi' com'e'.
static func resolve(sv: StatoCarriera, ctx: ContestoCarriera, sr: String, order: Dictionary) -> Variant:
	if sr == sv.sr and sv.d.get("poRes"):
		return sv.d["poRes"]
	var z: Variant = zone(sr, order)
	return sim_all(sv, ctx, z) if z != null else null


## PWA: poLabel(). L'etichetta della partita di playoff in corso.
static func label(sv: StatoCarriera) -> String:
	if Mondo.is_us(sv):
		return StagioneUsa.label(sv)   # Play-in e Nationals
	if Mondo.is_ln(sv):
		return StagioneLega.label(sv)   # fasi finali delle leghe europee
	var po: Dictionary = sv.d["po"]
	return "%s · %s" % [PO_NAME[po["kind"]], PO_RD[po["round"]]]
