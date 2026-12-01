class_name SchermataUtEroi
extends GuscioSchermata
## «I tuoi eroi» dei Superpoteri (PWA: schermata «utHero», renderUtHero, 08-ut-superpoteri.js): tocca un eroe, poi il titolare a cui darlo; toccando un titolare con un eroe glielo togli; «Assegna da solo»
## mette i tre eroi di livello piu' alto, ognuno al titolare piu' adatto. Al massimo tre eroi in campo, uno per eroe.

var _sel: String = ""
var _msg: String = ""
var _auto: Button


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("hm")):
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("I tuoi eroi", "res://app/schermate/ut_real.tscn")
	_auto = TemaPixel.pulsante("Assegna da solo", "sec")
	_auto.name = "assegna"
	_auto.add_theme_font_size_override("font_size", 17)
	_auto.pressed.connect(func() -> void:
		EroiUt.ut_hero_auto(UtApp.ut, UtApp.rng())
		_sel = ""
		_msg = "Eroi assegnati: i più forti, ognuno al titolare più adatto."
		UtApp.salva()
		_mostra())
	in_testata(_auto)
	_mostra()


## PWA: renderUtHero.
func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	EroiUt.ut_hero_fix(ut)
	var col: Array = ut["col"]
	var hc: Dictionary = ut["hc"]
	var in_campo: int = col.filter(func(c: Dictionary) -> bool: return Js.vero(c.get("hk"))).size()
	_auto.disabled = (ut["sel"] as Array).size() < 7 or hc.is_empty()
	var info: Label = TemaPixel.etichetta("Eroi in campo: %d/%d · Trovati: %d/%d — %s" % [in_campo, Superpoteri.HERO_N, hc.size(), Superpoteri.HERO_K.size(), "ora tocca il titolare a cui darlo" if _sel != "" else "tocca un eroe che hai, poi il titolare a cui darlo"], 17, TemaPixel.INK)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(info)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 10)
	scorri.add_child(colonna)
	var largo: float = minf(820.0, get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") - 40.0)
	var riquadro: PanelContainer = PanelContainer.new()   # PWA: .qhero
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3, Vector2(12, 8))
	stile.shadow_color = Color.BLACK
	stile.shadow_size = 1
	stile.shadow_offset = Vector2(4, 4)
	riquadro.add_theme_stylebox_override("panel", stile)
	colonna.add_child(riquadro)
	var eroi: GridContainer = _griglia(clampi(int(largo / 232.0), 1, 3), 14, 5)
	riquadro.add_child(eroi)
	for k in Superpoteri.HERO_K:
		eroi.add_child(_scheda_eroe(str(k), int(hc.get(k, 0))))
	if (ut["sel"] as Array).size() < 7:
		colonna.add_child(TemaPixel.etichetta("Scegli prima i 7 titolari nella tua squadra.", 15, TemaPixel.MUTE))
	else:
		var titolari: GridContainer = _griglia(clampi(int(largo / 158.0), 2, 5), 8, 8)
		colonna.add_child(titolari)
		for i in (ut["sel"] as Array).size():
			titolari.add_child(_scheda_titolare(i, col[ut["sel"][i]]))
	if _msg != "":
		var m: Label = TemaPixel.etichetta(_msg, 15, TemaPixel.GOOD)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		colonna.add_child(m)


func _griglia(colonne: int, tra_colonne: int, tra_righe: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = colonne
	g.add_theme_constant_override("h_separation", tra_colonne)
	g.add_theme_constant_override("v_separation", tra_righe)
	return g


func _scheda(nome: String, interno: Container, fondo: String, bordo: Color, margine: Vector2) -> SchedaScelta:
	var s: SchedaScelta = SchedaScelta.new(interno, "", margine)
	s.name = nome
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	for stato in ["normal", "hover", "pressed", "disabled"]:
		s.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(fondo), bordo, 2))
	return s


