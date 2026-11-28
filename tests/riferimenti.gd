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
