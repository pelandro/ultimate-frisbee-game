class_name RevisioneOvr
extends RefCounted
## La revisione Overall 2026 delle rose di fuori Italia: le righe del foglio di un club dopo le modifiche volute, le correzioni singole dei club fuori dal foglio e la correzione finale di una rosa.
## PWA: ovrKey, ovrOutSet, ovrAgeData, ovrPart, ovrEntries (30-carriera/00-ovr-2026.js); ovrSet, ovrFix (38-ovr/01-applica.js). Le rose italiane si compongono a parte (ovrMergeIT, gia' nei dati).
## `stagione` e' SV.season: le stelle invecchiano di una stagione per ogni stagione di carriera passata.

## Premi e statistiche Open, Women e Mixed. Riscontri in docs/OVERALL-PREMI-TORNEI-2026.md.
const TARGET_TORNEI: Dictionary = {
	"Clapham Ultimate": {"foord justin": 93},
	"Mooncatchers": {"daan de marree": 98},
	"Wall City": {"greenwald hartley": 92},
	"Boston Brute Squad": {"levke walczak": 96},
	"Monkey Women": {"agathe crouzat": 86},
}
const TARGET_MERCATO: Dictionary = {"foord justin": 93, "go johnson tannor": 92, "daan de marree": 98}


static func target_torneo(club: String, nome: String, base: int) -> int:
	if RegolePwa.solo_pwa or not TARGET_TORNEI.has(club):
		return base
	return int(TARGET_TORNEI[club].get(chiave(nome), base))


## Dopo la selezione della rosa, così il nuovo valore non cambia il taglio o la stima dei compagni.
static func applica_tornei(club: String, rosa: Array) -> void:
	if RegolePwa.solo_pwa or not TARGET_TORNEI.has(club):
		return
	for p: Dictionary in rosa:
		if p.get("gen", false):
			continue
		var prima: int = Overall.ovr(p)
		var dopo: int = target_torneo(club, p["full"], prima)
		if dopo <= prima:
			continue
		var incremento: int = dopo - prima
		var stats: Dictionary = p["s"]
		while Overall.ovr(p) < dopo:
			for k in Overall.KEYS:
				stats[k] = mini(99, int(stats[k]) + 1)
		for talento: String in ["tl", "tf", "tv"]:
			p[talento] = minf(99.0, float(p[talento]) + incremento)


static func stelle_mercato() -> Array:
	if RegolePwa.solo_pwa:
		return Dati.stelle()
	var stelle: Array = []
	for r: Array in Dati.stelle():
		var target: int = int(TARGET_MERCATO.get(chiave(str(r[0]) + " " + str(r[1])), 0))
		if target > 0:
			r = r.duplicate()
			r[4] = target
		stelle.append(r)
	return stelle


static var _entries: Dictionary = {}
static var _parti: Dictionary = {}
static var _dual: Dictionary = {}


static func chiave(s: String) -> String:
	return GiocatoriVeri.name_key(s)


## PWA: ovrOutSet(club). Chi non fa piu' parte del club (chiavi dei nomi).
static func out_set(club: String) -> Dictionary:
	var d: Dictionary = {}
	for n in Dati.ovr()["out"].get(club, []):
		d[chiave(str(n))] = true
	return d


## PWA: ovrAgeData(club,k,r). Eta' (con il segno di esatta o stimata) di una riga del foglio.
static func age_data(club: String, k: String, r: Array) -> Dictionary:
	var verified: int = 0 if Dati.italia()["team"].has(club) else int(Dati.ovr()["eta_int"].get(k, 0))
	var segni: String = str(r[5])
	return {"age": verified if verified != 0 else int(r[3]), "ex": verified != 0 or segni.contains("e"), "est": verified == 0 and segni.contains("a")}


