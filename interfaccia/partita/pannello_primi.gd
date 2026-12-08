class_name PannelloPrimi
extends Control
## Il riquadro dei Primi passi (PWA: #pp, 06-pannelli-partita.html): al centro, a gioco fermo, con la spiegazione; in barra sotto il campo mentre si prova.
## Mostra anche i consigli in partita (ConsigliPartita): in alto, senza velo, cosi' il campo resta visibile e il tocco arriva al gioco.
## Solo disegno: i testi arrivano da chi lo usa e le scelte tornano coi segnali.

signal azione_chiesta
signal uscita_chiesta
## «Niente consigli» sotto un consiglio in partita.
signal spegni_chiesto
## L'altezza occupata dalla barra sotto il campo (0 se il riquadro e' al centro o nascosto): il campo si stringe di altrettanto.
signal spazio_cambiato(altezza: float)

var _spazio: float = 0.0
var _radice: Control = null
var _ok: Button
var _esci: Button
var _nota: Label
var _passo_barra: String = ""
var _spegni: Button = null   # il tasto del consiglio in partita: l'unico punto del riquadro che non lascia il tocco al campo


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## True se il punto (pixel logici) cade sulla barra: i gesti sul campo lo ignorano.
func copre(pos: Vector2) -> bool:
	if is_instance_valid(_spegni) and _spegni.get_global_rect().has_point(pos):
		return true
	return _spazio > 0.0 and pos.y >= size.y - _spazio


func nascondi() -> void:
	_passo_barra = ""
	_spegni = null
	if _radice != null:
		remove_child(_radice)
		_radice.queue_free()
		_radice = null
	_imposta_spazio(0.0)


func _imposta_spazio(h: float) -> void:
	if not is_equal_approx(h, _spazio):
		_spazio = h
		spazio_cambiato.emit(h)


## Durante la prova la barra conserva lo spazio del messaggio, anche prima dell’esito.
func mostra(contatore: String, titolo: String, testo: String, nota: String, testo_ok: String, barra: bool, figure: Array = []) -> void:
	if barra and _radice != null and _passo_barra == contatore:
		_aggiorna_barra(nota, testo_ok)
		return
	_passo_barra = contatore if barra else ""
	_spegni = null
	if _radice != null:
		remove_child(_radice)
		_radice.queue_free()
	var pan: PanelContainer = PanelContainer.new()
	pan.add_theme_stylebox_override("panel", _stile(barra))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", 5)
	testi.add_child(_riga_pixel(contatore, 6, Color("#c5d1df")))
	testi.add_child(_riga_pixel(titolo, 8, Color("#7fd8ff") if barra else TemaPixel.ACCENT))
	var corpo_testo: Label = _riga(testo, 17 if barra else 18, Color("#ecf1f7"))
	if barra:   # PWA: .pp-bar: il titolo sta sulla stessa riga del testo
		var linea: HBoxContainer = HBoxContainer.new()
		linea.add_theme_constant_override("separation", 6)
		var nome: Label = testi.get_child(testi.get_child_count() - 1)
		testi.remove_child(nome)
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linea.add_child(nome)
		corpo_testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linea.add_child(corpo_testo)
		testi.add_child(linea)
	else:
		testi.add_child(corpo_testo)
	if barra:
		_nota = _riga(" ", 16, TemaPixel.GOOD)
		_nota.autowrap_mode = TextServer.AUTOWRAP_OFF
		_nota.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		testi.add_child(_nota)
	_ok = TemaPixel.pulsante(testo_ok, "sec" if barra else "go")
	_ok.pressed.connect(func() -> void: azione_chiesta.emit())
	_esci = TemaPixel.pulsante("Esci dal tutorial", "sec")
	_esci.pressed.connect(func() -> void: uscita_chiesta.emit())
	var bottoni: BoxContainer = HBoxContainer.new()
	bottoni.alignment = BoxContainer.ALIGNMENT_CENTER if barra else BoxContainer.ALIGNMENT_BEGIN
	bottoni.add_theme_constant_override("separation", 6)
	bottoni.add_child(_ok)
	bottoni.add_child(_esci)
	var corpo: BoxContainer = HBoxContainer.new() if barra else VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 12 if not barra else 8)
	corpo.add_child(testi)
	if not figure.is_empty():
		var fila: HBoxContainer = HBoxContainer.new()
		fila.name = "figure"
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", 8)
		for f in figure:
			var colonna: VBoxContainer = VBoxContainer.new()
			colonna.add_child(f[0])
			var nome: Label = TemaPixel.etichetta(str(f[1]), 14, TemaPixel.INK)
			nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			colonna.add_child(nome)
			fila.add_child(colonna)
		testi.add_child(fila)
	corpo.add_child(bottoni)
	pan.add_child(corpo)
	_radice = Control.new()
	_radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if barra:
		_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m: MarginContainer = MarginContainer.new()
		m.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		m.grow_vertical = Control.GROW_DIRECTION_BEGIN
		m.add_theme_constant_override("margin_left", int(Layout.sicuri().get("left", 0)))
		m.add_theme_constant_override("margin_right", int(Layout.sicuri().get("right", 0)))
		m.add_theme_constant_override("margin_bottom", int(Layout.sicuri().get("bottom", 0)))
		m.add_child(pan)
		_radice.add_child(m)
		m.resized.connect(func() -> void:
			if m.get_parent() == _radice:
				_imposta_spazio(m.size.y))
		add_child(_radice)
		for b in [_ok, _esci]:
			_basso(b)   # nell'albero: lo stile del tema e' gia' quello vero
		_ok.custom_minimum_size.x = _ok.get_combined_minimum_size().x
		_aggiorna_barra(nota, testo_ok)
		_imposta_spazio(m.get_combined_minimum_size().y)
	else:
		_radice.mouse_filter = Control.MOUSE_FILTER_STOP
		_radice.add_child(TemaPixel.velo())
		var centro: CenterContainer = CenterContainer.new()
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pan.custom_minimum_size = Vector2(500, 0)
		centro.add_child(pan)
		_radice.add_child(centro)
		add_child(_radice)
		_imposta_spazio(0.0)


