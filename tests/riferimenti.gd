class_name Riferimenti
extends RefCounted
## Legge i riferimenti di parita' generati dalla PWA (tests/riferimenti/*.json, tools/parita/genera.js).
## I decimali arrivano come «f:<bit esadecimali>» perche' il lettore JSON di Godot sbaglia l'ultimo bit in circa un caso su cinque:
## qui si ricostruiscono esatti. Gli interi diventano int (il lettore JSON li darebbe come float).


static func carica(nome: String) -> Variant:
	var testo: String = FileAccess.get_file_as_string("res://tests/riferimenti/%s.json" % nome)
	var json: JSON = JSON.new()
	if testo.is_empty() or json.parse(testo) != OK:
		push_error("Riferimento non leggibile: " + nome)
		return null
	return decodifica((json.data as Dictionary)["dati"])


static func decodifica(x: Variant) -> Variant:
	if x is String and (x as String).begins_with("f:"):
		return da_bit(x.substr(2))
	if x is float:
		return int(x)   # solo gli interi restano numeri nel file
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