## PWA: ovrPart(club). Le correzioni singole di un club fuori dal foglio.
static func part(club: String) -> Array:
	if _parti.has(club):
		return _parti[club]
	var out: Array = []
	for r in Dati.ovr()["part"].get(club, []):
		var k: String = chiave(str(r[1]) + " " + str(r[0]))
		var e: Dictionary = {"sur": r[0], "nm": r[1], "k": k, "ov": r[2], "rl": r[4], "ld": str(r[5]).contains("d"), "conf": r[6], "part": true}
		e.merge(age_data(club, k, r))
		out.append(e)
	_parti[club] = out
	return out


## PWA: ovrEntries(club). Le righe del club dopo le modifiche volute: tolti i giocatori usciti, Overall forzati, scarto di club e ritocchi dai tornei, aggiunti i nuovi; [] se il club non e' nel foglio.
static func entries(club: String) -> Array:
	if _entries.has(club):
		return _entries[club]
	var ovr: Dictionary = Dati.ovr()
	var out: Dictionary = out_set(club)
	var fo: Dictionary = {}
	var force: Dictionary = ovr["force"].get(club, {})
	for n in force:
		fo[chiave(n)] = force[n]
	var sh: int = int(ovr["shift"].get(club, 0))
	var ad: Dictionary = ovr["adj"].get(club, {})
	var foglio: Array = ovr["dati"].get(club, [])
	var nS: int = foglio.size()
	var righe: Array = foglio + ovr["add"].get(club, [])
	var rows: Array = []
	for i in righe.size():
		var r: Array = righe[i]
		var d: int = 0
		if i < nS:
			d = 0 if r[6] == "a" else ((sh if r[6] == "b" else 0) + int(ad.get(str(r[1]) + " " + str(r[0]), 0)))
		var k: String = chiave(str(r[1]) + " " + str(r[0]))
		if out.has(k):
			continue
		var forzato: int = int(fo.get(k, 0))
		var ov: int = forzato if forzato != 0 else maxi(25, mini(maxi(int(r[2]), int(ovr["cap_est"]) if d > 0 else 0), int(r[2]) + d))
		var e: Dictionary = {"sur": r[0], "nm": r[1], "k": k, "ov": ov, "rl": r[4], "ld": str(r[5]).contains("d"), "conf": r[6]}
		e.merge(age_data(club, k, r))
		rows.append(e)
	_entries[club] = rows
	return rows


static func _top(st: Dictionary) -> float:
	var top: float = -INF
	for k in Overall.KEYS:
		top = maxf(top, st[k])
	return top


## PWA: ovrSet(o,e,rng). Il giocatore del foglio sovrascrive le statistiche di quello generato (stesso nome): Overall esatto nel ruolo del foglio, potenziale come per gli altri giocatori veri.
static func ovr_set(o: Dictionary, e: Dictionary, rng: Rng, stagione: int) -> void:
	var role: String = str(e["rl"]) if Js.vero(e.get("rl")) else ("D" if o.get("pos") == "D" else str(o["r"]))
	var L: float = float(e["ov"])
	var st: Dictionary = StatisticheDaOverall.ut_stats(role, L, rng)
	if e.get("ld") and role == "H":
		StatisticheDaOverall.stats_linea_difesa(st, L)
	var age: int = (int(e["age"]) + (maxi(0, stagione - 1) if o.get("star") else 0)) if (e.get("ex") and int(e.get("age", 0)) != 0) else int(o["age"])
	var cap: float = clampf(_top(st) + (8.0 if age <= 24 else (4.0 if age <= 29 else 2.0)) + floorf(rng.prossimo() * 4.0), 60.0, 99.0)
	o["s"] = st
	o["r"] = "H" if role == "H" else "C"
	if role == "D":
		o["pos"] = "D"
	else:
		o.erase("pos")
	o["tl"] = cap
	o["tf"] = cap
	o["tv"] = cap
	o["age"] = age
	if e.get("ex"):
		o.erase("ae")
	if not o.get("star"):
		o["trait"] = Tratti.trait_for(str(o["full"]), st, o["r"])   # le stelle tengono il loro tratto


