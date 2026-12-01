extends Collaudo
## Parita' P0 del mercato del giocatore con la PWA: il mercato di inizio carriera (giovani, in vendita, internazionali veri, svincolati), un acquisto, e un secondo mercato in un'altra stagione con svincolati.
## Riferimento: tests/riferimenti/carriera_mercato.json (tools/parita/genera-carriera.js).

const K: Array[String] = ["n", "label", "full", "sur", "r", "age", "tl", "tf", "tv", "s", "gen", "f", "trait", "dev", "sk", "cond", "car", "pos", "ae", "star", "nat", "inj", "ret", "faS", "faC"]


func area() -> String:
	return "carriera"


func _scheda(o: Dictionary) -> Dictionary:
	var x: Dictionary = {}
	for k in K:
		if o.has(k):
			x[k] = o[k]
	return x


func _mercato(sv: StatoCarriera) -> Array:
	return (sv.d["market"] as Array).map(func(m: Dictionary) -> Dictionary: return {"kind": m["kind"], "from": m["from"], "fc": m.get("fc"), "nat": m.get("nat"), "star": m.get("star"), "fa": m.get("fa"), "price": m["price"], "base": m["base"], "mot": m["mot"], "o": _scheda(m["o"])})


## Nessun tratto, nessun campo: la PWA scrive null o non scrive; Godot testo vuoto o niente.
func _diff(a: Variant, b: Variant, percorso: String = "") -> String:
	if a is Dictionary and b is Dictionary:
		for k in b:
			var mv: Variant = a.get(k)
			var rv: Variant = b[k]
			if k == "trait":
				mv = "" if mv == null else mv
				rv = "" if rv == null else rv
			var d: String = _diff(mv, rv, percorso + "/" + str(k))
			if d != "":
				return d
		for k in a:
			if not b.has(k) and Js.vero(a[k]):
				return "%s/%s in piu'" % [percorso, str(k)]
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: %d elementi invece di %d" % [percorso, a.size(), b.size()]
		for i in a.size():
			var d2: String = _diff(a[i], b[i], percorso + "[%d]" % i)
			if d2 != "":
				return d2
		return ""
	if a == null and not Js.vero(b):
		return ""
	if b == null and not Js.vero(a):
		return ""
	return "" if Riferimenti.uguali(a, b) else "%s: %s invece di %s" % [percorso, str(a).left(60), str(b).left(60)]


func test_mercato() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_mercato")
	var male: Array[String] = []
	for c in r["casi"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		Mercato.collega(ctx)
		var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ctx, {"coach": null})
		var q: String = "%s: " % c["nome"]
		var d: String = _diff(_mercato(sv), c["m0"], "m0")
		if d == "" and sv.int0("mkN") != int(c["mkN0"]):
			d = "mkN"
		if d != "":
			male.append(q + d)
			continue
		sv.d["cash"] = 2000
		sv.d["rep"] = 80
		sv.d["chem"] = 60.0
		var i: int = -1
		for k in (sv.d["market"] as Array).size():
			if Mercato.can_sign(sv, sv.d["market"][k]) == "":
				i = k
				break
		if c["firma"] != null:
			var f: Dictionary = c["firma"]
			ctx.rng = Rng.new(int(c["seme"]) + 700)
			var da: Variant = sv.d["market"][i]["from"] if i >= 0 else null
			var ok_f: bool = Mercato.sign_player(sv, ctx, i)
			d = _diff(i, int(f["i"]), "indice")
			if d == "":
				d = _diff(ok_f, f["ok"], "esito")
			if d == "":
				d = _diff({"cash": sv.cash, "chem": sv.chem, "lineO": sv.d["lineO"], "lineD": sv.d["lineD"]}, {"cash": f["cash"], "chem": f["chem"], "lineO": f["lineO"], "lineD": f["lineD"]}, "firma")
			if d == "":
				d = _diff(_mercato(sv), f["mercato"], "mercato dopo l'acquisto")
			if d == "" and da != null and Js.vero(da):
				d = _diff(_scheda((sv.d["rost"][da] as Array).back()), f["sostituto"], "sostituto")
			if d == "":
				d = _diff(ctx.rng.prossimo(), f["next"], "caso")
			if d == "":
				for j in sv.squad.size():
					var x: Dictionary = (f["squad"][j] as Dictionary)
					var p: Dictionary = sv.squad[j]
					for k2 in ["full", "age", "tl", "tf", "tv", "s", "sk", "cond", "inj", "gen", "star", "nat"]:
						var dd: String = _diff(p.get(k2), x.get(k2), "squad[%d]/%s" % [j, k2])
						if dd != "":
							d = dd
							break
					if d != "":
						break
			if d != "":
				male.append(q + d)
				continue
		var rost: Dictionary = sv.d["rost"]
		for n in (rost.keys() as Array).slice(0, 4):
			for j in [5, 6]:
				CampionatoIA.fa_add(sv, rost[n][j], n)
		sv.d["round"] = 4
		sv.d["season"] = 2
		sv.d["rep"] = 60
		Mercato.build_market(sv, ctx)
		d = _diff((sv.d["fa"] as Array).map(func(o: Dictionary) -> Dictionary: return _scheda(o)), c["fa"], "fa")
		if d == "":
			d = _diff(_mercato(sv), c["m1"], "m1")
		if d == "":
			d = _diff(sv.d.get("abroad", []), c["abroad"], "abroad")
		if d != "":
			male.append(q + d)
	ok("mercato identico alla PWA (%d carriere: mercato iniziale, acquisto, secondo mercato con svincolati)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
