class_name AllenamentiCarriera
extends RefCounted
## Gli allenamenti della carriera: intensita', sedute di squadra e individuali, anteprima e programma automatico.
## PWA: TR_INT, trInt, trainOpen, trainWait (30-carriera/11-carriera-dinamica.js, 10-partita-avvio.js); TR_OPTS, trainApply (50-schermate/02-allenamenti.js);
## PROG_REST, PROG_LOW, progOf, trainForecast, progTeamPick, progSinglePick, autoTrain (30-carriera/15-programma-allenamenti.js).
## autoTrain: nella PWA non parte a campionato chiuso se non c'e' la coppa europea attiva (euActive): qui la coppa arriva con la tappa M9, quindi a campionato chiuso non parte mai.

const TR_INT: Array = [
	{"n": "Leggero", "g": 0.6, "c": 0.5, "r": 0.5},
	{"n": "Normale", "g": 1.0, "c": 1.0, "r": 1.0},
	{"n": "Intenso", "g": 1.45, "c": 1.7, "r": 1.8},
]
const TR_OPTS: Array = Allenamenti.CATS + [{"id": "rec", "name": "Recupero", "keys": []}]
const PROG_REST: float = 62.0   # sotto 62 di media la squadra recupera
const PROG_LOW: float = 48.0    # sotto 48 un giocatore fa Recupero invece del lavoro individuale


static func _inj(p: Dictionary) -> int:
	return int(p.get("inj", 0))


static func _cond(p: Dictionary) -> float:
	return 100.0 if p.get("cond") == null else float(p["cond"])


## PWA: trInt(). L'intensita' scelta (0 leggero, 1 normale, 2 intenso; normale se manca).
static func tr_int(sv: StatoCarriera) -> Dictionary:
	var v: Variant = sv.d.get("tInt")
	return TR_INT[clampi(1 if v == null else int(v), 0, 2)]


## PWA: trainOpen(). La sessione e' disponibile prima della 1a partita e poi ogni n partite giocate.
static func train_open(sv: StatoCarriera) -> bool:
	return sv.int0("played") % int(Forza.car_diff(sv)["n"]) == 0


## PWA: trainWait(). Partite che mancano alla prossima sessione.
static func train_wait(sv: StatoCarriera) -> int:
	var n: int = int(Forza.car_diff(sv)["n"])
	return n - (sv.int0("played") % n)


## PWA: progOf(). Il programma automatico (lo crea spento se manca).
static func prog_of(sv: StatoCarriera) -> Dictionary:
	if not (sv.d.get("prog") is Dictionary):
		sv.d["prog"] = {"on": false, "team": "auto"}
	return sv.d["prog"]


static func _opt(id: String) -> Dictionary:
	for c in TR_OPTS:
		if c["id"] == id:
			return c
	return {}


## PWA: trainApply(p,opt,single). Una seduta su un giocatore: Recupero (condizione) oppure crescita con il rischio di infortunio. Ritorna il risultato.
static func train_apply(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary, opt: Dictionary, single: bool) -> Dictionary:
	if opt["id"] == "rec":
		var before: float = _cond(p)
		p["cond"] = clampf(before + Allenamenti.REST_GAIN + (8.0 if single else 0.0) + float(Economia.fac_recovery(sv)) + float(Staff.phys_recovery(sv)), 0.0, 100.0)
		var heal: bool = false
		if single and _inj(p) > 1:
			p["inj"] = _inj(p) - 1
			heal = true
		return {"p": p, "c": opt, "changes": [], "gain": 0, "rest": int(Js.arrotonda(p["cond"] - before)), "heal": heal}
	if single and FintaAllenamento.prova(sv, ctx, p):   # morale basso: salta la seduta con una foto finta
		return {"p": p, "c": opt, "changes": [], "gain": 0, "finta": true}
	var it: Dictionary = tr_int(sv)
	var r: Dictionary = Allenamenti.train_category(ctx.rng, p, opt, Staff.train_mul(sv, ctx, p, single) * (1.5 if single else 1.0) * it["g"] * Forza.mor_allenamento(sv))
	ProvePotenziale.allenamento(p, sv.season, r["changes"])
	var costo: float = Js.arrotonda((Allenamenti.TRAIN_COST1 if single else Allenamenti.TRAIN_COST) * it["c"] * (1.15 if r["spec"] else 1.0) * Staff.tr_cost_k(sv))
	p["cond"] = clampf(_cond(p) - costo, 0.0, 100.0)
	if ctx.rng.prossimo() < (Allenamenti.train_risk(p) * it["r"] + (0.004 if it["r"] > 1.0 else 0.0)) * Staff.staff_injury_k(sv):
		p["inj"] = Staff.injury_stop(sv, 1 + int(floorf(ctx.rng.prossimo() * 2.0)))
		r["hurt"] = p["inj"]
		Notizie.alert_add(sv, "inj", "%s si è infortunat%s in allenamento: %d %s di stop." % [Notizie.pname(p), Notizie.oa(p), p["inj"], "partite" if p["inj"] > 1 else "partita"], {"full": p["full"], "seen": true})
	return r


