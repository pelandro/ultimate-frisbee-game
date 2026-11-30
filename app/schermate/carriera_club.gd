class_name SchermataCarrieraClub
extends GuscioSchermata
## Il club (PWA: schermata «club», renderClub in 50-schermate/04-club.js e 13-staff.js): le tre strutture da migliorare (Centro sportivo, Vivaio, Tribune) e lo staff tecnico (preparatore,
## fisioterapista, analista) con i candidati da assumere. Provvisoria (tappa M6): mancano la sfida della dirigenza, i conti del club e i dettagli del registro.

var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Club", "res://app/schermate/carriera_home.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	corpo.add_child(TemaPixel.etichetta("Crediti: %d%s" % [sv.cash, "  ·  " + _nota if _nota != "" else ""], 18, TemaPixel.ACCENT))
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	col.add_child(TemaPixel.etichetta("Strutture", 22, TemaPixel.INK))
	for k in Economia.FAC:
		col.add_child(_struttura(sv, k))
	col.add_child(TemaPixel.etichetta("Staff tecnico", 22, TemaPixel.INK))
	for k in Staff.STAFF_ORDINE:
		col.add_child(_ruolo(sv, k))


func _struttura(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var lv: int = sv.fac_lv(k)
	t.add_child(TemaPixel.etichetta("%s · livello %d/%d" % [Economia.FAC[k][0], lv, Economia.FAC_MAX], 19, TemaPixel.INK))
	var d: Label = TemaPixel.etichetta(str(Economia.FAC[k][1]), 15, TemaPixel.MUTE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(d)
	var costo: int = Economia.fac_cost(sv, k)
	var b: Button = TemaPixel.pulsante("Migliora · %d" % costo if costo > 0 else "Al massimo", "go" if costo > 0 else "sec")
	b.disabled = costo == 0 or sv.cash < costo
	b.pressed.connect(func() -> void:
		if Economia.buy_fac(sv, k):
			_nota = "%s al livello %d." % [Economia.FAC[k][0], sv.fac_lv(k)]
			CarrieraApp.salva()
		_mostra())
	r.add_child(b)
	return p


func _ruolo(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var s: Variant = Staff.person(sv, k)
	t.add_child(TemaPixel.etichetta(str(Staff.STAFF[k]["n"]), 19, TemaPixel.INK))
	if s != null and sv.staff_lv(k) >= 1:
		var tr: String = ", " + str(Staff.STAFF_TR[s["tr"]]["n"]).to_lower() if str(s.get("tr", "")) != "" else ""
		t.add_child(TemaPixel.etichetta("%s · livello %d · %d anni%s · stipendio %d a stagione" % [s["n"], sv.staff_lv(k), int(s["a"]), tr, Staff.annual(sv, k)], 15, TemaPixel.MUTE))
	else:
		var d: Label = TemaPixel.etichetta("Vacante · " + str(Staff.STAFF[k]["d"]), 15, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_child(d)
	var b: Button = TemaPixel.pulsante("Cambia" if s != null else "Assumi", "sec" if s != null else "go")
	b.pressed.connect(func() -> void: _candidati(sv, k))
	r.add_child(b)
	return p


func _candidati(sv: StatoCarriera, k: String) -> void:
	var col: VBoxContainer = finestra("%s: candidati" % Staff.STAFF[k]["n"], "Uno per livello: più è alto, più rende e più costa (stipendio a stagione e firma).", 640.0)
	var lista: Array = Staff.cands(sv, k)
	for i in lista.size():
		var c: Dictionary = lista[i]
		var costo: int = Staff.hire_cost(sv, k, int(c["lv"]))
		var tr: String = " · " + str(Staff.STAFF_TR[c["tr"]]["n"]) if str(c.get("tr", "")) != "" else ""
		var b: Button = TemaPixel.pulsante("%s · livello %d · %d anni%s\n firma %d, stipendio %d a stagione" % [c["n"], int(c["lv"]), int(c["a"]), tr, costo, Staff.annual(sv, k, int(c["lv"]))], "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = sv.cash < costo
		b.pressed.connect(func() -> void:
			_nota = Staff.hire(sv, k, i)
			CarrieraApp.salva()
			chiudi_finestra()
			_mostra())
		col.add_child(b)
	var r: HBoxContainer = HBoxContainer.new()
	var nuovi: Button = TemaPixel.pulsante("Altri candidati · %d" % Staff.STAFF_RENEW, "sec")
	nuovi.disabled = sv.cash < Staff.STAFF_RENEW
	nuovi.pressed.connect(func() -> void:
		Staff.renew(sv, k)
		CarrieraApp.salva()
		_candidati(sv, k))
	r.add_child(nuovi)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(chiudi_finestra)
	r.add_child(chiudi)
	col.add_child(r)
