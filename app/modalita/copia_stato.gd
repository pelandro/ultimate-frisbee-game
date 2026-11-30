class_name CopiaStato
extends RefCounted
## Una copia completa di una parte dello stato della partita (structuredClone di JavaScript): dizionari, liste e giocatori si copiano e i riferimenti
## incrociati (chi ha il disco, il marcatore, chi marca chi) puntano alle copie. Serve ai Primi passi, che provano i comandi senza toccare la partita.

var _oggetti: Dictionary = {}   # id dell'originale -> copia
var _contenitori: Array = []    # [originale, copia]: i dizionari si confrontano per contenuto, quindi non possono fare da chiave


func copia(v: Variant) -> Variant:
	if v is GiocatoreSim:
		return _giocatore(v)
	if not (v is Dictionary or v is Array):
		return v   # numeri, testi, vettori, Callable e gli altri oggetti restano gli stessi
	for coppia in _contenitori:
		if is_same(coppia[0], v):
			return coppia[1]
	if v is Array:
		var a: Array = (v as Array).duplicate()   # conserva il tipo delle liste tipizzate
		_contenitori.append([v, a])
		for i in a.size():
			a[i] = copia(a[i])
		return a
	var d: Dictionary = {}
	_contenitori.append([v, d])
	for k in v:
		d[copia(k)] = copia(v[k])
	return d


func _giocatore(p: GiocatoreSim) -> GiocatoreSim:
	var id: int = p.get_instance_id()
	if _oggetti.has(id):
		return _oggetti[id]
	var c: GiocatoreSim = GiocatoreSim.new()
	_oggetti[id] = c
	for nome in campi(p):
		c.set(nome, copia(p.get(nome)))
	return c


## I nomi delle variabili dichiarate nello script di un oggetto.
static func campi(o: Object) -> Array[String]:
	var out: Array[String] = []
	for pr in o.get_property_list():
		if (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			out.append(str(pr["name"]))
	return out


## Scioglie i riferimenti tra i giocatori copiati (si tengono a vicenda: senza, resterebbero in memoria) e dimentica la copia.
func sciogli() -> void:
	for c in _oggetti.values():
		for nome in campi(c):
			if c.get(nome) is GiocatoreSim:
				c.set(nome, null)
	_oggetti = {}
	_contenitori = []
