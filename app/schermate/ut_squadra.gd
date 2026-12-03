class_name SchermataUtSquadra
extends GuscioSchermata
## La tua squadra di Ultimate Team (PWA: schermata «utTeam», renderTeamUT): le carte dalla piu' forte, i 7 titolari (tocca per metterli o toglierli), i potenziamenti specializzati e gli scarti per recuperare gettoni.
## Tre modalita': Titolari, Potenzia e Scarta. «Migliori 7» rimette i migliori. Provvisoria (tappa M6).

var _modo: String = "sel"
var _su: int = -1
var _msg: String = ""


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("La tua squadra", UtApp.casa())
	var migliori: Button = TemaPixel.pulsante("Migliori 7", "sec")
	migliori.name = "migliori"
	migliori.add_theme_font_size_override("font_size", 15)
	migliori.pressed.connect(func() -> void:
		UtApp.ut["manual"] = false
		UltimateTeam.auto(UtApp.ut)
		UtApp.salva()
		_mostra())
	_testata.add_child(migliori)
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
	corpo.add_child(barra)
	var tip: String = {"sel": "tocca un giocatore per metterlo o toglierlo dai titolari", "up": "tocca una carta e scegli il potenziamento: ogni carta ne ha al massimo 4 (2 per linea), il prezzo è accanto al nome", "del": "tocca una riserva per scartarla e recuperare gettoni (i titolari non si scartano)"}[_modo]
	var info: Label = TemaPixel.etichetta("Titolari: %d/7 · Forza: %d · %s %d — %s" % [(ut["sel"] as Array).size(), UltimateTeam.power(ut), TraduzioneGioco.MONETA, int(ut["coins"]), _msg if _msg != "" else tip], 15, TemaPixel.MUTE)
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
	lista.add_child(_intestazione())
	var idx: Array = []
	for i in col.size():
		idx.append(i)
	idx = Js.ordina_stabile(idx, func(a: int, b: int) -> float: return float(col[b]["ovr"] - col[a]["ovr"]))
	for i in idx:
		lista.add_child(_riga(ut, i))
	for p in col:
		p["isNew"] = false
	UtApp.salva()


## PWA: .urow.hd. Giocatore e le dodici sigle delle statistiche.
func _intestazione() -> Control:
	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_right", 6)
	var r: HBoxContainer = _colonne("", "Giocatore", "", Overall.SHOW.map(func(k: String) -> String: return k.to_upper()), RiquadriCasa.PICCOLA, 10)
	m.add_child(r)
	return m


## Le colonne di una riga: Overall, nome (che prende lo spazio), ruolo e le dodici statistiche.
func _colonne(ovr: String, nome: String, ruolo: String, valori: Array, colore: Color, dimensione: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 2)
	r.add_child(_cella(ovr, 28, colore, dimensione + 2))
	var chi: HBoxContainer = HBoxContainer.new()
	chi.name = "chi"
	chi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chi.add_theme_constant_override("separation", 5)
	chi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chi.clip_contents = true
	chi.custom_minimum_size = Vector2(60, 0)
	chi.add_child(_cella(nome, 0, colore, dimensione))
	r.add_child(chi)
	r.add_child(_cella(ruolo, 18, RiquadriCasa.PICCOLA, 11))
	for v in valori:
		var c: Label = _cella(str(v), 22, colore, dimensione)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.add_child(c)
	return r


func _cella(testo: String, larga: int, colore: Color, dimensione: int) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larga > 0:
		l.custom_minimum_size = Vector2(larga, 0)
		l.clip_text = true
	return l


## PWA: .urow. Una carta della collezione: bordo giallo ai titolari, «NEW», potenziamenti e, in «Potenzia» e «Scarta», il prezzo.
func _riga(ut: Dictionary, i: int) -> Control:
	var p: Dictionary = ut["col"][i]
	var rar: Array = CarteUt.ut_rar(int(p["ovr"]))
	var titolare: bool = (ut["sel"] as Array).has(i)
	var scelta: bool = _modo == "up" and _su == i
	var extra: String = ""
	if _modo == "up":
		extra = "max" if int(p.get("up", 0)) >= PacchettiUt.UT_UP_MAX else "%dg" % PacchettiUt.ut_up_cost(p)
	elif _modo == "del" and not titolare:
		extra = "+%dg" % int(UltimateTeam.UT_SELL[rar[1]])
	var valori: Array = Overall.SHOW.map(func(k: String) -> int: return int(p["s"][k]))
	var interno: HBoxContainer = _colonne(str(int(p["ovr"])), str(p["n"]), Overall.pos_of(p) + ("*" if Js.vero(p.get("trait")) else ""), valori, TemaPixel.INK, 15)
	(interno.get_child(0) as Label).add_theme_color_override("font_color", CartaUt.COLORI_RARITA[rar[1]])
	var chi: HBoxContainer = interno.get_node("chi") as HBoxContainer
	if Js.vero(p.get("isNew")):
		var nuovo: Label = _cella("NEW", 0, Color.WHITE, 9)
		var fondo: StyleBoxFlat = StyleBoxFlat.new()
		fondo.bg_color = Color("#ff6b70")
		fondo.set_content_margin_all(2)
		nuovo.add_theme_stylebox_override("normal", fondo)
		nuovo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chi.add_child(nuovo)
	if int(p.get("up", 0)) > 0:
		chi.add_child(_cella("+%d" % int(p["up"]), 0, TemaPixel.GOOD, 10))
	if extra != "":
		chi.add_child(_cella(extra, 0, TemaPixel.ACCENT, 11))
	var b: SchedaScelta = SchedaScelta.new(interno, "", Vector2(6, 3), 26.0)
	b.name = "carta_%d" % i
	var evidente: bool = (titolare and _modo == "sel") or scelta
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#425e86") if titolare or scelta else Color("#3f5a80"), TemaPixel.ACCENT if titolare or scelta else Color.BLACK, 3 if evidente else 2, Vector2.ZERO)
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(stato, stile)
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
