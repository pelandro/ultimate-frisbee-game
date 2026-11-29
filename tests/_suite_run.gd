extends SceneTree
func _initialize() -> void:
	var r: Dictionary = Riferimenti.carica("suite_motore")
	for x in OS.get_environment("SUITE_PASSI").split(","):
		var i: int = int(x)
		var rif: Dictionary = r["passi"][i]
		var suite: SuiteMotore = SuiteMotore.new(int(r["n"]), int(r["seme"]))
		if rif["base"]:
			suite.esegui_passo(0)
		var righe: Array = suite.esegui_passo(i)
		suite.chiudi()
		var male: Array = []
		for j in maxi(righe.size(), rif["righe"].size()):
			if j >= righe.size() or j >= rif["righe"].size():
				male.append("riga %d mancante" % j)
				continue
			if str(righe[j]["val"]).begins_with("rinviato alla tappa") and righe[j]["name"] == rif["righe"][j]["name"]:
				print("   riga %d rinviata: %s" % [j, righe[j]["name"]])
				continue
			for k in ["name", "val", "ok", "note"]:
				if rif["tempo"] and (k == "val" or k == "note"):
					continue
				if not Riferimenti.uguali(righe[j][k], rif["righe"][j][k]):
					male.append("riga %d %s: «%s» invece di «%s»" % [j, k, str(righe[j][k]), str(rif["righe"][j][k])])
		print("PASSO %d %s: %s" % [i, rif["nome"], "OK" if male.is_empty() else "DIVERSO"])
		for m in male.slice(0, 6):
			print("   " + m)
	quit()
