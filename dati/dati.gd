class_name Dati
extends RefCounted
## Accesso in sola lettura ai dati del gioco (dati/json/), esportati dalla PWA da tools/dati/esporta-dati-pwa.js.
## Livello «dati»: lo possono leggere motore e dominio. Ogni tabella si carica una volta sola.
## I decimali arrivano come «f:<bit esadecimali>» (il lettore JSON di Godot sbaglia l'ultimo bit in un caso su cinque) e qui si ricostruiscono esatti;
## gli interi diventano int. Attenzione: un dato intero diviso per un intero da' una divisione intera (docs/GUIDA-PORTING.md, regola 1).

static var _cache: Dictionary = {}


## La tabella dati/json/<nome>.json (la parte «dati»), decodificata.
static func tabella(nome: String) -> Dictionary:
	if not _cache.has(nome):
		var testo: String = FileAccess.get_file_as_string("res://dati/json/%s.json" % nome)
		var json: JSON = JSON.new()
		if testo.is_empty() or json.parse(testo) != OK:
			push_error("Dati: tabella non leggibile: " + nome)
			return {}
		_cache[nome] = decodifica((json.data as Dictionary)["dati"])
	return _cache[nome]


## Nomi, colori e aspetti per generare i giocatori (NAME_POOL, HAIR_COLORS, SKIN_TONES, LOOKS della PWA).
static func generazione() -> Dictionary:
	return tabella("generazione")


## Campionato italiano: serie (club per serie), team (serie, rank, power), real (rose vere, gia' unite alla revisione Overall 2026).
static func italia() -> Dictionary:
	return tabella("italia")


static func decodifica(x: Variant) -> Variant:
	if x is String and (x as String).begins_with("f:"):
		return da_bit(x.substr(2))
	if x is float:
		return int(x)   # nei file restano numeri solo gli interi
	if x is Array:
		var a: Array = []
		for v in x:
			a.append(decodifica(v))
		return a
	if x is Dictionary:
		var d: Dictionary = {}
		for k in x:
			d[k] = decodifica(x[k])
		return d
	return x


static func da_bit(esadecimale: String) -> float:
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	for i in 8:
		b[7 - i] = esadecimale.substr(i * 2, 2).hex_to_int()
	return b.decode_double(0)
