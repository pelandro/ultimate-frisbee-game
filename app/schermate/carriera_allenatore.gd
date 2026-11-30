class_name SchermataCarrieraAllenatore
extends GuscioSchermata
## «Il tuo allenatore» (PWA: schermata «coachsel», 50-schermate/12-allenatore-scelta.js): nome, cognome e volto tra dodici, con «Personaggio casuale». Per una carriera nuova c'e' anche la difficolta' (quattro scelte,
## una volta sola); la stessa schermata serve per cambiare nome o volto dopo (dalla schermata principale). Provvisoria (tappa M6).
## La bozza della carriera nuova passa da `bozza` (squadra, subentro, slot): la carriera nasce solo con «Inizia la carriera».

## {mode: «new» o «edit», team, relief, n, s, lk, diff}. Vuota = si torna alla scelta della squadra.
static var bozza: Dictionary = {}

var _n: LineEdit
var _s: LineEdit
var _anteprima: Control
var _facce: HFlowContainer
var _nome_coach: Label
var _diff_box: VBoxContainer
var _msg: Label


static func apri_nuova(squadra: String, subentro: bool) -> Dictionary:
	var r: Dictionary = Allenatore.random(func() -> float: return UtApp.rng().prossimo())
	bozza = {"mode": "new", "team": squadra, "relief": subentro, "n": r["n"], "s": r["s"], "lk": r["lk"], "diff": "easy"}
	return bozza


static func apri_modifica(sv: StatoCarriera) -> void:
	var c: Dictionary = sv.d["coach"]
	bozza = {"mode": "edit", "n": c["n"], "s": c["s"], "lk": (c["lk"] as Dictionary).duplicate()}


func _ready() -> void:
	if bozza.is_empty():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_squadra.tscn" if not CarrieraApp.attiva() else "res://app/schermate/carriera_home.tscn")
		return
	var nuova: bool = bozza["mode"] == "new"
	ContestoTesti.dichiara(self, Mondo.club_donne(str(bozza["team"])) if nuova else Mondo.donne_ora(CarrieraApp.sv))
	costruisci("Il tuo allenatore", "res://app/schermate/carriera_squadra.tscn" if nuova else "res://app/schermate/carriera_home.tscn")
	var perche: String
	if nuova:
		perche = ("%s ti ha scelto come nuovo allenatore. Come ti chiami?" % bozza["team"]) if bozza["relief"] else ("Stai per allenare %s. Come ti chiami e che faccia hai?" % bozza["team"])
	else:
		perche = "Cambia nome o volto quando vuoi: compari nella schermata Partita, nelle notizie e nella Hall of Fame."
	var w: Label = TemaPixel.etichetta(perche, 16, TemaPixel.MUTE)
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(w)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	col.add_child(riga)
	var anteprima_col: VBoxContainer = VBoxContainer.new()
	_anteprima = Control.new()
	_anteprima.custom_minimum_size = Vector2(96, 96)
	anteprima_col.add_child(_anteprima)
	_nome_coach = TemaPixel.etichetta("", 15, TemaPixel.ACCENT)
	anteprima_col.add_child(_nome_coach)
	riga.add_child(anteprima_col)
	var campi: VBoxContainer = VBoxContainer.new()
	campi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campi.add_theme_constant_override("separation", 6)
	riga.add_child(campi)
	_n = LineEdit.new()
	_n.max_length = Allenatore.COACH_N
	_n.placeholder_text = "Nome"
	_n.custom_minimum_size = Vector2(0, 44)
	_n.text = bozza["n"]
	_n.text_changed.connect(func(t: String) -> void:
		bozza["n"] = t
		_aggiorna_nome())
	campi.add_child(_n)
	_s = LineEdit.new()
	_s.max_length = Allenatore.COACH_S
	_s.placeholder_text = "Cognome"
	_s.custom_minimum_size = Vector2(0, 44)
	_s.text = bozza["s"]
	_s.text_changed.connect(func(t: String) -> void:
		bozza["s"] = t
		_aggiorna_nome())
	campi.add_child(_s)
	var casuale: Button = TemaPixel.pulsante("Personaggio casuale", "sec")
	casuale.pressed.connect(func() -> void:
		var r: Dictionary = Allenatore.random(func() -> float: return UtApp.rng().prossimo())
		bozza["n"] = r["n"]
		bozza["s"] = r["s"]
		bozza["lk"] = r["lk"]
		_n.text = r["n"]
		_s.text = r["s"]
		_disegna())
	campi.add_child(casuale)
	_facce = HFlowContainer.new()
	_facce.add_theme_constant_override("h_separation", 4)
	_facce.add_theme_constant_override("v_separation", 4)
	col.add_child(_facce)
	if nuova:
		col.add_child(TemaPixel.etichetta("Difficoltà", 18, TemaPixel.ACCENT))
		_diff_box = VBoxContainer.new()
		col.add_child(_diff_box)
	_msg = TemaPixel.etichetta("", 15, TemaPixel.BAD)
	col.add_child(_msg)
	var vai: Button = TemaPixel.pulsante("Inizia la carriera" if nuova else "Salva", "go")
	vai.pressed.connect(_conferma)
	corpo.add_child(vai)
	_disegna()


