extends Collaudo
## Ciclo di vita del motore: una partita (MatchSim e i suoi sistemi si tengono a vicenda) dopo chiudi() non lascia oggetti in memoria.
## Nel gioco si gioca una partita dopo l'altra: un ciclo di riferimenti dimenticato farebbe crescere la memoria a ogni partita.


func area() -> String:
	return "motore"


func _una_partita(fotogrammi: int) -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(5)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "vita-A"), GenerazioneRose.make_roster(60, "vita-B"), {"rec": 0, "lvl": 1, "hero": 2})
	for i in fotogrammi:
		sim.punto.update(1.0 / 60.0)
		if sim.g.mode == "half":
			sim.punto.start_second_half()
	sim.chiudi()


func test_nessuna_perdita_dopo_chiudi() -> void:
	_una_partita(60)   # la prima volta si caricano gli script: non conta
	var prima: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for k in 3:
		_una_partita(1200)
	var dopo: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	ok("tre partite giocate e chiuse non lasciano oggetti in memoria", dopo <= prima, "oggetti prima %d, dopo %d" % [prima, dopo])
