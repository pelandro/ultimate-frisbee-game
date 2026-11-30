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
	var scorri: ScrollContainer = ScrollContainer.new()   # con le righe a capo (altre lingue) l'elenco puo' superare lo schermo
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(lista)
	var elenco: Array = ArchivioCarriera.elenco()
	for i in ArchivioCarriera.SLOT:
		lista.add_child(_riga(i + 1, elenco[i]))


func _riga(n: int, info: Dictionary) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	# a capo quando le scritte (in altre lingue) non ci stanno in una riga
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 6)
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
		r.add_child(_elimina(n, "questa squadra"))
	else:
		testi.add_child(StemmaClub.accanto(str(info["team"]), 30, TemaPixel.etichetta(str(info["team"]), 24, TemaPixel.INK)))
		var quando: String = Time.get_datetime_string_from_unix_time(int(info["savedAt"]) / 1000).replace("T", " ") if int(info.get("savedAt", 0)) > 0 else ""
		testi.add_child(TemaPixel.etichetta("%s · stagione %d%s%s" % [Campionato.SERIES_NAME.get(info["sr"], ""), int(info["season"]), " · conclusa" if info.get("done", false) else " · giornata %d" % (int(info["round"]) + 1), (" · " + quando) if quando != "" else ""], 16, TemaPixel.MUTE))
		var cont: Button = TemaPixel.pulsante("Continua", "go")
		cont.pressed.connect(func() -> void: _apri(n))
		r.add_child(cont)
		var altra: Button = TemaPixel.pulsante("Nuova carriera", "sec")
		altra.name = "sostituisci_%d" % n
		altra.pressed.connect(func() -> void:   # PWA: la carriera di prima resta finche' la nuova non e' iniziata e salvata
			conferma("Sostituire la carriera nello slot %d?" % n, "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void:
				CarrieraApp.slot = n
				get_tree().change_scene_to_file("res://app/schermate/carriera_squadra.tscn")))
		r.add_child(altra)
		r.add_child(_elimina(n, str(info["team"])))
	return p


## PWA: deleteCareerSlot(k) e la sua conferma (33-elimina-carriera.js).
func _elimina(n: int, squadra: String) -> Button:
	var b: Button = TemaPixel.pulsante("Elimina carriera", "sec")
	b.name = "elimina_%d" % n
	b.pressed.connect(func() -> void:
		conferma("Eliminare la carriera nello slot %d?" % n, "La carriera di %s e la sua copia precedente verranno eliminate definitivamente." % squadra, "Elimina carriera", true, func() -> void:
			ArchivioCarriera.elimina(n)
			if CarrieraApp.slot == n:
				CarrieraApp.chiudi()   # la carriera in memoria non deve tornare al prossimo salvataggio
			_mostra()
			_nota.add_theme_color_override("font_color", TemaPixel.ACCENT)
			_nota.text = "Carriera eliminata."))
	return b


func _apri(n: int) -> void:
	var r: Dictionary = CarrieraApp.apri(n)
	if not r["ok"]:
		_nota.text = str(r["errore"])
		return
	if str(r["avviso"]) != "":
		CarrieraApp.messaggio = str(r["avviso"])
	get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
