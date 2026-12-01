class_name ConfrontoCarriera
extends RefCounted
## Il confronto dello stato di una carriera appena iniziata con quello della PWA (usato dai test di avvio di ogni campionato): lo stato intero tranne i campi che Godot tiene in modo diverso, le rose di tutte
## le avversarie e la tua rosa giocatore per giocatore. Ritorna la descrizione della prima differenza ("" se identici).

# campi che Godot tiene in piu' o in modo diverso
const IGNORA: Array[String] = ["blasone", "squad", "rost", "lineup", "v"]   # v: la versione del formato di salvataggio (quella della PWA e la nostra sono indipendenti)


static func _scheda(o: Dictionary) -> Dictionary:
	var p: Dictionary = o.duplicate(true)
	p["name"] = o.get("n")
	p["role"] = o.get("r")
	p["nick"] = o.get("nk", "")
	p["ext"] = o.get("ex", 0)
	p["hist"] = o.get("hi", [])
	return p


static func differenza(sv: StatoCarriera, rif: Dictionary) -> String:
	var d: String = Riferimenti.prima_differenza(sv.d, rif, IGNORA)
	if d != "":
		return d
	var rost_mia: Dictionary = sv.d["rost"]
	var rost_rif: Dictionary = rif["rost"]
	if rost_mia.keys() != rost_rif.keys():
		return "club con la rosa"
	for n in rost_rif:
		if rost_mia[n].size() != rost_rif[n].size():
			return "rosa di " + n
		for j in rost_rif[n].size():
			for k in rost_rif[n][j]:
				var rv: Variant = rost_rif[n][j][k]
				var mv: Variant = rost_mia[n][j].get(k)
				if k == "trait":
					rv = "" if rv == null else rv
					mv = "" if mv == null else mv
				if not Riferimenti.uguali(mv, rv):
					return "rosa di %s, giocatore %d, %s: %s invece di %s" % [n, j, k, str(mv).left(40), str(rv).left(40)]
	if sv.squad.size() != rif["squad"].size():
		return "rosa: %d giocatori invece di %d" % [sv.squad.size(), rif["squad"].size()]
	for j in rif["squad"].size():
		var x: Dictionary = _scheda(rif["squad"][j])
		var p: Dictionary = sv.squad[j]
		for k in ["full", "age", "tl", "tf", "tv", "s", "dev", "sk", "ra", "ret", "retHold", "inj", "cond", "name", "label", "sur", "gen", "f", "pri", "tk", "star", "nat", "pos", "ae"]:
			var rv2: Variant = x.get(k)
			var mv2: Variant = p.get(k)
			if rv2 == null and not Js.vero(mv2):
				continue
			if not Riferimenti.uguali(mv2, rv2):
				return "giocatore %d (%s) %s: %s invece di %s" % [j, x["full"], k, str(mv2).left(40), str(rv2).left(40)]
	if sv.d["lineO"] != rif["lineO"] or sv.d["lineD"] != rif["lineD"]:
		return "linee"
	return ""
