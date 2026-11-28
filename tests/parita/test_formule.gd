extends Collaudo
## Parita' P0 delle formule pure con la PWA: Overall per ruolo, tratti, crescita, tetti, aspetto, rose generate, potenza e livello.

var _r: Dictionary


func area() -> String:
	return "formule"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("formule")
	return _r


func test_overall_tratti_crescita() -> void:
	var male: Dictionary = {}
	for c in _ref()["formule"]:
		var ing: Dictionary = c["ingresso"]
		var x: Dictionary = {"s": ing["s"]}
		if ing["role"] != "":
			x["role"] = ing["role"]
		var nome: String = ing["name"]
		var prove: Dictionary = {
			"ovr": Overall.ovr(x) == c["ovr"],
			"ovrX": Overall.ovr_x(x) == c["ovrX"],
			"posOf": Overall.pos_of(x) == c["pos"],
			"rate": Overall.rate(ing["s"], "H") == c["rate"]["H"] and Overall.rate(ing["s"], "C") == c["rate"]["C"] and Overall.rate(ing["s"], "D") == c["rate"]["D"],
			"traitFor": Tratti.trait_for(nome, ing["s"], ing["role"] if ing["role"] != "" else "C") == c["tratto"],
			"devOf": Tratti.dev_of(nome) == c["dev"],
		}
		var i: int = (_ref()["formule"] as Array).find(c)
		prove["capVal"] = Progressione.cap_val(nome, Overall.KEYS[i % 12], 60 + i % 40) == float(c["cap"])
		for k in prove:
			if not prove[k]:
				male[k] = male.get(k, 0) + 1
	var n: int = _ref()["formule"].size()
	for k in ["ovr", "ovrX", "posOf", "rate", "traitFor", "devOf", "capVal"]:
		ok("%s identico alla PWA su %d giocatori" % [k, n], not male.has(k), "%d diversi" % male.get(k, 0))


func test_rose_generate() -> void:
	for c in _ref()["rose"]:
		var rosa: Array = GenerazioneRose.make_roster(c["potenza"], c["seme"])
		var uguali: bool = rosa.size() == c["rosa"].size()
		var primo: String = ""
		for i in mini(rosa.size(), c["rosa"].size()):
			if rosa[i] != c["rosa"][i]:
				uguali = false
				if primo.is_empty():
					primo = " primo diverso: %s invece di %s" % [str(rosa[i]).left(160), str(c["rosa"][i]).left(160)]
		ok("makeRoster(%s, «%s»): 14 giocatori identici (nomi, eta', talenti, 12 statistiche)" % [c["potenza"], c["seme"]], uguali, primo)
		uguale("  rosterPower", float(c["rosterPower"]), Potenza.roster_power(rosa))
		uguale("  rosterLevel", float(c["rosterLevel"]), Potenza.roster_level(rosa))
		uguale("  bestSeven", c["bestSeven"], Potenza.best_seven(rosa).map(func(o: Dictionary) -> String: return o["n"]))


func test_aspetto() -> void:
	var male: Array[String] = []
	for c in _ref()["aspetti"]:
		var a: Dictionary = Aspetto.make_look(c["chiave"], c["f"])
		if a != c["aspetto"]:
			male.append("%s (f=%s): %s invece di %s" % [c["chiave"], c["f"], a, c["aspetto"]])
	ok("makeLook identico su %d casi (giocatori veri con aspetto dedicato e generati, maschili e femminili)" % _ref()["aspetti"].size(), male.is_empty(), "; ".join(male).left(400))


func test_potenza_da_valori() -> void:
	for c in _ref()["power_of_vals"]:
		uguale("powerOfVals su %d valori" % c["vals"].size(), float(c["potenza"]), Potenza.power_of_vals(c["vals"]))   # JavaScript non distingue 0 da 0.0
