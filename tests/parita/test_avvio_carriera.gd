extends Collaudo
## Parita' P0 dell'inizio di una carriera con la PWA (startCareer, careerInit): lo stato intero dopo la scelta della squadra, con una squadra di Serie A, B e C. Si confrontano tutti i campi dello stato
## (rose delle avversarie, calendario, tabelle, altre serie, obiettivo e sponsor, staff, allenatore, avvisi) e la tua rosa giocatore per giocatore.
## Riferimento: tests/riferimenti/carriera_avvio.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "carriera"


func test_avvio_carriera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_avvio")
	var male: Array[String] = []
	for c in r["casi"]:
		var q: String = "%s " % c["nome"]
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ctx, {"coach": null})
		var d: String = ConfrontoCarriera.differenza(sv, c["dump"])
		if d != "":
			male.append(q + d)
	ok("inizio carriera identico alla PWA (%d squadre di Serie A, B e C)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))


func test_subentro() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_subentro")
	var male: Array[String] = []
	for c in r["casi"]:
		var q: String = "%s (%s) " % [c["nome"], c["sr"]]
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var nome: String = Allenatore.relief_offer(str(c["sr"]), null, ctx)
		var o2: String = Allenatore.relief_offer(str(c["sr"]), nome, ctx)
		if nome != c["nome"] or o2 != c["o2"]:
			male.append(q + "squadre proposte: %s, %s" % [nome, o2])
			continue
		var ctx2: ContestoCarriera = ContestoCarriera.new(int(c["seme"]) + 100)
		var sv: StatoCarriera = AvvioCarriera.avvia(nome, ctx2, {"coach": {"n": "Prova", "s": "Test"}, "relief": true})
		var d: String = ConfrontoCarriera.differenza(sv, c["dump"])
		if d != "":
			male.append(q + d)
	ok("subentro a una squadra in crisi identico alla PWA (%d casi: squadre proposte, giornate giocate a vuoto, obiettivo salvezza, sponsor, notizie)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
