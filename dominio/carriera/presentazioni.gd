class_name Presentazioni
extends RefCounted
## Le partite che contano. PWA: gaTxt, matchStakes (30-carriera/19-presentazioni.js). Campionato italiano, playoff, campionato USA (usStakes), leghe europee (lnStakes) ed EUCF (euStakes).


## PWA: gaTxt(g,a).
static func ga_txt(g: int, a: int) -> String:
	return "%d %s, %d assist" % [g, "meta" if g == 1 else "mete", a]


## PWA: euStakes() (50-schermate/18-eucf-schermate.js). La posta in gioco di una partita dell'EUCF: gironi, prequarti, quarti, semifinale, finale e finale per il 3° posto.
## Ritorna null dove la PWA darebbe errore (edizione non ancora sorteggiata, o partita dei gironi senza turno in corso): chi la chiama lo tratta come «nessuna posta in gioco».
static func _eu_stakes(sv: StatoCarriera) -> Variant:
	var E: Dictionary = sv.d["eu"]
	if not (E.get("nat") is Dictionary):
		return null
	var N: Dictionary = E["nat"]
	var rd: int = int(N["rd"])
	if rd < 3 and not (E.get("cur") is Dictionary):
		return null
	var lines: Array = []
	var title: String
	var ka: float = float(Economia.SR_K["A"])
	if rd < 3:
		title = str(E["cur"]["label"])
		lines.append("Ultima partita del girone: le prime vanno ai quarti, le seconde e le terze ai prequarti, le quarte sono fuori." if rd == 2 else "Tre partite a girone: a parità decidono gli scontri diretti e la differenza mete.")
	elif Eucf.eu_bronze_me(sv, N):
		title = "Finale per il 3° posto"
		lines.append("Chi vince sale sul podio d’Europa: terzo posto e %d crediti." % int(Js.arrotonda(float(Eucf.EU_BRONZE) * ka)))
	else:
		title = ["Prequarti", "Quarti di finale", "Semifinale", "Finale"][rd - 3]
		var premio: int = int(Js.arrotonda(float(Eucf.EU_PRIZE[rd - 2]) * ka))
		if rd == 6:
			lines.append("Chi vince conquista il titolo europeo, con trofeo, reputazione e %d crediti." % int(Js.arrotonda(float(Eucf.EU_PRIZE[4]) * ka)))
		else:
			lines.append(("Chi vince va in finale, chi perde gioca la finale per il 3° posto. In palio " if (rd == 5 and Js.vero(N.get("br"))) else "Eliminazione diretta: chi perde è fuori. In palio ") + "%d crediti." % premio)
	return {"tag": "EUCF", "title": title, "lines": lines}


## PWA: lnStakes(m) (50-schermate/19-leghe-schermate.js). La posta in gioco di una partita delle leghe europee: fasi finali, derby, ultima giornata del girone.
static func _ln_stakes(sv: StatoCarriera, m: Dictionary) -> Dictionary:
	var L: Dictionary = sv.d["ln"]
	var po: Variant = sv.d.get("po")
	var lines: Array = []
	var tag: String = ""
	var title: String = ""
	if po is Dictionary and po.get("on"):
		tag = "Fase finale"
		title = StagioneLega.label(sv)
		var lv: Dictionary = L["F"]["lv"][po["li"]]
		var b: int = int(lv["base"])
		if lv.get("tab") != null:
			lines.append("Il risultato contro la squadra del tuo girone è già in classifica." if Js.vero(lv.get("carried")) else "Ogni partita conta per la classifica del pool.")
		elif lv["m"] == "k4":
			lines.append("Chi perde è eliminato.")
			if L["F"]["rd"] == L["F"]["rounds"] - 1:
				lines.append("Chi vince sale in Serie A insieme alla prima del girone." if b > 1 else "Chi vince è campione.")
		else:
			lines.append(("Minigirone per le posizioni %d°-%d°: ogni partita conta per il piazzamento." % [b, b + lv["T"].size() - 1]) if lv["m"] == "rr" else "Si gioca per il piazzamento: nessuno è eliminato, ma ogni posizione vale premio e punti di reputazione.")
			if L["F"]["rd"] == L["F"]["rounds"] - 1 and lv["base"] == 1 and lv["m"] != "rr":
				lines.append("Chi vince è campione." if po["k"] == 0 else "Posizione finale in palio.")
	else:
		var names: Array = sv.d["mem"][sv.sr]
		var rk: int = Calendario.ranking(sv.d["tab"], names).find(sv.team) + 1
		var last: bool = sv.round == (sv.d["sched"] as Array).size() - 1
		if m["name"] == sv.d.get("riv"):
			tag = "Rivalità"
			title = "Derby"
			var rr: Dictionary = sv.d.get("rivRec") if sv.d.get("rivRec") is Dictionary else {"w": 0, "l": 0}
			var tot: String = ""
			if rr["w"] + rr["l"] != 0:
				tot = " Finora %d %s e %d %s." % [rr["w"], "vinto" if rr["w"] == 1 else "vinti", rr["l"], "perso" if rr["l"] == 1 else "persi"]
			lines.append("Contro %s vale di più: incasso, morale e reputazione.%s" % [m["name"], tot])
		if last:
			var con_fasi: bool = not (StagioneLega.tier_def(sv)["fin"] as Array).is_empty()
			tag = tag if tag != "" else "Ultima giornata"
			title = title if title != "" else ("Il girone decide il tabellone" if con_fasi else "Ultima giornata")
			lines.append("Siete %d° nel girone: %s" % [rk, "la posizione decide il tabellone e gli avversari delle fasi finali." if con_fasi else "è l’ultima partita della stagione."])
	return {"tag": tag, "title": title, "lines": lines}


