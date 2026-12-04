class_name Premi
extends RefCounted
## I premi che l'amministratore assegna a un profilo online: Sostenitore (badge, divisa Oro Nero e Stadio d'Oro) e badge Prima settimana. Sul database stanno in
## `ut/gifts/<id>` = {k: divisa, d: sostenitore, w: prima settimana, at}. Ogni dispositivo ne tiene una copia {k, d, w, off, knw, so}, cosi' la divisa resta anche
## senza rete: off = chi ce l'ha ha scelto di non indossarla, knw = divisa appena arrivata e non ancora vista, so = Stadio d'Oro spento.
## PWA: 50-schermate/35-premi.js

const CHIAVI: Array[String] = ["k", "d", "w", "off", "knw", "so", "tifoso"]
const BADGE: Array = [["SOST", "d"], ["PRIMA", "w"]]
const ADM_PR: Array = [["d", "Sostenitore"], ["w", "Prima settimana"]]   # la divisa (k) segue Sostenitore
const ADM_PAGE: int = 30


## PWA: premiLoad().
static func leggi(o: Variant) -> Dictionary:
	if not (o is Dictionary):
		return {}
	var out: Dictionary = {}
	for k in CHIAVI:
		out[k] = Js.vero(o.get(k))
	return out


## PWA: premiKit(): la divisa Oro Nero e' da indossare.
static func indossa_divisa(stato: Dictionary) -> bool:
	return Js.vero(stato.get("k")) and not Js.vero(stato.get("off"))


## PWA: premiWear(on). True se c'era qualcosa da cambiare.
static func vesti(stato: Dictionary, si: bool) -> bool:
	if not Js.vero(stato.get("k")):
		return false
	stato["off"] = not si
	return true


## PWA: premiStadio().
static func stadio_acceso(stato: Dictionary) -> bool:
	return Js.vero(stato.get("d")) and not Js.vero(stato.get("so"))


## PWA: premiStadioWear(on).
static func accendi_stadio(stato: Dictionary, si: bool) -> bool:
	if not Js.vero(stato.get("d")):
		return false
	stato["so"] = not si
	return true


## PWA: premiCount().
static func quanti(stato: Dictionary) -> int:
	return (1 if Js.vero(stato.get("d")) else 0) + (1 if Js.vero(stato.get("w")) else 0)


## PWA: premiNew().
static func novita(stato: Dictionary, registro: Dictionary) -> bool:
	if Js.vero(stato.get("knw")):
		return true
	for b in BADGE:
		var v: Variant = registro.get(b[0])
		if v is Dictionary and Js.vero(v.get("nw")):
			return true
	return false


## PWA: premiSeen().
static func visti(stato: Dictionary) -> bool:
	if not Js.vero(stato.get("knw")):
		return false
	stato["knw"] = false
	return true


## PWA: premiApply(g). Applica quello che dice il database (g = null: nessun premio, anche se prima c'era) allo stato e al registro dei Riconoscimenti, che cambia
## sul posto. True se e' cambiato qualcosa. `ora` in millisecondi.
static func applica(stato: Dictionary, registro: Dictionary, g: Variant, ora: int) -> bool:
	var d: Dictionary = g if g is Dictionary else {}
	var k: bool = Js.vero(d.get("d"))
	var sost: bool = k
	var prima: bool = Js.vero(d.get("w"))
	var aveva: bool = Js.vero(stato.get("k"))
	if k == aveva and sost == Js.vero(stato.get("d")) and prima == Js.vero(stato.get("w")):
		return false
	var off: bool = Js.vero(stato.get("off"))
	var knw: bool = Js.vero(stato.get("knw"))
	var so: bool = Js.vero(stato.get("so"))
	if k and not aveva:   # appena arrivata: si indossa subito
		off = false
		knw = true
	if not k:
		knw = false
	stato.merge({"k": k, "d": sost, "w": prima, "off": off, "knw": knw, "so": so}, true)
	for coppia in [["SOST", sost], ["PRIMA", prima]]:
		if coppia[1] and not registro.has(coppia[0]):
			registro[coppia[0]] = {"n": 1, "at": ora, "nw": 1}
		elif not coppia[1]:
			registro.erase(coppia[0])
	return true


## PWA: premiCode(id): il codice che il giocatore comunica, l'inizio dell'identificativo del suo profilo online.
static func codice(id: String) -> String:
	return id.left(8)


# ---------------------------------------------------------------- ricerca dell'amministratore (elenco di {id, n, p})

## PWA: admToks(list,q): piu' nomi o codici separati da virgole; anche da spazi, se sono tutti codici (cosi' si incolla una lista).
static func parole(elenco: Array, cercato: String) -> Array:
	var e_codice: Callable = func(x: String) -> bool:
		return x.length() >= 6 and elenco.any(func(p: Dictionary) -> bool: return str(p["id"]).to_lower().begins_with(x))
	var out: Array = []
	for pezzo in cercato.to_lower().replace(";", ",").split(",", false):
		var parte: String = pezzo.strip_edges()
		if parte == "":
			continue
		var w: Array = Array(parte.replace("\t", " ").split(" ", false))
		if w.size() > 1 and w.all(e_codice):
			out.append_array(w)
		else:
			out.append(parte)
	return out


## PWA: admMatch(list,q): nome (anche solo una parte) o codice (l'inizio dell'identificativo); maiuscole e minuscole non contano.
static func cerca(elenco: Array, cercato: String) -> Array:
	var t: Array = parole(elenco, cercato)
	if t.is_empty():
		return elenco
	return elenco.filter(func(p: Dictionary) -> bool:
		return t.any(func(s: String) -> bool: return str(p["id"]).to_lower().begins_with(s) or str(p["n"]).to_lower().contains(s)))


## PWA: admWon(id).
static func premiato(premi: Dictionary, id: String) -> bool:
	var g: Variant = premi.get(id)
	return g is Dictionary and (Js.vero(g.get("d")) or Js.vero(g.get("w")))