## Un consiglio in partita: in alto al centro, sopra il campo fermo. Tutto il riquadro lascia passare i tocchi al campo, tranne «Niente consigli».
func mostra_consiglio(titolo: String, testo: String, invito: String) -> void:
	nascondi()
	var pan: PanelContainer = PanelContainer.new()
	pan.add_theme_stylebox_override("panel", _stile(false))
	pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.custom_minimum_size = Vector2(minf(520.0, size.x - Layout.margine("left") - Layout.margine("right")), 0)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testi.add_theme_constant_override("separation", 5)
	testi.add_child(_riga_pixel("Consiglio", 6, Color("#c5d1df")))
	testi.add_child(_riga_pixel(titolo, 8, TemaPixel.ACCENT))
	testi.add_child(_riga(testo, 17, Color("#ecf1f7")))
	var piede: HBoxContainer = HBoxContainer.new()
	piede.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piede.add_theme_constant_override("separation", 8)
	var invita: Label = _riga(invito, 16, TemaPixel.GOOD)
	invita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	invita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	piede.add_child(invita)
	_spegni = TemaPixel.pulsante("Niente consigli", "sec")
	_spegni.name = "niente_consigli"
	_spegni.pressed.connect(func() -> void: spegni_chiesto.emit())
	piede.add_child(_spegni)
	testi.add_child(piede)
	for l in testi.find_children("*", "Label", true, false):
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.add_child(testi)
	_radice = Control.new()
	_radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	centro.offset_top = Layout.margine("top") + 46.0   # sotto i tasti in alto della partita
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(pan)
	_radice.add_child(centro)
	add_child(_radice)
	_basso(_spegni)


func _aggiorna_barra(nota: String, testo_ok: String) -> void:
	_ok.text = testo_ok
	_nota.text = nota if nota != "" else " "
	_nota.add_theme_color_override("font_color", TemaPixel.GOOD if nota.begins_with("✓") else TemaPixel.INK)


func _riga(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _riga_pixel(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore, true)
	l.uppercase = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: .pp-bar .sec: pulsanti bassi (la barra ruba spazio al campo).
func _basso(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size.y = 28.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var m: Vector2 = Vector2(8, 2)   # lo stesso blocco dei secondari, con meno imbottitura
	b.add_theme_stylebox_override("normal", TemaPixel.blocco(TemaPixel.CHIP, TemaPixel.BORDO, m, 4, 0.10, 0.18))
	b.add_theme_stylebox_override("hover", TemaPixel.blocco(TemaPixel.CHIP.lightened(0.08), TemaPixel.BORDO, m, 4, 0.10, 0.18))
	b.add_theme_stylebox_override("pressed", TemaPixel.blocco(TemaPixel.CHIP.darkened(0.12), TemaPixel.BORDO, m, 1, 0.0, 0.0, 0.0, 3))


## PWA: .ppc: riquadro con il bordo giallo; in barra solo il filo azzurro in alto.
func _stile(barra: bool) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color("#273852")
	if barra:
		st.border_color = Color("#7fd8ff")
		st.border_width_top = 2
	else:
		st.border_color = TemaPixel.ACCENT
		st.set_border_width_all(3)
		st.shadow_color = Color.BLACK
		st.shadow_size = 1
		st.shadow_offset = Vector2(0, 4)
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 6.0 if barra else 9.0
	st.content_margin_bottom = 4.0 if barra else 10.0
	return st
