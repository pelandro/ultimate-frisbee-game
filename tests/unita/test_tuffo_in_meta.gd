extends Collaudo
## Due avversari arrivano di traverso sullo stesso disco, già in meta.


func area() -> String:
	return "motore"


func test_presa_contesa_in_meta() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), 1, 7, 0)
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	g.mode = "play"
	g.opt["cine"] = true
	g.dir = [1.0, -1.0]
	g.holder = null
	g.open = false
	g.gt = 10.0
	for team in sim.t:
		for q in team:
			q.x = 50.0
			q.y = 5.0
	var a: GiocatoreSim = sim.t[0][2]
	var d: GiocatoreSim = sim.t[1][3]
	a.x = 84.4
	a.y = 22.4
	d.x = 82.4
	d.y = 27.8
	d.s.tuf = 100.0
	g.flight = {"team": 0, "thrower": sim.t[0][0], "intended": a, "tx": 85.65, "ty": 24.68, "sx": 76.9, "sy": 20.5, "high": false, "sparo": false, "cat": "", "stall": 0.0}
	sim.rng.imposta_stato(7)
	sim.prese.land_disc()
	ok("la presa è dell'attaccante ed entrambi hanno tentato il tuffo", g.holder == a and a.dv != null and d.dv != null)
	ok("la meta attende il tuffatore che ha preso", g.goal_wait != null and g.goal_wait["p"] == a)
	for i in range(1, 7):
		g.gt = 10.0 + i * 0.05
		sim.prese.scivola_tuffi()
		ok("nessun passo indietro e disco al ricevitore (%d)" % i, a.x >= 84.4 and g.holder == a and g.disc["x"] == a.x and g.disc["y"] == a.y)
	vicino("il ricevitore arriva sulla linea del disco", 24.68, a.y)
	ok("il difensore manca la presa e si ferma prima", d.y > a.y + 1.0 and d.y < 27.8)
	var arrivo: Vector2 = Vector2(d.x, d.y)
	d.y -= 0.3   # il passo di movimento del marcatore precede la scivolata
	g.gt = 10.5
	sim.prese.scivola_tuffi()
	uguale("durante l'attesa della meta il difensore resta dove è atterrato", arrivo, Vector2(d.x, d.y))
	ses.chiudi()


class VistaProva:
	extends DisegnoOmini
	var centro: Vector2
	var misura: int
	var dischi: int = 0

	func _init(camera: CameraPartita) -> void:
		super(PittoreMuto.new(), camera, Effetti.new())

	func pdisc_sprite(x: float, y: float, _spin: float, sz: int, _tl: int, _inv: bool) -> void:
		centro = Vector2(x, y)
		misura = sz
		dischi += 1


func test_disco_nella_mano_del_portatore_del_replay() -> void:
	var cam: CameraPartita = CameraPartita.new()
	var vista: VistaProva = VistaProva.new(cam)
	var look: Dictionary = {"pal": {"gold": "#ffaa11"}, "uni": Stadio.UNI_BASE}
	var sx: Dictionary = {"x": 20.0, "y": 15.0, "dir": -1, "dive": 1.0, "air": 0.0, "team": 0, "look": DisegnoOmini.DEF_LOOK}
	var dx: Dictionary = sx.duplicate()
	dx.merge({"x": 21.0, "y": 14.0, "dir": 1, "team": 1}, true)
	var frame: Dictionary = {"p": [sx, dx], "d": [3.0, 4.0, 0.0], "kind": null, "h": 0}
	for i in 2:
		frame["h"] = i
		vista.disegna_replay(frame, look)
		var q: Dictionary = frame["p"][i]
		var atteso: Vector2 = Vector2(cam.sxw(q["x"]) + (-20 if i == 0 else 21), cam.syw(q["y"]) - 6)
		uguale("il disco segue chi ha preso, anche se cambia l'ordine di disegno", atteso, vista.centro)
		uguale("disco impugnato", 0, vista.misura)
	frame["h"] = -1
	vista.disegna_replay(frame, look)
	uguale("disco libero alle coordinate registrate", Vector2(cam.sxw(3.0), cam.syw(4.0) - 2), vista.centro)
	uguale("un solo disco per fotogramma", 3, vista.dischi)
