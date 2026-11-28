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
