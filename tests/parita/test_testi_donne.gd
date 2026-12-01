extends Collaudo
## Parita' dei testi al femminile e della moneta al posto di «crediti» con la PWA (tests/riferimenti/testi_donne.json, tools/parita/genera-testi-donne.js),
## e quando valgono nell'app: solo nelle schermate Women e in italiano per il femminile, ovunque per la moneta.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_come_nella_pwa() -> void:
	var r: Dictionary = Riferimenti.carica("testi_donne")
	var male: Array = []
	for c in r["femminile"]:
		var mio: String = Femminile.adatta(str(c[0]))
		if mio != str(c[1]):
			male.append("«%s» → «%s» invece di «%s»" % [c[0], mio, c[1]])
	ok("%d frasi al femminile come nella PWA" % (r["femminile"] as Array).size(), (r["femminile"] as Array).size() > 200 and male.is_empty(), "%d diverse: %s" % [male.size(), "; ".join(male.slice(0, 3))])
	male = []
	for c in r["moneta"]:
		var mio: String = TraduzioneGioco.moneta(str(c[0]))
		if mio != str(c[1]):
			male.append("«%s» → «%s» invece di «%s»" % [c[0], mio, c[1]])
	ok("%d frasi con la moneta come nella PWA" % (r["moneta"] as Array).size(), (r["moneta"] as Array).size() > 30 and male.is_empty(), "%d diverse: %s" % [male.size(), "; ".join(male.slice(0, 3))])


func test_nelle_etichette() -> void:
	ServizioLingua.applica("it")
	var m: String = TraduzioneGioco.MONETA
	var schermata: Node = Node.new()
	albero.root.add_child(schermata)
	var l: Label = Label.new()
	schermata.add_child(l)
	ok("fuori dalle schermate Women le scritte restano", str(l.tr("I giocatori")) == "I giocatori", str(l.tr("I giocatori")))
	ok("al posto di «crediti» c'e' la moneta, che il font del gioco sa disegnare", str(l.tr("+20 crediti")) == "+20 " + m and TemaPixel.font(TemaPixel.FONT_TESTO).has_char(m.unicode_at(0)), str(l.tr("+20 crediti")))
	ContestoTesti.dichiara(schermata, true)
	ok("nelle schermate Women il testo va al femminile", str(l.tr("I giocatori")) == "Le giocatrici", str(l.tr("I giocatori")))
	var sopra: Node = Node.new()
	schermata.add_child(sopra)
	ContestoTesti.dichiara(sopra, false)
	ok("la finestra sopra (la Guida) dichiara il suo", str(l.tr("I giocatori")) == "I giocatori")
	sopra.free()
	ok("chiusa la finestra torna quello di sotto", ContestoTesti.donne())
	ServizioLingua.applica("en")
	ok("nelle altre lingue si traduce il testo del gioco, senza femminile", str(l.tr("Rosa")) == Traduttore.tr_testo("Rosa") and str(l.tr("Crediti insufficienti")) == "Not enough funds", str(l.tr("Crediti insufficienti")))
	ServizioLingua.applica("it")
	schermata.free()
	ok("uscita la schermata il femminile se ne va", not ContestoTesti.donne())


func test_schermate() -> void:
	var p: Node = (load("res://app/schermate/partita_veloce.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	ok("partita veloce maschile: niente femminile", not ContestoTesti.donne())
	p.call("_imposta_divisione", "w")
	ok("scelta la divisione femminile: femminile", ContestoTesti.donne())
	p.free()
	ok("chiusa la schermata torna com'era", not ContestoTesti.donne())
