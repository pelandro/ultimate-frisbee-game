class_name Presentazioni
extends RefCounted
## Le partite che contano. PWA: gaTxt, matchStakes (30-carriera/19-presentazioni.js). Solo campionato italiano e playoff: l'EUCF (euStakes) e gli altri campionati arrivano con la tappa M9;
## fino ad allora una partita di coppa europea e' trattata come «normale» (nella PWA l'interesse della partita riceve comunque il bonus quando c'e' una presentazione).


## PWA: gaTxt(g,a).
static func ga_txt(g: int, a: int) -> String:
	return "%d %s, %d assist" % [g, "meta" if g == 1 else "mete", a]


## PWA: matchStakes(m). Ritorna null (partita normale) oppure {tag, title, lines}. m: {name, roster}.
static func match_stakes(sv: StatoCarriera, m: Dictionary) -> Variant:
	var lines: Array = []
	var tag: String = ""
	var title: String = ""
	var po: Variant = sv.d.get("po")
	if po is Dictionary and po.get("on") and sv.event == "camp":
		tag = Playoff.PO_NAME[po["kind"]]
		title = Playoff.PO_RD[po["round"]]
		if po["round"] == 2:
			lines.append("Chi vince è terza e va all’EUCF.")
		elif po["kind"] == "tit":
			lines.append("Chi vince è campione d’Italia: trofeo e reputazione." if po["round"] != 0 else "Chi vince va in finale per lo scudetto: partita secca.")
		else:
			lines.append("Chi vince sale di categoria insieme alla prima della classe." if po["round"] != 0 else "Chi vince va alla finale per la seconda promozione: partita secca.")
	elif sv.event == "eu":
		pass   # euStakes: tappa M9
	else:
		var names: Array = sv.d["mem"][sv.sr]
		var n: int = names.size()
		var sched: Array = sv.d["sched"]
		var last: bool = sv.round == sched.size() - 1 and not (po is Dictionary and po.get("on"))
		var ord: Array = Calendario.ranking(sv.d["tab"], names)
		var rk: int = ord.find(sv.team) + 1
		var pts: Callable = func(x: String) -> int: return sv.d["tab"][x]["pts"]
		var me: int = pts.call(sv.team)
		if m["name"] == sv.d.get("riv"):
			tag = "Rivalità"
			title = "Derby"
			var rr: Dictionary = sv.d.get("rivRec") if sv.d.get("rivRec") is Dictionary else {"w": 0, "l": 0}
			var tot: String = ""
			if rr["w"] + rr["l"] != 0:
				tot = " Finora %d %s e %d %s." % [rr["w"], "vinto" if rr["w"] == 1 else "vinti", rr["l"], "perso" if rr["l"] == 1 else "persi"]
			lines.append("Contro %s vale di più: incasso, morale e reputazione.%s" % [m["name"], tot])
		if last:
			var near: Callable = func(i: int) -> bool: return i >= 0 and i < ord.size() and absi(me - int(pts.call(ord[i]))) <= 3
			if sv.sr == "A" and rk <= 3 and (near.call(1) if rk == 1 else near.call(0)):
				tag = tag if tag != "" else "Ultima giornata"
				title = title if title != "" else "Scudetto in palio"
				lines.append("Siete primi: una vittoria vale il titolo." if rk == 1 else "Il primo posto è a un passo: bisogna vincere e sperare.")
			elif sv.sr != "A" and ((rk <= Campionato.PROMO and near.call(Campionato.PROMO)) or (rk > Campionato.PROMO and near.call(Campionato.PROMO - 1))):
				tag = tag if tag != "" else "Ultima giornata"
				title = title if title != "" else "Promozione in palio"
				lines.append("Siete in zona promozione: non si può sbagliare." if rk <= Campionato.PROMO else "La promozione è a un passo: serve una vittoria.")
			elif sv.sr != "C" and ((rk > n - Campionato.PROMO and near.call(n - Campionato.PROMO - 1)) or (rk <= n - Campionato.PROMO and near.call(n - Campionato.PROMO))):
				tag = tag if tag != "" else "Ultima giornata"
				title = title if title != "" else "Salvezza in palio"
				lines.append("Siete in zona retrocessione: serve una vittoria per salvarsi." if rk > n - Campionato.PROMO else "La zona retrocessione è vicina: serve un risultato.")
			var lo: Array = sv.d.get("lineO", [])
			var ld: Array = sv.d.get("lineD", [])
			var vets: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("ret", 0)) == 1 and (lo.has(p["full"]) or ld.has(p["full"])))
			for p in vets.slice(0, 2):
				tag = tag if tag != "" else "Ultima giornata"
				title = title if title != "" else "L’ultima partita"
				var c: Variant = p.get("car")
				var det: String = ""
				if c is Dictionary and c.get("mp"):
					det = ": %d partite, %s" % [c["mp"], ga_txt(c["g"], c["a"])]
				lines.append("Ultima partita di %s (%d anni%s)." % [Notizie.pname(p), p["age"], det])
	if title == "":
		return null
	if sv.event == "camp" and Statistiche.ls_live(sv):
		var sc: Callable = func(x: Dictionary) -> int: return int(x["g"]) * 2 + int(x["a"]) * 2 + int(x["b"]) * 3
		var tuoi: Array = []
		for o in m.get("roster", []):
			if o.get("ss") is Dictionary and o["ss"].get("mp"):
				tuoi.append(o)
		var their: Array = Js.ordina_stabile(tuoi, func(a: Dictionary, b: Dictionary) -> float: return sc.call(b["ss"]) - sc.call(a["ss"]))
		var mie: Array = []
		for p in sv.squad:
			if p.get("car") is Dictionary and p["car"]["ss"]["mp"]:
				mie.append(p)
		var mine: Array = Js.ordina_stabile(mie, func(a: Dictionary, b: Dictionary) -> float: return Statistiche.season_score(b["car"]) - Statistiche.season_score(a["car"]))
		if not their.is_empty():
			lines.append("Da tenere d’occhio: %s (%s)." % [their[0].get("label") if their[0].get("label") else their[0].get("n"), ga_txt(their[0]["ss"]["g"], their[0]["ss"]["a"])])
		if not mine.is_empty():
			lines.append("Il vostro uomo in più: %s (%s)." % [Notizie.pname(mine[0]), ga_txt(mine[0]["car"]["ss"]["g"], mine[0]["car"]["ss"]["a"])])
	return {"tag": tag, "title": title, "lines": lines}
