class_name FuoriStagione
extends RefCounted
## La preparazione estiva: gli infortuni si chiudono, le date libere diventano sedute. PWA: SEASON_MIN, sessFor, seasonReady, offTrain, offTrainMail (30-carriera/28-allenamenti-fuori-stagione.js).
## Manca offTrainSessions (quante sedute): conta le partite dei playoff e della coppa europea e arriva con loro.

const SEASON_MIN: int = 11


## PWA: sessFor(m). Una seduta prima del debutto, poi una ogni n partite.
static func sess_for(sv: StatoCarriera, m: int) -> int:
	return int(ceilf(float(maxi(0, m)) / float(Forza.car_diff(sv)["n"])))


## PWA: seasonReady(). Lo stop estivo chiude infortuni e assenze (anche delle altre squadre) e riporta la condizione al massimo.
static func season_ready(sv: StatoCarriera) -> void:
	for p in sv.squad:
		p["inj"] = 0
		p["injNew"] = false
		p["injBig"] = 0
		p["abs"] = 0
		p["cond"] = 100
		p["tr"] = false
		p["hang"] = 0
		p["raise"] = 0
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		for p in rost[n]:
			p["inj"] = 0
			p["cond"] = 100
			p.erase("raise")
	sv.d["tTeam"] = false


## PWA: offTrain(sessions). Le sedute estive: tutta la squadra con l'indirizzo che rende di piu', poi tre lavori individuali, con un caso proprio della stagione.
static func off_train(sv: StatoCarriera, ctx: ContestoCarriera, sessions: int) -> void:
	var intensity: float = AllenamentiCarriera.tr_int(sv)["g"]
	var random: Rng = Rng.new(Js.hash_str("%s|preparazione|%d" % [Js.stringa(sv.d.get("seed")), sv.season]))
	for s in sessions:
		var cats: Array = []
		for c in Allenamenti.CATS:
			var somma: float = 0.0
			for p in sv.squad:
				somma += Allenamenti.train_expect(p, c, Staff.train_mul(sv, ctx, p) * intensity)
			cats.append([c, somma])
		var team_option: Dictionary = Js.ordina_stabile(cats, func(a: Array, b: Array) -> float: return b[1] - a[1])[0][0]
		for p in sv.squad:
			Allenamenti.train_category(random, p, team_option, Staff.train_mul(sv, ctx, p) * intensity)
		if team_option["id"] == "tat":
			sv.chem = clampf(sv.chem + 3.0, 0.0, 100.0)
		var individual: Array = []
		for p in sv.squad:
			var mul: float = Staff.train_mul(sv, ctx, p, true) * 1.5 * intensity
			var opts: Array = []
			for c in Allenamenti.CATS:
				opts.append([c, Allenamenti.train_expect(p, c, mul)])
			var best: Array = Js.ordina_stabile(opts, func(a: Array, b: Array) -> float: return b[1] - a[1])[0]
			individual.append({"p": p, "opt": best[0], "gain": best[1], "mul": mul})
		individual = Js.ordina_stabile(individual, func(a: Dictionary, b: Dictionary) -> float: return b["gain"] - a["gain"]).slice(0, 3)
		for x in individual:
			Allenamenti.train_category(random, x["p"], x["opt"], x["mul"])


## PWA: offTrainMail(before,sessions). `before`: {nome completo: Overall decimale di prima dell'estate}. Scrive l'avviso con i maggiori progressi.
static func off_train_mail(sv: StatoCarriera, before: Dictionary, sessions: int) -> void:
	var cand: Array = []
	for p in sv.squad:
		if before.has(p["full"]):
			var prev: float = before[p["full"]]
			cand.append({"p": p, "value": Overall.ovr(p), "gain": Overall.ovr(p) - int(Js.arrotonda(prev)), "raw": Overall.ovr_x(p) - prev})
	cand = cand.filter(func(x: Dictionary) -> bool: return x["gain"] > 0)
	cand = Js.ordina_stabile(cand, func(a: Dictionary, b: Dictionary) -> float:
		var d: float = float(b["gain"] - a["gain"])
		if d != 0.0:
			return d
		d = b["raw"] - a["raw"]
		if d != 0.0:
			return d
		return float(b["value"] - a["value"])).slice(0, 3)
	var intro: String = ("Preparazione estiva: %d %s nelle giornate senza partita." % [sessions, "seduta" if sessions == 1 else "sedute"]) if sessions != 0 else "Preparazione estiva."
	var gains: String
	if cand.is_empty():
		gains = " Nessun Overall è salito di un punto intero."
	else:
		gains = " I maggiori progressi: " + ", ".join(cand.map(func(x: Dictionary) -> String: return "%s (Overall %d, +%d)" % [Notizie.pname(x["p"]), x["value"], x["gain"]])) + "."
	Notizie.alert_add(sv, "up", intro + gains)
