extends Collaudo
## Parita' del motore della partita con la PWA, a finestre di fotogrammi di partite intere (livello P2 esteso, docs/TEST.md).
## Riferimenti: tests/riferimenti/motore_finestre.json (tools/parita/genera-motore.js). Ogni finestra parte da uno stato esatto della PWA.

var _r: Dictionary


func area() -> String:
	return "motore"


func _ref() -> Dictionary:
	if _r.is_empty():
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
	ok("stato della PWA ricaricato e riscritto identico in %d finestre" % _ref()["finestre"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
