extends Collaudo
## Morale e affiatamento (scelte dell'app, docs/DIFFERENZE-NOTE.md): la reazione ai break dentro la partita (MoralePartita), i litigi sotto soglia (Litigi), gli allenamenti e gli
## imprevisti con il morale alto, il colore della barra del morale.


class Mock:
	var s: Dictionary = {}


func area() -> String:
	return "carriera"


func _carriera() -> StatoCarriera:
	return AvvioCarriera.avvia("BFD La Fotta Offence", ContestoCarriera.new(777), {"coach": null})


func _squadra() -> Array:
	var l: Array = []
	for i in 3:
		var m: Mock = Mock.new()
		for k in Campo.KEYS:
			m.s[k] = 60.0
		l.append(m)
	return l


func _partita(morale: float, livello: int) -> StatoPartita:
	var g: StatoPartita = StatoPartita.new()
	g.mor_car = morale
	g.lvl = [0.0, float(livello)]
	return g


func _stat(sq: Array) -> float:
	return float((sq[0] as Mock).s[Campo.KEYS[0]])


func test_reazione_al_break() -> void:
	var alta: Array = _squadra()
	var g: StatoPartita = _partita(95.0, 0)
	MoralePartita.dopo_meta(g, alta, 1, 1)   # l'avversaria segna dopo aver battuto il pull: break subito
	ok("morale alto: dopo un break subito la squadra si carica (statistiche in piu')", _stat(alta) > 60.0 and g.mor_off > 0, str(_stat(alta)))
	var bassa: Array = _squadra()
	var g2: StatoPartita = _partita(15.0, 1)
	MoralePartita.dopo_meta(g2, bassa, 1, 1)
	ok("morale basso: dopo un break subito la squadra si sfalda (statistiche in meno)", _stat(bassa) < 60.0 and g2.mor_off < 0, str(_stat(bassa)))
	var media: Array = _squadra()
	var g3: StatoPartita = _partita(55.0, 1)
	MoralePartita.dopo_meta(g3, media, 1, 1)
	uguale("morale nella norma: nessun effetto", 60.0, _stat(media))
	MoralePartita.dopo_meta(g2, bassa, 0, 1)   # la meta dopo (non e' un break): l'effetto si spegne di un passo alla volta
	ok("l'effetto dura un punto e poi si spegne", _stat(bassa) > 57.0 and absf(g2.mor_off) < 3.0)
	var fuori: Array = _squadra()
	MoralePartita.dopo_meta(_partita(-1.0, 0), fuori, 1, 1)
	uguale("fuori dalla carriera (morale -1) non cambia niente", 60.0, _stat(fuori))


func test_difficolta_e_morale_nella_partita() -> void:
	var facile: StatoPartita = _partita(60.0, 0)
	var estrema: StatoPartita = _partita(60.0, 3)
	MoralePartita.dopo_meta(facile, _squadra(), 1, 0)
	MoralePartita.dopo_meta(estrema, _squadra(), 1, 0)
	ok("un punto subito abbassa il morale di piu' alla difficolta' alta", estrema.mor_car < facile.mor_car, "%s %s" % [estrema.mor_car, facile.mor_car])
	var f2: StatoPartita = _partita(60.0, 0)
	var e2: StatoPartita = _partita(60.0, 3)
	MoralePartita.dopo_meta(f2, _squadra(), 0, 1)
	MoralePartita.dopo_meta(e2, _squadra(), 0, 1)
	ok("un punto segnato alza il morale di piu' alla difficolta' bassa", f2.mor_car > e2.mor_car and e2.mor_car > 60.0, "%s %s" % [f2.mor_car, e2.mor_car])


func test_litigi_nascono_e_si_risolvono() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	sv.chem = 80.0
	for i in 40:
		Litigi.dopo_partita(sv, ctx)
	ok("con l'affiatamento alto non si litiga mai", Litigi.attivo(sv) == null)
	sv.chem = 10.0
	for i in 60:
		if Litigi.attivo(sv) != null:
			break
		Litigi.dopo_partita(sv, ctx)
	ok("con l'affiatamento basso prima o poi due giocatori litigano", Litigi.attivo(sv) != null)
	uguale("la coppia ha due giocatori della rosa", 2, Litigi.coppia(sv).size())
	ok("c'e' l'avvertenza nelle notizie", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool: return str(a["txt"]).begins_with("Avvertenza")))
	sv.chem = 10.0 + Litigi.SALITA + 1.0
	Litigi.dopo_partita(sv, ctx)
	ok("se l'affiatamento risale in fretta fanno pace da soli", Litigi.attivo(sv) == null)
	# il club interviene se non cambia niente
	sv.chem = 10.0
	sv.d["lit"] = {"a": sv.squad[0]["full"], "b": sv.squad[1]["full"], "c0": 10.0, "n": 0}
	var cassa: int = sv.cash
	for i in Litigi.PARTITE_MAX:
		Litigi.dopo_partita(sv, ctx)
	ok("dopo qualche partita interviene il club: costa crediti e riporta affiatamento", Litigi.attivo(sv) == null and sv.cash < cassa and sv.chem >= 10.0 + Litigi.AFFIATAMENTO_CLUB - 1.0, "%d %d %f" % [cassa, sv.cash, sv.chem])
	sv.d["lit"] = {"a": "Nessuno Qui", "b": sv.squad[1]["full"], "c0": 10.0, "n": 0}
	Litigi.dopo_partita(sv, ctx)
	ok("se uno dei due lascia la squadra il litigio finisce", Litigi.attivo(sv) == null)


func test_morale_alto_in_carriera() -> void:
	var sv: StatoCarriera = _carriera()
	sv.mor = 60.0
	uguale("sotto 70 gli allenamenti rendono come sempre", 1.0, Forza.mor_allenamento(sv))
	sv.mor = 100.0
	vicino("al massimo del morale gli allenamenti rendono il 15% in piu'", 1.15, Forza.mor_allenamento(sv))
	sv.mor = 50.0
	ok("gli imprevisti positivi richiedono il morale alto", not Dinamica.evt_ok(sv, "gruppo") and not Dinamica.evt_ok(sv, "volontari"))
	sv.mor = 80.0
	ok("con il morale alto gli imprevisti positivi possono capitare", Dinamica.evt_ok(sv, "gruppo"))
	vicino("le richieste di premio dimezzano con il morale alto", 1.0, Dinamica.evt_peso(sv, "aumento"))
	sv.mor = 90.0
	vicino("...e spariscono dall'85", 0.0, Dinamica.evt_peso(sv, "aumento"))
	sv.mor = 40.0
	vicino("con il morale normale pesano come nella PWA", 2.0, Dinamica.evt_peso(sv, "aumento"))


func test_colore_barra_morale() -> void:
	var rosso: Color = RiquadriCasa.colore_morale(0.0)
	var verde: Color = RiquadriCasa.colore_morale(100.0)
	ok("la barra e' rossa al minimo", rosso.r > rosso.g and rosso.r > rosso.b)
	ok("la barra e' verde al massimo", verde.g > verde.r and verde.g > verde.b)
