extends Collaudo


func area() -> String:
	return "motore"


func test_anticipo_torneo_blocca_la_direzione_e_poi_restituisce_il_controllo() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "anticipo-A"), GenerazioneRose.make_roster(60, "anticipo-B"), {"rec": 1, "lvl": 1})
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	var p: GiocatoreSim = sim.t[0][0]
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.pull = null
	g.walk = null
	g.freeze = 0.0
	g.scheme_open = false
	g.holder = sim.t[1][0]
	g.ctrl_h = g.holder
	g.ctrl = p
	p.x = 50.0
	p.y = 18.0
	ses.comando("dir_difesa", [1.0, 0.0])
	ses.comando("pulsante_difesa", [true])
	ok("il comando fuori dal torneo non avvia l'anticipo", not sim.ia_def.in_anticipo(p))

	g.opt["difesa_torneo"] = true
	ses.comando("pulsante_difesa", [true])
	ok("il comando in torneo avvia l'anticipo sul difensore selezionato", sim.ia_def.in_anticipo(p))
	sim.ia_def.auto_ctrl()
	ok("il controllo automatico rispetta la selezione durante l'anticipo", g.ctrl == p)
	ses.comando("dir_difesa", [-1.0, 0.0])
	for i in 6:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("invertire il comando durante il passo non inverte il movimento", p.x > 50.0 and p.vx > 0.0)
	for i in 8:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("durante il recupero il passo non può più intercettare né ripartire", not sim.ia_def.in_anticipo(p) and not sim.ia_def.anticipo_pronto())
	for i in 20:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("dopo il recupero si può anticipare di nuovo", sim.ia_def.anticipo_pronto())
	ses.chiudi()