## PWA: trainForecast(list,opt,single). L'anteprima di una seduta: punti attesi, condizione, rischio.
static func train_forecast(sv: StatoCarriera, ctx: ContestoCarriera, lista: Array, opt: Dictionary, single: bool) -> Dictionary:
	var it: Dictionary = tr_int(sv)
	var fis: float = Staff.staff_injury_k(sv)
	var pts: float = 0.0
	var cond: float = 0.0
	var risk: float = 0.0
	var n: int = 0
	var at_risk: int = 0
	for p in lista:
		if _inj(p) != 0 and opt["id"] != "rec":
			continue
		n += 1
		if opt["id"] == "rec":
			cond += minf(100.0 - _cond(p), Allenamenti.REST_GAIN + (8.0 if single else 0.0) + float(Economia.fac_recovery(sv)) + float(Staff.phys_recovery(sv)))
			continue
		pts += Allenamenti.train_expect(p, opt, Staff.train_mul(sv, ctx, p, single) * (1.5 if single else 1.0) * it["g"] * Forza.mor_allenamento(sv))
		cond -= Js.arrotonda((Allenamenti.TRAIN_COST1 if single else Allenamenti.TRAIN_COST) * it["c"] * (1.15 if Progressione.spec_bonus(p, opt["keys"]) > 0.0 else 1.0) * Staff.tr_cost_k(sv))
		var r: float = (Allenamenti.train_risk(p) * it["r"] + (0.004 if it["r"] > 1.0 else 0.0)) * fis
		risk = 1.0 - (1.0 - risk) * (1.0 - r)
		if Allenamenti.train_risk(p) > 0.0:
			at_risk += 1
	return {"pts": pts, "cond": cond / n if n != 0 else 0.0, "risk": risk, "n": n, "atRisk": at_risk}


