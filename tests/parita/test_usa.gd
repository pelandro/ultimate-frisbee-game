extends Collaudo
## Parita' P0 del campionato USA con la PWA (35-usa/): l'inizio di una carriera (rose di tutti i club, Conference, ranking, obiettivo, sponsor) maschile e Women, e la stagione intera partita per partita
## (giornate di Conference, interregionali, ranking, Play-in, Nationals, fine stagione) con la tua squadra che vince o perde.
## Riferimenti: tests/riferimenti/carriera_avvio_usa.json e carriera_stagione_usa.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func test_avvio_usa() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_avvio_usa")
	var male: Array[String] = []
	for c in r["casi"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = CarrieraUsa.start_career(c["nome"], ctx, {"coach": null})
		var d: String = ConfrontoCarriera.differenza(sv, c["dump"])
		if d != "":
			male.append("%s: %s" % [c["nome"], d])
	ok("inizio carriera USA identico alla PWA (%d club, maschili e Women)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
