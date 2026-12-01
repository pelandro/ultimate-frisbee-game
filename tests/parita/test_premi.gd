extends Collaudo
## Parita' dei premi (Sostenitore, Prima settimana): le stesse risposte del database e scelte del giocatore danno lo stesso stato e lo stesso registro, e la ricerca
## dell'amministratore trova gli stessi giocatori. Riferimento: tests/riferimenti/divise.json (tools/parita/genera-divise.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_premi_come_nella_pwa() -> void:
	var r: Dictionary = Riferimenti.carica("divise")
	var stato: Dictionary = {}
	var registro: Dictionary = {}
	var male: Array[String] = []
	var i: int = 0
	for c in r["premi"]:
		i += 1
		var cambiato: Variant = null
		match str(c["t"]):
			"g":
				cambiato = Premi.applica(stato, registro, c["v"], 1000)
			"wear":
				Premi.vesti(stato, bool(c["v"]))
			"stad":
				Premi.accendi_stadio(stato, bool(c["v"]))
			_:
				Premi.visti(stato)
		var suo: Dictionary = Premi.leggi(c["stato"])
		var mio: Dictionary = Premi.leggi(stato)
		var uguale_stato: bool = Premi.CHIAVI.all(func(k: String) -> bool: return Js.vero(suo.get(k)) == Js.vero(mio.get(k)))
		var chiavi: Array = registro.keys()
		chiavi.sort()
		var sue: Array = (c["reg"] as Dictionary).keys()
		sue.sort()
		if cambiato != c["ch"] or not uguale_stato or chiavi != sue or Premi.indossa_divisa(stato) != bool(c["kit"]) or Premi.stadio_acceso(stato) != bool(c["stadio"]) \
				or Premi.quanti(stato) != int(c["n"]) or Premi.novita(stato, registro) != bool(c["nuovo"]):
			male.append("passo %d (%s): %s / %s" % [i, c["t"], str(stato), str(c["stato"])])
	ok("%d passi uguali alla PWA" % i, male.is_empty(), "; ".join(male.slice(0, 3)))


func test_ricerca_come_nella_pwa() -> void:
	var r: Dictionary = Riferimenti.carica("divise")
	var male: Array[String] = []
	for c in r["cerca"]:
		var mio: Array = Premi.cerca(r["elenco"], str(c["q"])).map(func(p: Dictionary) -> String: return p["id"])
		if mio != (c["id"] as Array):
			male.append("«%s»: %s invece di %s" % [c["q"], str(mio), str(c["id"])])
	ok("%d ricerche uguali alla PWA" % (r["cerca"] as Array).size(), male.is_empty(), "; ".join(male))
