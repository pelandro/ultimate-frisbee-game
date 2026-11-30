extends Collaudo
## Parita' P0 dell'inizio di una carriera con la PWA (startCareer, careerInit): lo stato intero dopo la scelta della squadra, con una squadra di Serie A, B e C. Si confrontano tutti i campi dello stato
## (rose delle avversarie, calendario, tabelle, altre serie, obiettivo e sponsor, staff, allenatore, avvisi) e la tua rosa giocatore per giocatore.
## Riferimento: tests/riferimenti/carriera_avvio.json (tools/parita/genera-carriera.js).

# campi che Godot tiene in piu' o in modo diverso
const IGNORA: Array[String] = ["blasone", "squad", "rost", "lineup", "v"]   # v: la versione del formato di salvataggio (quella della PWA e la nostra sono indipendenti)


func area() -> String:
	return "carriera"


func _scheda(o: Dictionary) -> Dictionary:
	var p: Dictionary = o.duplicate(true)
	p["name"] = o.get("n")
	p["role"] = o.get("r")
	p["nick"] = o.get("nk", "")
	p["ext"] = o.get("ex", 0)
	p["hist"] = o.get("hi", [])
	return p


func test_avvio_carriera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_avvio")
	var male: Array[String] = []
	for c in r["casi"]:
		var q: String = "%s " % c["nome"]
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ctx, {"coach": null})
		var rif: Dictionary = c["dump"]
		var d: String = Riferimenti.prima_differenza(sv.d, rif, IGNORA)
		if d != "":
			male.append(q + d)
			continue
		var rost_mia: Dictionary = sv.d["rost"]
		var rost_rif: Dictionary = rif["rost"]
		if rost_mia.keys() != rost_rif.keys():
			male.append(q + "club con la rosa")
			continue
		for n in rost_rif:
			if rost_mia[n].size() != rost_rif[n].size():
				male.append(q + "rosa di " + n)
				break
			var diff_r: String = ""
			for j in rost_rif[n].size():
				for k in rost_rif[n][j]:
					var rv: Variant = rost_rif[n][j][k]
					var mv: Variant = rost_mia[n][j].get(k)
					if k == "trait":
						rv = "" if rv == null else rv
						mv = "" if mv == null else mv
					if not Riferimenti.uguali(mv, rv):
						diff_r = "giocatore %d, %s: %s invece di %s" % [j, k, str(mv).left(40), str(rv).left(40)]
						break
				if diff_r != "":
					break
			if diff_r != "":
				male.append("%srosa di %s %s" % [q, n, diff_r])
				break
		if sv.squad.size() != rif["squad"].size():
			male.append(q + "rosa: %d giocatori invece di %d" % [sv.squad.size(), rif["squad"].size()])
			continue
		for j in rif["squad"].size():
			var x: Dictionary = _scheda(rif["squad"][j])
			var p: Dictionary = sv.squad[j]
			var dd: String = ""
			for k in ["full", "age", "tl", "tf", "tv", "s", "dev", "sk", "ra", "ret", "retHold", "inj", "cond", "name", "label", "sur", "gen", "f", "pri", "tk"]:
				var rv2: Variant = x.get(k)
				var mv2: Variant = p.get(k)
				if rv2 == null and mv2 == null:
					continue
				if rv2 == null and (mv2 == 0 or mv2 == false or mv2 == 0.0 or mv2 == ""):
					continue
				if not Riferimenti.uguali(mv2, rv2):
					dd = "%s: %s invece di %s" % [k, str(mv2).left(40), str(rv2).left(40)]
					break
			if dd != "":
				male.append("%sgiocatore %d (%s) %s" % [q, j, x["full"], dd])
				break
		if sv.d["lineO"] != rif["lineO"] or sv.d["lineD"] != rif["lineD"]:
			male.append(q + "linee")
	ok("inizio carriera identico alla PWA (%d squadre di Serie A, B e C)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