static func _dual_us() -> Dictionary:
	if _dual.is_empty():
		for s in Dati.ovr()["dual_us"]:
			var i: int = str(s).find("|")
			_dual[str(s).substr(0, i) + "|" + chiave(str(s).substr(i + 1))] = true
	return _dual


## PWA: ovrFix(club,out,seedStr,kind). La correzione finale della rosa di un club (kind: «US» o «LN»): club e rose che non sono nel foglio restano come sono, a parte chi e' uscito.
static func fix(club: String, out: Array, seed_str: String, kind: String, stagione: int) -> Array:
	var E: Array = entries(club)
	var gone: Dictionary = out_set(club)
	var P: Array = [] if not E.is_empty() else part(club)
	if E.is_empty() and gone.is_empty() and P.is_empty():
		return out
	var res: Array = out.filter(func(o: Dictionary) -> bool: return not gone.has(chiave(str(o["full"]))))
	if not P.is_empty():   # club non nel foglio: solo le correzioni singole sui giocatori che ci sono
		var by: Dictionary = {}
		for o in res:
			by[chiave(str(o["full"]))] = o
		for e in P:
			if by.has(e["k"]):
				ovr_set(by[e["k"]], e, Rng.new(Js.hash_str(seed_str + "|ovp|" + club + "|" + e["k"])), stagione)
		return res
	if E.is_empty():
		return res
	if E.size() >= 14:
		res = res.filter(func(o: Dictionary) -> bool: return not o.get("gen"))   # la rosa del foglio e' vera: niente riempimento inventato
	var have: Dictionary = {}
	for o in res:
		have[chiave(str(o["full"]))] = o
	var us: bool = kind == "US"
	var ovr_d: Dictionary = Dati.ovr()
	for e in E:
		if us and _dual_us().has(club + "|" + e["k"]):
			continue
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|ovr|" + club + "|" + e["k"]))
		if have.has(e["k"]):
			ovr_set(have[e["k"]], e, rng, stagione)
			continue
		var role: String = str(e["rl"]) if Js.vero(e.get("rl")) else "C"
		var a0: Array = GiocatoriVeri.us_age_of(e["sur"], e["nm"], int(e["age"]) if int(e.get("age", 0)) != 0 else 22 + Js.hash_str(e["k"]) % 12) if us else GiocatoriVeri.ln_age_of(str(e["sur"]) + " " + str(e["nm"]), 0, 0)
		var ag: Array
		if e.get("ex") and int(e.get("age", 0)) != 0:
			ag = [int(e["age"]), true]
		elif a0[1] or Js.vero(ovr_d["eta_est"].get(e["k"])) or int(e.get("age", 0)) == 0 or us:
			ag = a0
		else:
			ag = [int(e["age"]), false]
		if not us:
			ag = GiocatoriVeri.ln_club_age(club, str(e["nm"]) + " " + str(e["sur"]), ag)
		var c: Dictionary = GiocatoriVeri.us_card(e["sur"], e["nm"], ag[0], role, float(e["ov"]), rng, {} if ag[1] else {"ae": 1})
		if e.get("ld") and role == "H":
			StatisticheDaOverall.stats_linea_difesa(c["s"], float(e["ov"]))
			var cap: float = clampf(_top(c["s"]) + (8.0 if ag[0] <= 24 else (4.0 if ag[0] <= 29 else 2.0)), 60.0, 99.0)
			c["tl"] = cap
			c["tf"] = cap
			c["tv"] = cap
		c["nat"] = club
		res.append(c)
		have[e["k"]] = c
	if res.size() > RosaLinee.SQ_MAX:
		res = Js.ordina_stabile(res, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, RosaLinee.SQ_MAX)   # il limite di rosa del gioco: restano i piu' forti
	return res
