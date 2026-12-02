extends Collaudo
## Le tabelle dei campionati (USA, leghe europee, EUCF, stelle) lette dal gioco hanno tanti elementi quanti ne ha scritti l'esportatore nel manifesto (dati/json/manifest.json), e qualche valore noto.


func area() -> String:
	return "campionati"


func _manifesto() -> Dictionary:
	var json: JSON = JSON.new()
	json.parse(FileAccess.get_file_as_string("res://dati/json/manifest.json"))
	return json.data


func test_conteggi_come_nel_manifesto() -> void:
	var m: Dictionary = _manifesto()["tabelle"]
	for nome in ["usa", "leghe", "europa", "stelle", "ovr"]:
		var t: Dictionary = Dati.tabella(nome)
		var voci: Dictionary = m[nome]["voci"]
		var male: Array[String] = []
		for k in voci:
			var v: Variant = t[k]
			var n: int = (v as Array).size() if v is Array else ((v as Dictionary).size() if v is Dictionary else 0)   # un numero solo: l'esportatore ne conta 0
			if n != int(voci[k]):
				male.append("%s: %d invece di %d" % [k, n, int(voci[k])])
		ok("«%s»: tutte le voci hanno gli elementi attesi" % nome, male.is_empty(), "; ".join(male))


func test_valori_noti() -> void:
	uguale("48 club USA", 48, (Dati.usa()["raw"] as Array).size())
	uguale("48 club USA Women", 48, (Dati.usa()["w_clubs"] as Array).size())
	uguale("123 giocatori internazionali veri", 123, Dati.stelle().size())
	uguale("la prima stella", "De Marrée", Dati.stelle()[0][0])
	uguale("nove leghe europee", 9, (Dati.leghe()["def"] as Dictionary).size())
	uguale("i posti EUCF dell'Italia", 3, int(Dati.europa()["slots"]["IT"]))
	uguale("le tre squadre UFA con forza di lega fissata", 3, (Dati.usa()["pow_fix"] as Dictionary).size())
	vicino("la forza fissata di Montréal Mephisto (decimale esatto)", 86.6, float(Dati.usa()["pow_fix"]["Montréal Mephisto"]))


func test_decodifica_copia_i_dati_dei_chiamanti() -> void:
	var stringhe: Array[String] = ["f:3ff8000000000000"]
	var ingresso: Dictionary = {"testi": stringhe, "numeri": [2.0]}
	var risultato: Dictionary = Dati.decodifica(ingresso)
	uguale("il marcatore binario si decodifica anche in un array tipizzato", 1.5, risultato["testi"][0])
	uguale("i numeri JSON comuni diventano interi", TYPE_INT, typeof(risultato["numeri"][0]))
	uguale("i contenitori e i valori originali restano leggibili", "f:3ff8000000000000", ingresso["testi"][0])
