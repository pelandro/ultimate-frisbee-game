extends Collaudo
## Prova l'attrezzatura di prova: un'asserzione che non si accorge di un errore darebbe un verde falso a tutto il resto.
## Usa istanze a parte di Collaudo, così i controlli finti non finiscono nel rapporto vero.


func area() -> String:
	return "collaudo"


func test_uguale_e_stretto_sul_tipo() -> void:
	var c: Collaudo = Collaudo.new()
	c.uguale("intero contro intero", 1000, 1000)
	c.uguale("intero contro decimale", 1000, 1000.0)
	c.uguale("testo diverso", "a", "b")
	ok("solo il controllo uguale passa (gli altri due falliscono)", c.risultati[0]["ok"] and not c.risultati[1]["ok"] and not c.risultati[2]["ok"], "esiti: %s, %s, %s" % [c.risultati[0]["ok"], c.risultati[1]["ok"], c.risultati[2]["ok"]], "1000 e 1000.0 devono essere diversi: l'intero che diventa decimale dopo un JSON è un errore")


func test_vicino_rispetta_la_tolleranza() -> void:
	var c: Collaudo = Collaudo.new()
	c.vicino("dentro", 1.0, 1.0 + 1e-12)
	c.vicino("fuori", 1.0, 1.001, 1e-6)
	ok("dentro passa, fuori no", c.risultati[0]["ok"] and not c.risultati[1]["ok"], "esiti: %s, %s" % [c.risultati[0]["ok"], c.risultati[1]["ok"]])


func test_fallite_conta_solo_i_falliti() -> void:
	var c: Collaudo = Collaudo.new()
	c.ok("a", true)
	c.ok("b", false)
	c.ok("c", false)
	uguale("due fallite su tre", 2, c.fallite())
