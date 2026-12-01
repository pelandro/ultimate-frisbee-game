extends SceneTree
## Raccoglie le scritte delle schermate che in una lingua restano in italiano: apre le schermate (anche con una carriera avviata) e passa ogni etichetta e pulsante dal traduttore.
## Uso: godot --headless --path . --script res://tools/lingua/mancanti.gd [-- --lingua=en] [--tutte-le-lingue]. Scrive le scritte mancanti, una per riga (a capo come \n).

var _viste: Dictionary = {}


func _initialize() -> void:
	ReteApp.collegata = true
	var lingua: String = "en"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lingua="):
			lingua = a.trim_prefix("--lingua=")
	await process_frame   # gli autoload (che rimettono la lingua salvata) partono dopo questo punto
	ServizioLingua.applica(lingua)
	ArchivioCarriera.cartella = "user://prova_lingue/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var schermate: Array = DirAccess.get_files_at("res://app/schermate")
	schermate = Array(schermate).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	schermate.append("../main.tscn")
	for f in schermate:
		if not CarrieraApp.attiva():
			CarrieraApp.apri(1)
		var s: Node = (load("res://app/schermate/%s" % f) as PackedScene).instantiate()
		root.add_child(s)
		for i in 3:
			await process_frame
		_raccogli(s)
		s.queue_free()
		await process_frame
	var righe: Array = _viste.keys()
	for r in righe:
		print("MANCA\t%s" % str(r).c_escape())
	print("totale %d" % righe.size())
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit(0)


func _raccogli(n: Node) -> void:
	var testi: Array = []
	if n is Label or n is Button:
		if n.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED:
			testi.append(n.get("text"))
	if n is LineEdit:
		testi.append((n as LineEdit).placeholder_text)
	if n is Control and (n as Control).tooltip_text != "":
		testi.append((n as Control).tooltip_text)
	for t in testi:
		for riga in str(t).split("\n"):
			if _italiano(riga) and Traduttore.tr_testo(riga) == riga and Traduttore.tr_testo(str(t)) == str(t):
				_viste[riga] = true
	for c in n.get_children():
		_raccogli(c)


## Una scritta da tradurre: ha una parola di almeno tre lettere minuscole (i nomi propri tutti con la maiuscola si saltano a occhio).
func _italiano(s: String) -> bool:
	return RegEx.create_from_string("(^|[^A-Za-z])[a-zàèéìòù]{3,}|^[A-ZÀ-Ý][a-zàèéìòù]{3,}$").search(s) != null
