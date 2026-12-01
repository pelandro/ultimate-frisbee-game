extends Collaudo
## L'audio: i file resi dalla PWA (assets/audio/manifest.json) ci sono tutti e le scelte del servizio (ScelteAudio) portano a file che esistono; le musiche a ciclo
## durano esattamente 8 battute. Non suona niente (nessun dispositivo audio): la parte che suona e' ServizioAudio.


func area() -> String:
	return "app"


func _manifest() -> Dictionary:
	var json: JSON = JSON.new()
	json.parse(FileAccess.get_file_as_string("res://assets/audio/manifest.json"))
	return json.data


func test_file_del_manifest() -> void:
	var m: Dictionary = _manifest()
	var mancanti: Array[String] = []
	for nome in m["file"]:
		if not FileAccess.file_exists("res://assets/audio/%s.ogg" % nome):
			mancanti.append(nome)
		elif not FileAccess.file_exists("res://assets/audio/%s.ogg.import" % nome):
			mancanti.append(nome + " (senza .import)")
	ok("%d file audio del manifest presenti e importati" % m["file"].size(), mancanti.is_empty() and m["file"].size() > 90, ", ".join(mancanti.slice(0, 4)))


func test_cicli_di_otto_battute() -> void:
	var m: Dictionary = _manifest()
	for nome in ["musica_home", "musica_partita", "tifo_giro_2", "tifo_giro_5"]:
		var atteso: float = float(m["giro"]["home" if nome == "musica_home" else "partita"]["len"])
		vicino("durata del ciclo %s" % nome, atteso, float(m["file"][nome]["durata"]), 0.001)


func test_scelte() -> void:
	var m: Dictionary = _manifest()["file"]
	var chiavi: Array = []
	for d in [0.0, 3.0, 10.0, 17.0, 25.0, 40.0, 100.0]:
		for alto in [false, true]:
			chiavi.append(ScelteAudio.effetto("throw", d, alto))
	for t in ["pull", "catch", "block", "slap", "drop", "dive", "warn", "ui", "whistle", "goal"]:
		chiavi.append(ScelteAudio.effetto(t))
	for t in [[1, null], [2, null]]:
		chiavi.append(ScelteAudio.effetto("tick", t[0]))
	for q in [1.0, 0.7, 0.4, 0.1, 0.0]:
		chiavi.append(ScelteAudio.effetto("timing", q))
	chiavi.append(ScelteAudio.effetto("poof", true))
	chiavi.append(ScelteAudio.effetto("poof", false))
	for tipo in ["gioia", "delusione", "applauso"]:
		for p in [0.05, 0.3, 0.5, 0.9, 1.4]:
			for v in ["a", "b"]:
				chiavi.append(ScelteAudio.pubblico(tipo, p, v))
	for lv in range(2, 6):
		for tipo in ["goal", "turn", "crowd", "catch", "block"]:
			for mia in [true, false]:
				var n: String = ScelteAudio.evento_tifo(tipo, mia, lv)
				if n != "" and (tipo != "turn" or mia or lv >= 3):
					chiavi.append(n)
		chiavi.append("tifo_giro_%d" % lv)
		chiavi.append("tifo_applauso_%d" % lv)
	var mancanti: Array[String] = []
	for k in chiavi:
		if not m.has(k):
			mancanti.append(str(k))
	ok("%d scelte del servizio audio portano a un file che esiste" % chiavi.size(), mancanti.is_empty(), ", ".join(mancanti.slice(0, 5)))
	uguale("lancio corto, basso", "sfx_lancio_basso_0", ScelteAudio.effetto("throw", 2.0, false))
	uguale("lancio lungo, alto", "sfx_lancio_alto_3", ScelteAudio.effetto("throw", 60.0, true))
	uguale("tempismo verde", "sfx_tempismo_verde", ScelteAudio.effetto("timing", 1))
	uguale("tempismo giallo", "sfx_tempismo_giallo", ScelteAudio.effetto("timing", 0.4))
	uguale("tempismo rosso", "sfx_tempismo_rosso", ScelteAudio.effetto("timing", 0))
	uguale("tick dello stall", "sfx_tick_2", ScelteAudio.effetto("tick", 2))
	uguale("nessun suono per un nome sconosciuto", "", ScelteAudio.effetto("inesistente"))
	uguale("gioia di potenza 0,6 -> fascia 0,66", "pubblico_gioia_066_a", ScelteAudio.pubblico("gioia", 0.6, "a"))
	uguale("niente tifo sotto il livello 2", "", ScelteAudio.evento_tifo("goal", true, 1))
