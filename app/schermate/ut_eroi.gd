class_name SchermataUtEroi
extends GuscioSchermata
## «I tuoi eroi» dei Superpoteri (PWA: schermata «utHero», renderUtHero, 08-ut-superpoteri.js): tocca un eroe, poi il titolare a cui darlo; toccando un titolare con un eroe glielo togli; «Assegna da solo»
## mette i tre eroi di livello piu' alto, ognuno al titolare piu' adatto. Al massimo tre eroi in campo, uno per eroe. Provvisoria (tappa M6).

var _sel: String = ""
var _msg: String = ""


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("hm")):
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("I tuoi eroi", "res://app/schermate/ut_real.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	EroiUt.ut_hero_fix(ut)
	var col: Array = ut["col"]
	var hc: Dictionary = ut["hc"]
	var in_campo: int = col.filter(func(c: Dictionary) -> bool: return Js.vero(c.get("hk"))).size()
	var info: Label = TemaPixel.etichetta("Eroi in campo: %d/%d · Trovati: %d/%d — %s" % [in_campo, Superpoteri.HERO_N, hc.size(), Superpoteri.HERO_K.size(), "ora tocca il titolare a cui darlo" if _sel != "" else "tocca un eroe che hai, poi il titolare a cui darlo"], 16, TemaPixel.INK)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(info)
	var auto: Button = TemaPixel.pulsante("Assegna da solo", "sec")
	auto.disabled = (ut["sel"] as Array).size() < 7 or hc.is_empty()
	auto.pressed.connect(func() -> void:
		EroiUt.ut_hero_auto(ut, UtApp.rng())
		_sel = ""
		_msg = "Eroi assegnati: i più forti, ognuno al titolare più adatto."
		UtApp.salva()
		_mostra())
	corpo.add_child(auto)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 4)
	scorri.add_child(colonna)
	for k in Superpoteri.HERO_K:
		var lv: int = int(hc.get(k, 0))
		var chi: Variant = null
		for c in col:
			if c.get("hk") == k:
				chi = c
				break
		var h: Dictionary = Superpoteri.HERO[k]
		var testo: String = "%s%s\n%s · %s" % [h["n"], ("  " + "●".repeat(lv) + "○".repeat(Superpoteri.HERO_LV_MAX - lv)) if lv > 0 else "", ("In campo: " + str(chi["n"]) if chi != null else "Non in campo") if lv > 0 else "Non ancora trovato", h["txt"]]
		var b: Button = TemaPixel.pulsante(testo, "acceso" if _sel == k else "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = lv == 0
		b.pressed.connect(func() -> void:
			_sel = "" if _sel == k else k
			_msg = ""
			_mostra())
		colonna.add_child(b)
	colonna.add_child(TemaPixel.etichetta("Titolari", 18, TemaPixel.ACCENT))
	if (ut["sel"] as Array).size() < 7:
		colonna.add_child(TemaPixel.etichetta("Scegli prima i 7 titolari nella tua squadra.", 15, TemaPixel.MUTE))
	else:
		for i in ut["sel"]:
			var c: Dictionary = col[i]
			var hk: Variant = c.get("hk")
			var b2: Button = TemaPixel.pulsante("%d  %s · %s%s" % [int(c["ovr"]), str(c["n"]), Overall.POS_NAME[Overall.pos_of(c)], ("   ★ " + str(Superpoteri.HERO[hk]["n"])) if Js.vero(hk) else ""], "acceso" if Js.vero(hk) else "sec")
			b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b2.add_theme_font_size_override("font_size", 15)
			b2.pressed.connect(func() -> void: _tocca(c))
			colonna.add_child(b2)
	if _msg != "":
		var m: Label = TemaPixel.etichetta(_msg, 15, TemaPixel.GOOD)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		colonna.add_child(m)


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
