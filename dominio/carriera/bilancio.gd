class_name Bilancio
extends RefCounted
## Il bilancio previsionale e l'avviso d'inizio stagione. PWA: budgetForecast, wageWarn (30-carriera/16-bilancio.js). Solo il campionato italiano (USA e leghe europee arrivano con M9);
## il riquadro HTML (budgetHTML) e' interfaccia.


## PWA: budgetForecast(). Che cosa succede ai conti da qui alla fine del campionato (una stima, non una promessa).
static func budget_forecast(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	var out: Dictionary = {"left": 0, "inc": 0, "gate": 0.0, "rent": 0.0, "spon": 0.0, "wb": 0.0, "trv": 0.0, "wage": 0, "up": 0, "stf": 0, "prize": 0, "obj": 0, "now": sv.cash, "winP": 0.0}
	if sv.event == "eu" or not (sv.d.get("sched") is Array) or sv.d.get("done", false):
		return out
	var names: Array = sv.d["mem"][sv.sr]
	var ui: int = names.find(sv.team)
	var me: float = Forza.match_pow(sv, sv.team) + Forza.team_form_b(sv) * 0.8
	var pr: float = EconomiaPartita.tix_price(sv, ctx)
	var cap: int = EconomiaPartita.stad_cap(sv, ctx)
	var pw: float = 0.0
	var rest: Array = []
	var sched: Array = sv.d["sched"]
	for r in range(sv.round, sched.size()):
		var pa: Variant = null
		for m in sched[r]:
			if m[0] == ui or m[1] == ui:
				pa = m
				break
		if pa == null:
			continue
		rest.append([names[pa[1] if pa[0] == ui else pa[0]], EconomiaPartita.venue_alt(sv, r)])
	var n_reg: int = Stagione.regular_games(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	var diff_c: Dictionary = Forza.car_diff(sv)
	for x in rest:
		var on: String = x[0]
		var v: String = x[1]
		var edge: float = Tattica.tactic_plan(sv, {"name": on, "roster": rost.get(on)})["edge"]
		var diff: float = me + edge - Forza.match_pow(sv, on) - float(diff_c["plus"]) + (PartiteSimulate.SIM_DIFF[int(diff_c["ai"])] if int(diff_c["ai"]) < PartiteSimulate.SIM_DIFF.size() else 0.0)
		var p: float = PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(diff), Forza.car_len(sv))
		out["rent"] += EconomiaPartita.stadium_rent(sv, sv.int0("sgp") + out["left"], n_reg)
		out["left"] += 1
		pw += p
		if v == "H":
			var d: int = EconomiaPartita.demand_exp(sv, ctx, on)
			out["gate"] += minf(float(cap), float(d)) * pr
		else:
			out["trv"] += EconomiaPartita.travel_cost(sv, ctx)
		var sp: Variant = sv.d.get("sp")
		out["spon"] += float(sp["fix"]) if sp is Dictionary else 0.0
		out["wb"] += p * float(EconomiaPartita.win_bonus(sv, ctx, {"name": on}, v)["v"])
	out["winP"] = pw / out["left"] if out["left"] != 0 else 0.0
	out["inc"] = int(Js.arrotonda(out["gate"] + out["rent"] + out["spon"] + out["wb"]))
	out["gate"] = int(Js.arrotonda(out["gate"]))
	out["wb"] = int(Js.arrotonda(out["wb"]))
	out["wage"] = Economia.wage_bill(sv) * out["left"]
	out["up"] = Economia.fac_upkeep(sv) * out["left"]
	var stf: int = 0
	for k in Staff.STAFF_ORDINE:
		stf += Staff.remaining(sv, k, out["left"])
	out["stf"] = stf
	var n: int = names.size()
	var rank: int = Campionato.my_rank(sv)
	out["prize"] = int(Js.arrotonda(float(n - rank + 1) * 3.0 * float(Economia.SR_K[sv.sr])))
	out["rank"] = rank
	out["obj"] = int(sv.d["obj"]["reward"]) if Obiettivi.obj_met(sv, rank) else 0
	out["end"] = int(Js.arrotonda(float(sv.cash + out["inc"] - out["trv"] - out["wage"] - out["up"] - out["stf"])))
	out["after"] = out["end"] + out["prize"] + out["obj"]
	return out


## PWA: wageWarn(). A inizio stagione: se con questa rosa i conti vanno sotto zero prima dei premi, la dirigenza lo scrive subito nella Posta (una volta per stagione).
static func wage_warn(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if sv.d.get("cash") == null or sv.d.get("wWarn") == sv.season or sv.squad.is_empty() or sv.round > 0 or sv.event == "eu":
		return
	var f: Dictionary = budget_forecast(sv, ctx)
	if f["left"] == 0 or f["end"] >= 0:
		return
	sv.d["wWarn"] = sv.season
	var lots: bool = sv.squad.size() > Economia.WAGE_FULL + 2
	var costo: String
	if f["wage"] > f["inc"]:
		costo = "Con %sgli stipendi (circa %d a partita) costano più di quanto entra dalle partite." % [("una rosa di %d giocatori " % sv.squad.size()) if lots else "questa rosa ", Economia.wage_bill(sv)]
	else:
		costo = "Le spese previste superano ciò che resta in cassa e che entrerà."
	Notizie.alert_add(sv, "dir", "Previsioni dei conti: a questo ritmo la stagione chiude in rosso, con la cassa intorno a %d crediti all’ultima giornata (prima dei premi). %s Con i conti sotto zero il mercato si ferma e il morale cala: %s" % [f["end"], costo, "valuta di cedere qualche riserva (le prime cessioni rendono di più)." if lots else "valuta una cessione o rimanda le spese."])
