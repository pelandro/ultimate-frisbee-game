extends Collaudo
## Parita' dei Riconoscimenti con la PWA: la pixel art di ogni badge (per difficolta', vinto e da ottenere) e il registro dopo una sequenza di assegnazioni.
## Riferimento: tests/riferimenti/riconoscimenti.json (tools/parita/genera-riconoscimenti.js).


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func _testo(rett: Array) -> String:
	return ";".join(rett.map(func(r: Array) -> String: return "%d,%d,%d,%s" % [r[0], r[1], r[2], r[3]]))


func test_disegni() -> void:
	var r: Dictionary = Riferimenti.carica("riconoscimenti")
	var male: Array[String] = []
	for b in r["badge"]:
		for v in [["on", false], ["off", true]]:
			if _testo(DisegnoBadge.rettangoli(b["k"], b["d"], v[1])) != str(b[v[0]]):
				male.append("%s %s %s" % [b["k"], b["d"], v[0]])
	ok("%d badge uguali alla PWA, vinti e da ottenere" % (r["badge"] as Array).size(), male.is_empty() and (r["badge"] as Array).size() > 80, ", ".join(male.slice(0, 10)))


func test_registro() -> void:
	var r: Dictionary = Riferimenti.carica("riconoscimenti")
	var registro: Dictionary = {}
	var male: Array[String] = []
	for p in r["registro"]:
		var a: Array = p["args"]
		var esito: bool
		if p["op"] == "carriera":
			esito = Riconoscimenti.dai(registro, a[0], a[1], a[2], int(a[3]), 1000)
		else:
			esito = Riconoscimenti.dai_mese(registro, int(a[0]), a[1], a[2], 1000)
		var senza: Dictionary = registro.duplicate(true)
		for k in senza:
			senza[k].erase("at")
		var d: String = Riferimenti.prima_differenza({"esito": esito, "dopo": senza}, {"esito": p["esito"], "dopo": p["dopo"]})
		if d != "":
			male.append("%s %s: %s" % [p["op"], str(a), d])
	ok("assegnazioni uguali alla PWA: una volta per difficolta' e per mese, chiavi sconosciute ignorate", male.is_empty(), "; ".join(male.slice(0, 4)))
	var n: int = Riconoscimenti.quanti(registro)
	ok("il totale conta i badge delle carriere e le volte di quelli del mese", n > 0 and Riconoscimenti.ha_novita(registro), str(n))
	ok("visti una volta, non brillano piu'", Riconoscimenti.segna_visti(registro) and not Riconoscimenti.ha_novita(registro) and not Riconoscimenti.segna_visti(registro))
