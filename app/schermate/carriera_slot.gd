class_name SchermataCarrieraSlot
extends GuscioSchermata
## I tre slot della carriera (PWA: schermata «slots», renderCareers): continui una carriera, ne inizi una nuova in uno slot vuoto o elimini uno slot (con conferma). Provvisoria (tappa M6).

var _nota: Label


func _ready() -> void:
	costruisci("Carriera")
	_mostra()


func _mostra() -> void:
	svuota()
	_nota = TemaPixel.etichetta("", 17, TemaPixel.BAD)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(_nota)
	var elenco: Array = ArchivioCarriera.elenco()
	for i in ArchivioCarriera.SLOT:
		corpo.add_child(_riga(i + 1, elenco[i]))


func _riga(n: int, info: Dictionary) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(testi)
	testi.add_child(TemaPixel.etichetta("Slot %d" % n, 18, TemaPixel.MUTE))
	if info.is_empty():
		testi.add_child(TemaPixel.etichetta("Libero", 24, TemaPixel.INK))
		var nuova: Button = TemaPixel.pulsante("Nuova carriera", "go")
		nuova.pressed.connect(func() -> void:
			CarrieraApp.slot = n
			get_tree().change_scene_to_file("res://app/schermate/carriera_squadra.tscn"))
		r.add_child(nuova)
	elif info.has("errore"):
		testi.add_child(TemaPixel.etichetta("Salvataggio non leggibile", 22, TemaPixel.BAD))
		var e: Label = TemaPixel.etichetta(str(info["errore"]), 15, TemaPixel.MUTE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(e)
		r.add_child(_elimina(n))
	else:
		testi.add_child(TemaPixel.etichetta(str(info["team"]), 24, TemaPixel.INK))
		var quando: String = Time.get_datetime_string_from_unix_time(int(info["savedAt"]) / 1000).replace("T", " ") if int(info.get("savedAt", 0)) > 0 else ""
		testi.add_child(TemaPixel.etichetta("%s · stagione %d%s%s" % [Campionato.SERIES_NAME.get(info["sr"], ""), int(info["season"]), " · conclusa" if info.get("done", false) else " · giornata %d" % (int(info["round"]) + 1), (" · " + quando) if quando != "" else ""], 16, TemaPixel.MUTE))
		var cont: Button = TemaPixel.pulsante("Continua", "go")
		cont.pressed.connect(func() -> void: _apri(n))
		r.add_child(cont)
		r.add_child(_elimina(n))
	return p


func _elimina(n: int) -> Button:
	var b: Button = TemaPixel.pulsante("Elimina", "sec")
	b.pressed.connect(func() -> void:
		conferma("Eliminare lo slot %d?" % n, "La carriera e le sue copie di sicurezza saranno cancellate per sempre.", "Elimina", true, func() -> void:
			ArchivioCarriera.elimina(n)
			_mostra()))
	return b


func _apri(n: int) -> void:
	var r: Dictionary = CarrieraApp.apri(n)
	if not r["ok"]:
		_nota.text = str(r["errore"])
		return
	if str(r["avviso"]) != "":
		CarrieraApp.messaggio = str(r["avviso"])
	get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
