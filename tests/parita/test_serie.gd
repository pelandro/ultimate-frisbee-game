extends Collaudo
## Parita' degli indicatori delle serie sotto i giocatori (stella del lancio, cerchio e scia atletica): stesse chiamate di disegno della PWA, e in partita
## compaiono sotto chi e' in serie (PWA: 20-ui/02b-serie-atletica.js e drawPlayers).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_chiamate_di_disegno() -> void:
	var male: Array = []
	var n: int = 0
	for c in Riferimenti.carica("serie")["casi"]:
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		var q: Dictionary = c["par"]
		if c["nome"] == "lancio":
			SerieATerra.lancio(reg, int(q["x"]), int(q["y"]), q["hot"])
		else:
			SerieATerra.atletica(reg, int(q["x"]), int(q["y"]), float(q["vx"]), float(q["vy"]), float(q["ph"]), q["together"])
		var attese: Array = c["calls"]
		n += attese.size()
		if reg.chiamate.size() != attese.size():
			male.append("%s %s: %d chiamate invece di %d" % [c["nome"], str(q), reg.chiamate.size(), attese.size()])
			continue
		for i in attese.size():
			if reg.canonica(reg.chiamate[i]) != reg.canonica(attese[i]):
				male.append("%s %s [%d]: %s invece di %s" % [c["nome"], str(q), i, str(reg.chiamate[i]), str(attese[i])])
				break
	ok("%d chiamate di disegno delle serie uguali alla PWA" % n, n > 100 and male.is_empty(), "; ".join(male.slice(0, 4)))


func test_in_partita() -> void:
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	for i in 10:
		await albero.process_frame
	var sim: MatchSim = p.get("sim")
	var vista: VistaPartita = p.get("vista")
	var chi: Array = sim.t[0].filter(func(q: GiocatoreSim) -> bool: return vista.omini.nodi.has(q) and (vista.omini.nodi[q] as NodoOmino).visible)
	ok("ci sono giocatori sullo schermo", not chi.is_empty())
	if not chi.is_empty():
		var q: GiocatoreSim = chi[0]
		q.hot = true
		for i in 3:
			await albero.process_frame
		var nodo: NodoOmino = vista.omini.nodi[q]
		ok("chi e' in serie ha la sua posa con la stella, ridisegnata a ogni fotogramma", typeof(nodo.chiave) == TYPE_STRING and nodo.chiave == "serie", str(nodo.chiave))
		q.hot = false
		for i in 3:
			await albero.process_frame
		ok("finita la serie si torna alle pose riusate", typeof(nodo.chiave) != TYPE_STRING, str(nodo.chiave))
	p.queue_free()
	await albero.process_frame


func test_figure_dei_primi_passi() -> void:
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	for i in 5:
		await albero.process_frame
	var figure: Array = p.call("_figure_serie")
	var pannello: PannelloPrimi = PannelloPrimi.new()
	albero.root.add_child(pannello)
	pannello.size = Vector2(844, 390)
	pannello.mostra("Primi passi · 1 di 16", "Le serie", "Testo", "", "Capito", false, figure)
	await albero.process_frame
	var fila: Node = pannello.find_child("figure", true, false)
	ok("il passo «Le serie» ha tre figure con la didascalia", fila != null and fila.get_child_count() == 3 and TestiManuale.passi().any(func(x: Dictionary) -> bool: return x["id"] == "streaks"))
	pannello.queue_free()
	p.queue_free()
	await albero.process_frame