## PWA: usStakes(m) (15-usa-schermate.js). La posta in gioco di una partita del campionato USA: Play-in, Nationals, interregionali, derby e ultima giornata.
static func _us_stakes(sv: StatoCarriera, m: Dictionary) -> Dictionary:
	var U: Dictionary = sv.d["us"]
	var po: Variant = sv.d.get("po")
	var lines: Array = []
	var tag: String = ""
	var title: String = ""
	if po is Dictionary and po.get("on") and po.get("kind") == "pin":
		tag = "Play-in"
		title = "Gara secca"
		lines.append("Chi vince va ai Nationals, chi perde chiude la stagione.")
	elif po is Dictionary and po.get("on"):
		var rd: int = int(U["nat"]["rd"])
		tag = "Nationals"
		if rd < 3:
			title = "Girone %s · partita %d di 3" % [StagioneUsa.US_POOL[Torneo16.pool_of(U["nat"], sv.team)], rd + 1]
			lines.append("Ultima partita del girone: le prime vanno ai quarti, le seconde e le terze ai prequarti, le quarte sono fuori." if rd == 2 else "Ogni vittoria conta per la classifica del girone: a parità decidono gli scontri diretti e la differenza mete.")
		else:
			title = ["Prequarti", "Quarti di finale", "Semifinale", "Finale"][rd - 3]
			lines.append("Chi vince è campione degli Stati Uniti: trofeo e reputazione." if rd == 6 else "Eliminazione diretta: chi perde è fuori.")
	elif StagioneUsa.cross_pending(sv):
		tag = "Interregionale"
		title = "Contro %s (%s)" % [m["name"], StagioneUsa.conf_name(str(StagioneUsa.conf_of(m["name"])))]
		lines.append("Conta solo per il ranking nazionale: i risultati contro club di altre Conference decidono quanti posti ai Nationals ha ogni regione.")
	else:
		var names: Array = sv.d["mem"][sv.sr]
		var ord: Array = Calendario.ranking(sv.d["tab"], names)
		var rk: int = ord.find(sv.team) + 1
		var last: bool = sv.round == (sv.d["sched"] as Array).size() - 1
		if m["name"] == sv.d.get("riv"):
			tag = "Rivalità"
			title = "Derby"
			var rr: Dictionary = sv.d.get("rivRec") if sv.d.get("rivRec") is Dictionary else {"w": 0, "l": 0}
			var tot: String = ""
			if rr["w"] + rr["l"] != 0:
				tot = " Finora %d %s e %d %s." % [rr["w"], "vinto" if rr["w"] == 1 else "vinti", rr["l"], "perso" if rr["l"] == 1 else "persi"]
			lines.append("Contro %s vale di più: incasso, morale e reputazione.%s" % [m["name"], tot])
		if last:
			tag = tag if tag != "" else "Ultima giornata"
			title = title if title != "" else ("Ai Nationals senza Play-in" if rk == 1 else ("Play-in in palio" if rk <= 3 else "Ultima chiamata"))
			lines.append("Siete primi: una vittoria blinda la qualificazione diretta ai Nationals." if rk == 1 else ("Siete in zona Play-in: una vittoria può valere il 1º posto, la sconfitta il 3º." if rk <= 3 else "Siete fuori dai Play-in: serve vincere e sperare."))
	return {"tag": tag, "title": title, "lines": lines}


## PWA: matchStakes(m). Ritorna null (partita normale) oppure {tag, title, lines}. m: {name, roster}.
static func match_stakes(sv: StatoCarriera, m: Dictionary) -> Variant:
	var lines: Array = []
	var tag: String = ""
	var title: String = ""
	var po: Variant = sv.d.get("po")
	if Mondo.is_us(sv) and sv.event == "camp":
		var u: Dictionary = _us_stakes(sv, m)   # campionato USA
		tag = u["tag"]
		title = u["title"]
		lines.append_array(u["lines"])
	elif Mondo.is_ln(sv) and sv.event == "camp":
		var u2: Dictionary = _ln_stakes(sv, m)   # leghe europee
		tag = u2["tag"]
		title = u2["title"]
		lines.append_array(u2["lines"])
	elif po is Dictionary and po.get("on") and sv.event == "camp":
		tag = Playoff.PO_NAME[po["kind"]]
		title = Playoff.PO_RD[po["round"]]
		if po["round"] == 2:
			lines.append("Chi vince è terza e va all’EUCF.")
		elif po["kind"] == "tit":
			lines.append("Chi vince è campione d’Italia: trofeo e reputazione." if po["round"] != 0 else "Chi vince va in finale per lo scudetto: partita secca.")
		else:
			lines.append("Chi vince sale di categoria insieme alla prima della classe." if po["round"] != 0 else "Chi vince va alla finale per la seconda promozione: partita secca.")
	elif sv.event == "eu":
		var u3: Variant = _eu_stakes(sv)   # EUCF
		if u3 != null:
			tag = u3["tag"]
			title = u3["title"]
			lines.append_array(u3["lines"])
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
