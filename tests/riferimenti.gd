class_name Riferimenti
extends RefCounted
## Legge i riferimenti di parita' generati dalla PWA (tests/riferimenti/*.json, tools/parita/genera.js).
## Stesso formato dei dati: decimali come bit esatti, interi come int (la decodifica e' quella di Dati).


static func carica(nome: String) -> Variant:
	var testo: String = FileAccess.get_file_as_string("res://tests/riferimenti/%s.json" % nome)
	var json: JSON = JSON.new()
	if testo.is_empty() or json.parse(testo) != OK:
		push_error("Riferimento non leggibile: " + nome)
		return null
	return Dati.decodifica((json.data as Dictionary)["dati"])


static func da_bit(esadecimale: String) -> float:
	return Dati.da_bit(esadecimale)


## Uguaglianza «alla JavaScript»: 1 e 1.0 sono lo stesso numero (nel file dei riferimenti un decimale con valore intero e' scritto come intero),
## liste e dizionari si confrontano in profondita'. Per il resto stretta: tipi diversi (testo contro numero) sono diversi.
static func uguali(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b) or (is_nan(float(a)) and is_nan(float(b)))
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not uguali(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k in a:
			if not (b as Dictionary).has(k) or not uguali(a[k], b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


## Il primo campo diverso tra due strutture (con il percorso), "" se uguali. `ignora_radice`: chiavi della radice da non guardare. Un campo assente e uno null sono lo stesso; uno in piu' e' una differenza.
static func prima_differenza(a: Variant, b: Variant, ignora_radice: Array = [], percorso: String = "") -> String:
	if a is Dictionary and b is Dictionary:
		for k in b:
			if percorso == "" and ignora_radice.has(k):
				continue
			var d: String = prima_differenza(a.get(k), b[k], ignora_radice, percorso + "/" + str(k))
			if d != "":
				return d
		for k in a:
			if percorso == "" and ignora_radice.has(k):
				continue
			if not b.has(k) and a[k] != null:
				return "%s/%s in piu'" % [percorso, str(k)]
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: %d elementi invece di %d" % [percorso, a.size(), b.size()]
		for i in a.size():
			var d2: String = prima_differenza(a[i], b[i], ignora_radice, percorso + "[%d]" % i)
			if d2 != "":
				return d2
		return ""
	if not uguali(a, b):
		return "%s: %s invece di %s" % [percorso, str(a).left(100), str(b).left(100)]
	return ""
