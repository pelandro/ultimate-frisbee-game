class_name SchermataCarrieraSlot
extends GuscioSchermata
## I tre slot della carriera (PWA: schermata «slots», renderCareers): continui una carriera, ne inizi una nuova in uno slot vuoto o elimini uno slot (con conferma). Provvisoria (tappa M6).

var _nota: Label


func _ready() -> void:
	costruisci("Carriera")
	_mostra()


func _mostra() -> void:
	svuota()
	var scorri: ScrollContainer = ScrollContainer.new()   # con le righe a capo (altre lingue) le schede possono superare lo schermo
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL   # le tre schede stanno al centro dell'altezza che resta
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var intro: Label = TemaPixel.etichetta("Tre carriere separate sullo stesso dispositivo. Continua quella che vuoi o iniziane una nuova in uno slot: le altre restano come sono. Si salvano da sole.", 18, TemaPixel.MUTE)
	intro.add_theme_constant_override("line_spacing", -4)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(intro)
	col.move_child(intro, 0)
	_nota = TemaPixel.etichetta("", 17, TemaPixel.BAD)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_nota)
	var tre: GridContainer = GridContainer.new()
	tre.columns = clampi(int(get_viewport_rect().size.x / 260.0), 1, 3)
	tre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tre.add_theme_constant_override("h_separation", 8)
	tre.add_theme_constant_override("v_separation", 8)
	col.add_child(tre)
	var elenco: Array = ArchivioCarriera.elenco()
	for i in ArchivioCarriera.SLOT:
		tre.add_child(_scheda(i + 1, elenco[i]))


## PWA: renderCareers(). Una scheda per slot (.ccard.csl).
func _scheda(n: int, info: Dictionary) -> Control:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#304564"), TemaPixel.BORDO, 2, Vector2(10, 8)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER   # il contenuto sta al centro della scheda alta
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var numero: Label = TemaPixel.etichetta("Slot %d" % n, 16, TemaPixel.INTESTAZIONE, true)
	numero.uppercase = true
	col.add_child(numero)
	var tasti: VBoxContainer = VBoxContainer.new()   # i tasti sono larghi quanto la scheda: facili da toccare
	tasti.add_theme_constant_override("separation", 8)
	var secondari: HBoxContainer = HBoxContainer.new()
	secondari.add_theme_constant_override("separation", 8)
	if info.is_empty():
		var vuoto: Label = TemaPixel.etichetta("Vuoto", 32, TemaPixel.MUTE)
		vuoto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vuoto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col.add_child(vuoto)
		var nuova: Button = TemaPixel.pulsante("Nuova carriera", "sec")
		nuova.add_theme_font_size_override("font_size", 22)
		nuova.custom_minimum_size.y = 48
		nuova.pressed.connect(func() -> void: _nuova(n))
		tasti.add_child(nuova)
	elif info.has("errore"):
		col.add_child(TemaPixel.etichetta("Salvataggio non leggibile", 24, TemaPixel.BAD))
		var e: Label = TemaPixel.etichetta(str(info["errore"]), 17, TemaPixel.MUTE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(e)
		tasti.add_child(_elimina(n, "questa squadra"))
	else:
		var nome: Label = TemaPixel.etichetta(str(info["team"]), 24)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(StemmaClub.accanto(str(info["team"]), 36, nome))
		var stato: Label = TemaPixel.etichetta("%s · stagione %d%s" % [Campionato.SERIES_NAME.get(info["sr"], ""), int(info["season"]), " · conclusa" if info.get("done", false) else " · giornata %d" % (int(info["round"]) + 1)], 17, TemaPixel.INK)
		stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(stato)
		if int(info.get("savedAt", 0)) > 0:
			var quando: String = Time.get_date_string_from_unix_time(int(info["savedAt"]) / 1000)
			var s: Label = TemaPixel.etichetta("Ultimo salvataggio: %s/%s/%s" % [quando.substr(8, 2), quando.substr(5, 2), quando.substr(0, 4)], 14, TemaPixel.MUTE)
			s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(s)
		var spazio: Control = Control.new()   # spinge i tasti in fondo alla scheda
		spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(spazio)
		var cont: Button = TemaPixel.pulsante("Continua", "go")
		cont.add_theme_font_size_override("font_size", 22)
		cont.custom_minimum_size.y = 44
		cont.pressed.connect(func() -> void: _apri(n))
		tasti.add_child(cont)
		var altra: Button = TemaPixel.pulsante("Nuova carriera", "sec")
		altra.name = "sostituisci_%d" % n
		altra.pressed.connect(func() -> void:   # PWA: la carriera di prima resta finche' la nuova non e' iniziata e salvata
			conferma("Sostituire la carriera nello slot %d?" % n, "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void: _nuova(n)))
		secondari.add_child(altra)
		secondari.add_child(_elimina(n, str(info["team"])))
	if secondari.get_child_count() > 0:
		for b in secondari.get_children():
			(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(b as Button).add_theme_font_size_override("font_size", 16)
		tasti.add_child(secondari)
	col.add_child(tasti)
	return p


func _nuova(n: int) -> void:
	CarrieraApp.slot = n
	SchermataCarrieraSquadra.ripresa = {}
	get_tree().change_scene_to_file("res://app/schermate/carriera_squadra.tscn")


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
