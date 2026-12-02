class_name SceltaSquadra
extends Control
## La finestra «Cambia» della partita veloce (PWA: «qPick», openPick, renderPick in 30-carriera/10-partita-avvio.js): ricerca, linguette dei campionati sulle bandiere
## e delle categorie, griglia delle squadre della categoria con la forza. La squadra dell'altro lato non si puo' scegliere.

signal scelta(nome: String)

const ALTEZZA_MIN: float = 40.0
const ALTEZZA_MAX: float = 76.0

var _div: String
var _mia: String
var _altra: String
var _lega: String
var _gruppo: String
var _cerca: LineEdit
var _leghe: HFlowContainer
var _gruppi: HFlowContainer
var _griglia: GridContainer
var _scorri: ScrollContainer


func _init(titolo: String, divisione: String, mia: String, altra: String) -> void:
	_div = divisione
	_mia = mia
	_altra = altra
	_lega = SchermataPartitaVeloce.lega_di(mia)
	_gruppo = SchermataPartitaVeloce.gruppo_di(mia)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(TemaPixel.velo())
	var margini: MarginContainer = MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lato in ["left", "right"]:
		margini.add_theme_constant_override("margin_" + lato, maxi(24, Layout.margine(lato)))
	for lato in ["top", "bottom"]:
		margini.add_theme_constant_override("margin_" + lato, Layout.margine(lato))
	add_child(margini)
	var pan: PanelContainer = TemaPixel.pannello()
	margini.add_child(pan)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pan.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	col.add_child(testa)
	var t: Label = TemaPixel.titolo(titolo, 13)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testa.add_child(t)
	_cerca = LineEdit.new()
	_cerca.placeholder_text = "Cerca nella divisione"
	_cerca.custom_minimum_size = Vector2(240, 0)
	_cerca.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	_cerca.add_theme_font_size_override("font_size", 18)
	_cerca.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#273852"), Color.BLACK, 2, Vector2(7, 2)))
	_cerca.text_changed.connect(func(_t: String) -> void: _disegna_squadre())
	testa.add_child(_cerca)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(queue_free)
	testa.add_child(chiudi)
	_leghe = _fila(col)
	_gruppi = _fila(col)
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scorri)
	var scorri: ScrollContainer = _scorri
	_griglia = GridContainer.new()
	_griglia.columns = 4
	_griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_griglia.add_theme_constant_override("h_separation", 6)
	_griglia.add_theme_constant_override("v_separation", 6)
	scorri.add_child(_griglia)
	_disegna()


func _fila(dove: Container) -> HFlowContainer:
	var f: HFlowContainer = HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	dove.add_child(f)
	return f


func _disegna() -> void:
	var leghe: Array = SchermataPartitaVeloce.leghe(_div)
	if not leghe.has(_lega):
		_lega = leghe[0]
	var gruppi: Array = SchermataPartitaVeloce.gruppi(_lega)
	if not gruppi.has(_gruppo):
		_gruppo = gruppi[0]
	_svuota(_leghe)
	_leghe.visible = leghe.size() > 1
	for lk in leghe:
		var b: Button = TemaPixel.pulsante(SchermataPartitaVeloce.linguetta(lk), "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var qui: bool = lk == _lega
		for stato in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.ACCENT if qui else TemaPixel.BORDO, 4 if qui else 2, Vector2(10, 3)))
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, TemaPixel.ACCENT if qui else Color.WHITE)
		b.add_theme_color_override("font_shadow_color", Color.BLACK)
		b.add_theme_constant_override("shadow_offset_x", 2)
		b.add_theme_constant_override("shadow_offset_y", 2)
		var fondo: Control = Control.new()   # la bandiera sta dietro il testo del pulsante
		fondo.show_behind_parent = true
		fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fondo.draw.connect(func() -> void: Bandiere.disegna(fondo, Rect2(Vector2(2, 2), fondo.size - Vector2(4, 4)), lk))
		b.add_child(fondo)
		b.pressed.connect(func() -> void:
			_lega = lk
			_disegna())
		_leghe.add_child(b)
	_svuota(_gruppi)
	_gruppi.visible = gruppi.size() > 1
	for g in gruppi:
		var b2: Button = TemaPixel.pulsante(str(g), "acceso" if g == _gruppo else "sec")
		b2.add_theme_font_size_override("font_size", 16)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(func() -> void:
			_gruppo = g
			_disegna())
		_gruppi.add_child(b2)
	_disegna_squadre()


## PWA: renderPickTeams. Con una ricerca si cerca in tutta la divisione, altrimenti la categoria scelta.
func _disegna_squadre() -> void:
	_svuota(_griglia)
	var cercato: String = IdentitaClub.chiave(_cerca.text)
	var nomi: Array = []
	if cercato != "":
		for lk in SchermataPartitaVeloce.leghe(_div):
			nomi.append_array(SchermataPartitaVeloce.club(lk).filter(func(n: String) -> bool: return IdentitaClub.chiave(n).contains(cercato)))
	else:
		nomi = SchermataPartitaVeloce.club(_lega, _gruppo)
	if nomi.is_empty():
		_griglia.add_child(TemaPixel.etichetta("Nessuna squadra trovata.", 17, TemaPixel.MUTE))
		return
	for n in nomi:
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 6)
		var s: SchedaScelta = SchedaScelta.new(riga, "", Vector2(8, 3), 40.0)
		s.name = "squadra"
		s.set_meta("club", n)
		if n == _mia:
			s.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.CHIP, TemaPixel.ACCENT, 3))
		if n == _altra:
			s.disabled = true
			s.modulate.a = 0.38
		riga.add_child(StemmaClub.new(n, 20))
		var nome: Label = TemaPixel.etichetta(n, 16)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.add_theme_constant_override("line_spacing", -6)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		riga.add_child(nome)
		riga.add_child(TemaPixel.etichetta(str(SchermataPartitaVeloce.forza(n)), 16, TemaPixel.ACCENT))
		for e in riga.find_children("*", "Control", true, false):
			(e as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.pressed.connect(func() -> void:
			scelta.emit(n)
			queue_free())
		_griglia.add_child(s)
	_riempi.call_deferred(nomi.size())


## I riquadri si alzano fin dove serve a riempire l'area (con poche righe restavano schiacciati in alto, con lo spazio vuoto sotto). Mai sotto l'altezza minima.
func _riempi(quante: int) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or _scorri == null or quante <= 0:
		return
	var righe: int = ceili(float(quante) / float(_griglia.columns))
	var spazio: float = _scorri.size.y - float(righe - 1) * 6.0
	var alto: float = clampf(floorf(spazio / float(righe)), ALTEZZA_MIN, ALTEZZA_MAX)
	for c in _griglia.get_children():
		if c is SchedaScelta:
			(c as SchedaScelta).alza_altezza_minima(alto)


func _svuota(c: Node) -> void:
	for e in c.get_children():
		c.remove_child(e)
		e.queue_free()
