extends Collaudo
## Parita' del motore della partita con la PWA, a finestre di fotogrammi di partite intere (livello P2 esteso, docs/TEST.md).
## Riferimenti: tests/riferimenti/motore_finestre.json (tools/parita/genera-motore.js). Ogni finestra parte da uno stato esatto della PWA.

var _r: Dictionary


func area() -> String:
	return "motore"


func _ref() -> Dictionary:
	if _r.is_empty():
		var alt: String = OS.get_environment("MOTORE_FINESTRE")   # prova densa fuori dal repository (tools/parita/genera-motore.js --denso)
		if alt != "":
			var json: JSON = JSON.new()
			json.parse(FileAccess.get_file_as_string(alt))
			_r = Dati.decodifica((json.data as Dictionary)["dati"])
		else:
			_r = Riferimenti.carica("motore_finestre")
	return _r


## Il ponte funziona: lo stato della PWA, caricato in Godot e riscritto, ha la stessa impronta calcolata da JavaScript (stesso testo canonico).
func test_ponte_stato() -> void:
	var male: Array[String] = []
	for f in _ref()["finestre"]:
		var sim: MatchSim = StatoMotore.carica(f["stato"])
		var errori: Array = sim.get_meta("errori_caricamento")
		if not errori.is_empty():
			male.append("%s@%d: %s" % [f["nome"], f["fotogramma"], str(errori.slice(0, 3))])
			continue
		var imp: String = StatoMotore.impronta(StatoMotore.albero(sim))
		if imp != f["impronta_inizio"]:
			male.append("%s@%d impronta diversa" % [f["nome"], f["fotogramma"]])
		sim.chiudi()
	ok("stato della PWA ricaricato e riscritto identico in %d finestre" % _ref()["finestre"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))


## Il cuore della parita': dallo stato esatto della PWA, stesso seme e stessi fotogrammi, il motore Godot deve dare lo stesso riassunto di ogni fotogramma
## e alla fine lo stesso stato intero (impronta). Una finestra che diverge indica il primo fotogramma sbagliato.
func test_finestre() -> void:
	var tot: int = 0
	var male: Array[String] = []
	for f in _ref()["finestre"]:
		var sim: MatchSim = StatoMotore.carica(f["stato"])
		var primo: int = -1
		for i in int(f["passi"]):
			sim.punto.update(1.0 / 60.0)
			if sim.g.mode == "half":
				sim.punto.start_second_half()
			if StatoMotore.riassunto(sim) != int(f["tracce"][i]):
				primo = i
				break
		var nome: String = "%s@%d" % [f["nome"], f["fotogramma"]]
		if primo >= 0:
			male.append("%s: fotogramma %d diverso" % [nome, primo])
		elif StatoMotore.impronta(StatoMotore.albero(sim)) != f["impronta_fine"]:
			male.append("%s: stato finale diverso (le tracce coincidono)" % nome)
		tot += 1
		sim.chiudi()
	ok("%d finestre di partite intere identiche alla PWA (riassunto di ogni fotogramma e stato finale)" % tot, male.is_empty(), "; ".join(male.slice(0, 6)))