## PWA: .qhe. L'icona, il nome con i pallini del livello e che cosa fa.
func _scheda_eroe(k: String, lv: int) -> SchedaScelta:
	var chi: Variant = null
	for c in UtApp.ut["col"]:
		if c.get("hk") == k:
			chi = c
			break
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var bordo: Color = Color("#3ddc97") if _sel == k else (TemaPixel.ACCENT if lv > 0 else Color("#3e597d"))
	var s: SchedaScelta = _scheda("eroe_" + k, riga, "#16364a" if _sel == k else ("#3c5677" if lv > 0 else "#233148"), bordo, Vector2(8, 5))
	riga.add_child(IconaEroe.new(k))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", -2)
	riga.add_child(testi)
	var h: Dictionary = Superpoteri.HERO[k]
	var nome: HBoxContainer = HBoxContainer.new()
	nome.add_theme_constant_override("separation", 6)
	testi.add_child(nome)
	var n: Label = TemaPixel.etichetta(str(h["n"]), 16, TemaPixel.INK)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.add_child(n)
	if lv > 0:
		nome.add_child(_pallini(lv))
	var sotto: String = ("In campo: " + str(chi["n"]) if chi != null else "Non in campo") if lv > 0 else "Non ancora trovato"
	for pezzo in [sotto, str(h["txt"])]:
		var t: Label = TemaPixel.etichetta(pezzo, 13, Color("#dde6f1"))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_theme_constant_override("line_spacing", -4)
		testi.add_child(t)
	for x in s.contenuto.find_children("*", "Control", true, false):
		(x as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lv == 0:
		s.disabled = true
		riga.modulate = Color(0.75, 0.75, 0.75, 0.45)
	s.pressed.connect(func() -> void:
		_sel = "" if _sel == k else k
		_msg = ""
		_mostra())
	return s


## PWA: heroLvDots. Cinque quadratini, pieni fino al livello.
func _pallini(lv: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 2)
	for i in Superpoteri.HERO_LV_MAX:
		var q: Panel = Panel.new()
		q.custom_minimum_size = Vector2(8, 8)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.ACCENT if i < lv else Color("#3e597d"), Color.BLACK, 1))
		r.add_child(q)
	return r


## PWA: .uhp. Un titolare: overall, nome, ruolo e l'icona del suo eroe.
func _scheda_titolare(i: int, c: Dictionary) -> SchedaScelta:
	var hk: Variant = c.get("hk")
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var s: SchedaScelta = _scheda("titolare_%d" % i, riga, "#3c5677" if Js.vero(hk) else "#233148", TemaPixel.ACCENT if Js.vero(hk) else Color("#3e597d"), Vector2(8, 5))
	var ovr: Label = TemaPixel.etichetta(str(int(c["ovr"])), 20, TemaPixel.ACCENT)
	ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(ovr)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", -4)
	riga.add_child(testi)
	var n: Label = TemaPixel.etichetta(str(c["n"]), 15, TemaPixel.INK)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.clip_text = true
	testi.add_child(n)
	testi.add_child(TemaPixel.etichetta(str(Overall.pos_of(c)), 12, TemaPixel.MUTE))
	var icona: IconaEroe = IconaEroe.new(str(hk) if Js.vero(hk) else "", Vector2(30, 24))
	riga.add_child(icona)
	for x in s.contenuto.find_children("*", "Control", true, false):
		(x as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.pressed.connect(func() -> void: _tocca(c))
	return s


## Il gestore del tocco su un titolare: gli si da' l'eroe scelto (anche togliendolo a un altro) o gli si toglie quello che ha.
func _tocca(c: Dictionary) -> void:
	var ut: Dictionary = UtApp.ut
	var col: Array = ut["col"]
	if _sel != "":
		var altri: int = col.filter(func(x: Dictionary) -> bool: return Js.vero(x.get("hk")) and not is_same(x, c) and x["hk"] != _sel).size()
		var ce_gia: bool = col.any(func(x: Dictionary) -> bool: return x.get("hk") == _sel)
		if not Js.vero(c.get("hk")) and not ce_gia and altri >= Superpoteri.HERO_N:
			_msg = "Hai già %d eroi in campo: togline uno toccando il titolare che lo ha." % Superpoteri.HERO_N
		else:
			for x in col:
				if x.get("hk") == _sel:
					x.erase("hk")
			c["hk"] = _sel
			_msg = "%s: ora è %s." % [Superpoteri.HERO[_sel]["n"], c["n"]]
			_sel = ""
	elif Js.vero(c.get("hk")):
		_msg = "%s tolto a %s." % [Superpoteri.HERO[c["hk"]]["n"], c["n"]]
		c.erase("hk")
	else:
		_msg = "Tocca prima un eroe nell’elenco."
	UtApp.salva()
	_mostra()