func _aggiorna_nome() -> void:
	_nome_coach.text = "Coach " + ("%s %s" % [bozza["n"], bozza["s"]]).strip_edges()


## PWA: coPaint() e coDiffPaint(). L'anteprima, la griglia dei volti (quello scelto in evidenza) e la difficolta' con la sua spiegazione.
func _disegna() -> void:
	for c in _anteprima.get_children():
		c.queue_free()
	var p: TextureRect = Ritratti.controllo({"look": bozza["lk"]}, 84)
	p.custom_minimum_size = Vector2(96, 96)
	_anteprima.add_child(p)
	_aggiorna_nome()
	for c in _facce.get_children():
		c.queue_free()
	var sel: int = Allenatore.faccia(bozza["lk"])
	var facce: Array = Allenatore.facce()
	for i in facce.size():
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(58, 58)
		b.toggle_mode = true
		b.button_pressed = i == sel
		b.tooltip_text = "Volto %d" % (i + 1)
		var t: TextureRect = Ritratti.controllo({"look": facce[i]}, 46)
		t.custom_minimum_size = Vector2(46, 46)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cc: CenterContainer = CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(t)
		b.add_child(cc)
		b.pressed.connect(func() -> void:
			bozza["lk"] = (facce[i] as Dictionary).duplicate()
			_disegna())
		_facce.add_child(b)
	if _diff_box != null:
		for c in _diff_box.get_children():
			c.queue_free()
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 6)
		for k in Forza.CAR_DIFF_ORDINE:
			var bd: Button = TemaPixel.pulsante(str(Forza.CAR_DIFF[k]["name"]), "acceso" if bozza["diff"] == k else "sec")
			bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bd.pressed.connect(func() -> void:
				bozza["diff"] = k
				_disegna())
			riga.add_child(bd)
		_diff_box.add_child(riga)
		var nota: Label = TemaPixel.etichetta(str(Forza.CAR_DIFF[bozza["diff"]]["txt"]) + " Non potrai cambiarla durante la carriera.", 15, TemaPixel.MUTE)
		nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_diff_box.add_child(nota)


## PWA: il gestore di «coGo».
func _conferma() -> void:
	var c: Dictionary = Allenatore.norm({"n": bozza["n"], "s": bozza["s"], "lk": bozza["lk"]}, func() -> float: return UtApp.rng().prossimo())
	var b: Dictionary = bozza
	bozza = {}
	if b["mode"] == "new":
		CarrieraApp.nuova(str(b["team"]), CarrieraApp.slot, c, str(b["diff"]), bool(b["relief"]))
		get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
		return
	CarrieraApp.sv.d["coach"] = c
	CarrieraApp.salva()
	get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
