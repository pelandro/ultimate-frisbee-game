extends Collaudo
## Parita' P0 delle rose dei club delle leghe europee maschili con la PWA (lnRoster): tutti i club, due semi, due stagioni di carriera (le stelle invecchiano) e due dimensioni di rosa.
## Nomi, eta', ruolo, tratto, talenti, statistiche e tutti gli altri campi di ogni giocatore. Riferimento: tests/riferimenti/carriera_rose_leghe.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func livello() -> String:
	return "pr"


## La prima differenza tra due rose ("" se identiche). Nessun tratto: la PWA scrive null, Godot il testo vuoto.
static func prima_differenza(mia: Array, ref: Array) -> String:
	if mia.size() != ref.size():
		return "%d giocatori invece di %d" % [mia.size(), ref.size()]
	for i in mia.size():
		var m: Dictionary = mia[i]
		var r: Dictionary = ref[i]
		for k in r:
			var mv: Variant = m.get(k)
			var rv: Variant = r[k]
			if k == "trait":
				mv = "" if mv == null else mv
				rv = "" if rv == null else rv
			var d: String = Riferimenti.prima_differenza(mv, rv, [], "/" + k)
			if d != "":
				return "giocatore %d (%s): %s" % [i, r["full"], d]
		for k in m:
			if not r.has(k) and Js.vero(m[k]):
				return "giocatore %d (%s): campo in piu' %s" % [i, r["full"], k]
	return ""


func test_rose_leghe_europee() -> void:
	var ref: Dictionary = Riferimenti.carica("carriera_rose_leghe")
	var club_ok: int = 0
	var giocatori: int = 0
	var male: Array[String] = []
	for c in ref["casi"]:
		var rosa: Array = RoseLega.ln_roster(c["club"], c["seme"], c["opt"], int(c["stagione"]))
		giocatori += (c["rosa"] as Array).size()
		var d: String = prima_differenza(rosa, c["rosa"])
		if d.is_empty():
			club_ok += 1
		elif male.size() < 4:
			male.append("%s (%s, stagione %d): %s" % [c["club"], c["seme"], int(c["stagione"]), d])
	ok("rose dei club europei identiche alla PWA: %d su %d (%d giocatori)" % [club_ok, (ref["casi"] as Array).size(), giocatori], club_ok == (ref["casi"] as Array).size(), "; ".join(male))


func test_rose_usa() -> void:
	var ref: Dictionary = Riferimenti.carica("carriera_rose_usa")
	var club_ok: int = 0
	var giocatori: int = 0
	var male: Array[String] = []
	for c in ref["casi"]:
		var rosa: Array = RoseUsa.us_roster(c["club"], c["seme"], c["opt"], int(c["stagione"]))
		giocatori += (c["rosa"] as Array).size()
		var d: String = prima_differenza(rosa, c["rosa"])
		if d.is_empty():
			club_ok += 1
		elif male.size() < 4:
			male.append("%s (%s, stagione %d): %s" % [c["club"], c["seme"], int(c["stagione"]), d])
	ok("rose dei club USA maschili identiche alla PWA: %d su %d (%d giocatori)" % [club_ok, (ref["casi"] as Array).size(), giocatori], club_ok == (ref["casi"] as Array).size(), "; ".join(male))


func test_rose_femminili() -> void:
	var ref: Dictionary = Riferimenti.carica("carriera_rose_donne")
	var club_ok: int = 0
	var giocatori: int = 0
	var male: Array[String] = []
	for c in ref["casi"]:
		var rosa: Array = RoseUsa.us_roster(c["club"], c["seme"], {}, 1) if c["tipo"] == "uw" else RoseLega.ln_roster(c["club"], c["seme"], {}, 1)
		giocatori += (c["rosa"] as Array).size()
		var d: String = prima_differenza(rosa, c["rosa"])
		if d.is_empty():
			club_ok += 1
		elif male.size() < 4:
			male.append("%s (%s): %s" % [c["club"], c["seme"], d])
	ok("rose femminili (USA Women e leghe europee) identiche alla PWA: %d su %d (%d giocatrici)" % [club_ok, (ref["casi"] as Array).size(), giocatori], club_ok == (ref["casi"] as Array).size(), "; ".join(male))
