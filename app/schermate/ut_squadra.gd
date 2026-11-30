class_name SchermataUtSquadra
extends GuscioSchermata
## La tua squadra di Ultimate Team (PWA: schermata «utTeam», renderTeamUT): le carte dalla piu' forte, i 7 titolari (tocca per metterli o toglierli), i potenziamenti specializzati e gli scarti per recuperare gettoni.
## Tre modalita': Titolari, Potenzia e Scarta. «Auto» rimette i migliori 7. Provvisoria (tappa M6).

var _modo: String = "sel"
var _su: int = -1
var _msg: String = ""


func _ready() -> void:
	if not UtApp.caricata():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("La tua squadra", "res://app/schermate/ut_computer.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	var col: Array = ut["col"]
	var barra: HBoxContainer = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	for m in [["sel", "Titolari"], ["up", "Potenzia" + (" (da 1100 punti)" if UltimateTeam.up_lock(ut) else "")], ["del", "Scarta"]]:
		var b: Button = TemaPixel.pulsante(str(m[1]), "acceso" if _modo == m[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_msg = ""
			if m[0] == "up" and UltimateTeam.up_lock(ut):
				_msg = "i potenziamenti si sbloccano quando arrivi a 1100 punti: fino ad allora usa i gettoni per i pacchetti"
			else:
				_modo = m[0]
			_su = -1
			_mostra())
		barra.add_child(b)
	var auto: Button = TemaPixel.pulsante("Auto", "sec")
	auto.pressed.connect(func() -> void:
		ut["manual"] = false
		UltimateTeam.auto(ut)
		UtApp.salva()
		_mostra())
	barra.add_child(auto)
	corpo.add_child(barra)
	var tip: String = {"sel": "tocca un giocatore per metterlo o toglierlo dai titolari", "up": "tocca una carta e scegli il potenziamento: ogni carta ne ha al massimo 4 (2 per linea), il prezzo è accanto al nome", "del": "tocca una riserva per scartarla e recuperare gettoni (i titolari non si scartano)"}[_modo]
	var info: Label = TemaPixel.etichetta("Titolari: %d/7 · Forza: %d · Gettoni: %d — %s" % [(ut["sel"] as Array).size(), UltimateTeam.power(ut), int(ut["coins"]), _msg if _msg != "" else tip], 15, TemaPixel.MUTE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(info)
	if _modo == "up" and _su >= 0 and _su < col.size():
		corpo.add_child(_potenziamenti(ut, _su))
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 3)
	scorri.add_child(lista)
	var idx: Array = []
	for i in col.size():
		idx.append(i)
	idx = Js.ordina_stabile(idx, func(a: int, b: int) -> float: return float(col[b]["ovr"] - col[a]["ovr"]))
	for i in idx:
		lista.add_child(_riga(ut, i))
	for p in col:
		p["isNew"] = false
	UtApp.salva()


func _riga(ut: Dictionary, i: int) -> Control:
	var p: Dictionary = ut["col"][i]
	var rar: Array = CarteUt.ut_rar(int(p["ovr"]))
	var titolare: bool = (ut["sel"] as Array).has(i)
	var extra: String = ""
	if _modo == "up":
		extra = "max" if int(p.get("up", 0)) >= PacchettiUt.UT_UP_MAX else "%dg" % PacchettiUt.ut_up_cost(p)
	elif _modo == "del" and not titolare:
		extra = "+%dg" % int(UltimateTeam.UT_SELL[rar[1]])
	var testo: String = "%s%d  %s  %s · %s%s%s%s" % ["★ " if titolare else "", int(p["ovr"]), str(p["n"]), Overall.POS_NAME[Overall.pos_of(p)], rar[0], "  NEW" if Js.vero(p.get("isNew")) else "", ("  +%d" % int(p["up"])) if int(p.get("up", 0)) > 0 else "", ("   " + extra) if extra != "" else ""]
	var b: Button = TemaPixel.pulsante(testo, "acceso" if (titolare and _modo == "sel") or (_modo == "up" and _su == i) else "sec")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", CartaUt.COLORI_RARITA[rar[1]] if not titolare else TemaPixel.ACCENT_INK)
	b.pressed.connect(func() -> void:
		_msg = ""
		if _modo == "up":
			_su = i
		elif _modo == "del":
			_msg = UltimateTeam.scarta(ut, i)
			_su = -1
		else:
			_msg = UltimateTeam.titolare(ut, i)
		UtApp.salva()
		_mostra())
	return b


## I quattro potenziamenti di una carta (PWA: #tmUp).
func _potenziamenti(ut: Dictionary, i: int) -> Control:
	var p: Dictionary = ut["col"][i]
	var c: int = PacchettiUt.ut_up_cost(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(TemaPixel.etichetta("%s · %d · potenziamenti %d/%d · prezzo %d gettoni" % [p["n"], int(p["ovr"]), int(p.get("up", 0)), PacchettiUt.UT_UP_MAX, c], 16, TemaPixel.ACCENT))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 4)
	for l in PacchettiUt.UT_LINES:
		var L: Dictionary = PacchettiUt.UT_LINES[l]
		var perche: String = PacchettiUt.ut_up_why(p, l)
		var b: Button = TemaPixel.pulsante("%s +%d\n%s" % [L["n"], int(L["g"]), " ".join((L["keys"] as Array).map(func(k: String) -> String: return k.to_upper()))], "sec")
		b.add_theme_font_size_override("font_size", 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = perche != "" or int(ut["coins"]) < c
		b.pressed.connect(func() -> void:
			_msg = UltimateTeam.potenzia(ut, i, l)
			UtApp.salva()
			_mostra())
		r.add_child(b)
	v.add_child(r)
	return v