## PWA: progTeamPick(). La seduta di squadra che il programma sceglierebbe adesso.
static func prog_team_pick(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	var ok: Array = sv.squad.filter(func(p: Dictionary) -> bool: return _inj(p) == 0)
	var somma: float = 0.0
	for p in sv.squad:
		somma += _cond(p)
	var avg: float = somma / maxf(1.0, float(sv.squad.size()))
	var pr: Dictionary = prog_of(sv)
	if avg < PROG_REST:
		return _opt("rec")
	if pr.get("team") and pr["team"] != "auto":
		var c: Dictionary = _opt(str(pr["team"]))
		if not c.is_empty():
			return c
	var best: Dictionary = Allenamenti.CATS[0]
	var bs: float = -1.0
	for c in Allenamenti.CATS:
		var v: float = train_forecast(sv, ctx, ok, c, false)["pts"]
		if v > bs:
			bs = v
			best = c
	return best


## PWA: progSinglePick(n). I lavori individuali: lista di [indice del giocatore, indirizzo].
static func prog_single_pick(sv: StatoCarriera, ctx: ContestoCarriera, n: int) -> Array:
	var out: Array = []
	var used: Array = []
	var rec: Dictionary = _opt("rec")
	var best_cat: Callable = func(i: int) -> Array:
		var b: Dictionary = Allenamenti.CATS[0]
		var bs: float = -1.0
		for c in Allenamenti.CATS:
			var v: float = Allenamenti.train_expect(sv.squad[i], c, Staff.train_mul(sv, ctx, sv.squad[i], true) * 1.5)
			if v > bs:
				bs = v
				b = c
		return [b, bs]
	var add: Callable = func(i: int, c: Dictionary) -> void:
		if out.size() < n and not used.has(i) and not sv.squad[i].get("tr"):
			used.append(i)
			out.append([i, c])
	var lo: Array = sv.d.get("lineO", [])
	var ld: Array = sv.d.get("lineD", [])
	for i in sv.squad.size():
		var p: Dictionary = sv.squad[i]
		if p.get("pri"):
			add.call(i, rec if (_inj(p) != 0 or _cond(p) < PROG_LOW) else best_cat.call(i)[0])
	var lunghi: Array = []
	for i in sv.squad.size():
		if _inj(sv.squad[i]) > 1:
			lunghi.append(i)
	for i in Js.ordina_stabile(lunghi, func(a: int, b: int) -> float: return float(_inj(sv.squad[b]) - _inj(sv.squad[a]))):
		add.call(i, rec)
	var scarichi: Array = []
	for i in sv.squad.size():
		var q: Dictionary = sv.squad[i]
		if _inj(q) == 0 and _cond(q) < PROG_LOW and (lo.has(q["full"]) or ld.has(q["full"])):
			scarichi.append(i)
	for i in Js.ordina_stabile(scarichi, func(a: int, b: int) -> float: return _cond(sv.squad[a]) - _cond(sv.squad[b])):
		add.call(i, rec)
	var sani: Array = []
	for i in sv.squad.size():
		if _inj(sv.squad[i]) == 0:
			sani.append([i, best_cat.call(i)])
	for x in Js.ordina_stabile(sani, func(a: Array, b: Array) -> float: return b[1][1] - a[1][1]):
		add.call(x[0], x[1][0])
	return out


## Solo app: perche' il programma ha scelto questa seduta di squadra (una frase breve, tra parentesi nel riepilogo).
static func motivo_squadra(sv: StatoCarriera, ctx: ContestoCarriera, opt: Dictionary) -> String:
	var somma: float = 0.0
	for p in sv.squad:
		somma += _cond(p)
	var media: float = somma / maxf(1.0, float(sv.squad.size()))
	if opt["id"] == "rec":
		return "condizione media %d, sotto %d: prima si recupera" % [int(Js.arrotonda(media)), int(PROG_REST)]
	var pr: Dictionary = prog_of(sv)
	if pr.get("team") and pr["team"] != "auto":
		return "l'indirizzo che hai fissato"
	var ok: Array = sv.squad.filter(func(p: Dictionary) -> bool: return _inj(p) == 0)
	var punti: float = train_forecast(sv, ctx, ok, opt, false)["pts"]
	return "rende di più alla rosa: circa %s punti%s" % [str(snappedf(punti, 0.1)).replace(".", ","), " e affiatamento" if opt["id"] == "tat" else ""]


## Solo app: perche' il programma ha scelto il lavoro individuale di un giocatore.
static func motivo_singolo(sv: StatoCarriera, p: Dictionary, opt: Dictionary) -> String:
	if opt["id"] == "rec":
		return "infortunato" if _inj(p) != 0 else "stanco"
	if p.get("pri"):
		return "priorità"
	return "margine più alto"


## PWA: autoTrain(). Esegue il programma se acceso e se c'e' una sessione disponibile. Ritorna il riepilogo, oppure "" se non ha fatto nulla.
static func auto_train(sv: StatoCarriera, ctx: ContestoCarriera) -> String:
	var pr: Dictionary = prog_of(sv)
	if not pr.get("on") or not train_open(sv):
		return ""
	if sv.d.get("done", false) and GiroStagione.next_match(sv) == null:
		return ""
	var left: int = 3
	for p in sv.squad:
		if p.get("tr"):
			left -= 1
	if sv.d.get("tTeam") and left <= 0:
		return ""
	var parts: Array = []
	var gain: int = 0
	var hurt: int = 0
	if not sv.d.get("tTeam"):
		var opt: Dictionary = prog_team_pick(sv, ctx)
		var perche: String = "" if RegolePwa.solo_pwa else " (%s)" % motivo_squadra(sv, ctx, opt)   # prima della seduta, che cambia condizione e punti attesi
		for p in sv.squad:
			if _inj(p) == 0 or opt["id"] == "rec":
				var r: Dictionary = train_apply(sv, ctx, p, opt, false)
				gain += int(r.get("gain", 0))
				if r.get("hurt"):
					hurt += 1
		sv.d["tTeam"] = true
		if opt["id"] == "tat":
			Forza.cambia_chem(sv, 3.0)
		if opt["id"] == "rec":
			sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
		parts.append("squadra: " + opt["name"] + perche)
	var sg: Array = prog_single_pick(sv, ctx, left)
	var motivi: Array = sg.map(func(x: Array) -> String: return motivo_singolo(sv, sv.squad[x[0]], x[1]))   # prima delle sedute, che cambiano condizione e infortuni
	for x in sg:
		var p2: Dictionary = sv.squad[x[0]]
		var r2: Dictionary = train_apply(sv, ctx, p2, x[1], true)
		p2["tr"] = true
		gain += int(r2.get("gain", 0))
		if r2.get("hurt"):
			hurt += 1
	if not sg.is_empty():
		var righe: Array = []
		for k in sg.size():
			var x: Array = sg[k]
			righe.append("%s (%s%s)" % [sv.squad[x[0]].get("name"), x[1]["name"], "" if RegolePwa.solo_pwa else ": " + str(motivi[k])])
		parts.append("individuale: " + ", ".join(righe))
	if parts.is_empty():
		return ""
	RosaLinee.fix_lines(sv)
	var txt: String = "Programma di allenamento · " + " · ".join(parts) + ((" · +%d %s" % [gain, "punti" if gain > 1 else "punto"]) if gain != 0 else "") + ((" · %d %s" % [hurt, "infortunati" if hurt > 1 else "infortunato"]) if hurt != 0 else "") + "."
	Notizie.alert_add(sv, "club", txt)
	return txt
