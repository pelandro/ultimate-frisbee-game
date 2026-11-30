class_name PannelloPrimi
extends Control
## Il riquadro dei Primi passi (PWA: #pp, 06-pannelli-partita.html): al centro, a gioco fermo, con la spiegazione; in barra sotto il campo mentre si prova.
## Solo disegno: i testi arrivano da chi lo usa e le scelte tornano coi segnali.

signal azione_chiesta
signal uscita_chiesta
## L'altezza occupata dalla barra sotto il campo (0 se il riquadro e' al centro o nascosto): il campo si stringe di altrettanto.
signal spazio_cambiato(altezza: float)

var _spazio: float = 0.0
var _radice: Control = null
var _ok: Button
var _esci: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## True se il punto (pixel logici) cade sulla barra: i gesti sul campo lo ignorano.
func copre(pos: Vector2) -> bool:
	return _spazio > 0.0 and pos.y >= size.y - _spazio


func nascondi() -> void:
	if _radice != null:
		remove_child(_radice)
		_radice.queue_free()
		_radice = null
	_imposta_spazio(0.0)


func _imposta_spazio(h: float) -> void:
	if not is_equal_approx(h, _spazio):
		_spazio = h
		spazio_cambiato.emit(h)


## `barra`: durante la prova. `testo_ok`: «Prova», «Capito» o «Salta questo passo». `figure`: le figure con la didascalia (il passo «Le serie»).
func mostra(contatore: String, titolo: String, testo: String, nota: String, testo_ok: String, barra: bool, figure: Array = []) -> void:
	if _radice != null:
		remove_child(_radice)
		_radice.queue_free()
	var pan: PanelContainer = TemaPixel.pannello()
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", 3)
	testi.add_child(_riga(contatore, 15, TemaPixel.MUTE))
	testi.add_child(_riga(titolo, 20 if barra else 26, TemaPixel.ACCENT))
	testi.add_child(_riga(testo, 17 if barra else 19, TemaPixel.INK))
	if nota != "":
		testi.add_child(_riga(nota, 18, TemaPixel.GOOD))
	_ok = TemaPixel.pulsante(testo_ok, "sec" if barra else "go")
	_ok.pressed.connect(func() -> void: azione_chiesta.emit())
	_esci = TemaPixel.pulsante("Esci dal tutorial", "sec")
	_esci.pressed.connect(func() -> void: uscita_chiesta.emit())
	var bottoni: BoxContainer = VBoxContainer.new() if barra else HBoxContainer.new()
	bottoni.alignment = BoxContainer.ALIGNMENT_CENTER
	bottoni.add_theme_constant_override("separation", 6)
	bottoni.add_child(_ok)
	bottoni.add_child(_esci)
	var corpo: BoxContainer = HBoxContainer.new() if barra else VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 12)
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
		m.add_theme_constant_override("margin_left", Layout.margine("left"))
		m.add_theme_constant_override("margin_right", Layout.margine("right"))
		m.add_theme_constant_override("margin_bottom", int(Layout.sicuri().get("bottom", 0)))
		m.add_child(pan)
		_radice.add_child(m)
		m.resized.connect(func() -> void: _imposta_spazio(m.size.y))
		add_child(_radice)
		_imposta_spazio.call_deferred(m.get_combined_minimum_size().y)
	else:
		_radice.mouse_filter = Control.MOUSE_FILTER_STOP
		_radice.add_child(TemaPixel.velo())
		var centro: CenterContainer = CenterContainer.new()
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pan.custom_minimum_size = Vector2(560, 0)
		centro.add_child(pan)
		_radice.add_child(centro)
		add_child(_radice)
		_imposta_spazio(0.0)


func _riga(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
