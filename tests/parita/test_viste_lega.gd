extends Collaudo
## Parita' dei testi delle viste delle leghe europee con la PWA: il formato a parole di ogni livello di ogni lega (lnFormatTxt).
## Riferimento: tests/riferimenti/viste_lega.json (tools/parita/genera-viste-lega.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_formato_dei_livelli() -> void:
	var casi: Array = Riferimenti.carica("viste_lega")
	var male: Array[String] = []
	for c in casi:
		for tr in FormatiLeghe.def(c["lk"])["tiers"]:
			if tr["id"] == c["id"]:
				var mio: String = VisteLega.formato_txt(c["lk"], tr)
				if mio != c["txt"]:
					male.append("%s %s: «%s» invece di «%s»" % [c["lk"], c["id"], mio, c["txt"]])
	ok("formato di %d livelli uguale alla PWA" % casi.size(), casi.size() > 0 and male.is_empty(), "; ".join(male.slice(0, 4)))
