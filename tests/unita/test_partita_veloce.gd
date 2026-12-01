extends Collaudo
## La partita veloce con le squadre vere (Preparazione.avvia_veloce, PWA startQuick): lo stato dopo l'avvio e lo stesso avvio con lo stesso seme.


func area() -> String:
	return "motore"


func _avvia(d: int, lunghezza: int, inizia: int) -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(4242)
	sim.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), d, lunghezza, inizia)
	return sim


func test_stato_dopo_l_avvio() -> void:
	var sim: MatchSim = _avvia(2, 11, 1)
	var g: StatoPartita = sim.g
	uguale("nome della tua squadra", "BFD La Fotta Offence", g.my_name)
	uguale("nome dell'avversaria", "DiscoBolo", g.opp_name)
	vicino("mete per vincere", 11.0, g.target)
	uguale("difficolta' (Difficile)", [0.0, 2.0], g.lvl)
	vicino("bonus degli avversari (Difficile = +4)", 4.0, g.opp_plus)
	ok("la partita e' in corso e tocca all'avversaria in attacco", g.in_match and g.next_rec == 1.0 and g.start_rec == 1.0)
	uguale("sette in campo per squadra", [7, 7], [sim.t[0].size(), sim.t[1].size()])
	ok("l'identita' tattica dell'avversaria c'e'", g.idn.size() == 2 and g.idn[1] != null)
	ok("in Facile ci sono i suggerimenti e le linee dei tagli; in Difficile no", _avvia(0, 7, 0).g.hint and _avvia(0, 7, 0).g.routes and not g.hint and not g.routes)
	vicino("una durata non valida diventa quella predefinita", 7.0, _avvia(0, 9, 0).g.target)


func test_stesso_seme_stessa_partita() -> void:
	var a: MatchSim = _avvia(1, 7, 0)
	var b: MatchSim = _avvia(1, 7, 0)
	var uguali: bool = true
	for i in 7:
		if a.t[0][i].name != b.t[0][i].name or a.t[1][i].x != b.t[1][i].x or a.t[0][i].y != b.t[0][i].y:
			uguali = false
	ok("stesso seme, stessi giocatori e stesse posizioni", uguali)
