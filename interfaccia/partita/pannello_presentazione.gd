class_name PannelloPresentazione
extends RefCounted
## Il cartello breve prima del pull nelle partite che contano: finali, derby, ultima giornata con qualcosa in palio. PWA: showIntro (20-ui/13-momenti.js), #intro.

const VELO: Color = Color(26 / 255.0, 36 / 255.0, 52 / 255.0, 0.88)


## `cartello`: {tag, title, lines} di Presentazioni.match_stakes. «Si gioca» chiude e fa partire il punto.
static func costruisci(p: PannelliPartita, mia: String, avversaria: String, cartello: Dictionary) -> void:
	p._chiudi()
	var vista: Vector2 = p.get_viewport_rect().size
	var radice: Control = Control.new()
	radice.name = "presentazione"
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	var velo: ColorRect = TemaPixel.velo()
	velo.color = VELO
	radice.add_child(velo)
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	col.custom_minimum_size.x = minf(680.0, vista.x * 0.94)
	centro.add_child(col)
	var tag: Label = _riga(col, str(cartello["tag"]), 21, Color("#7fd8ff"))
	tag.uppercase = true
	var titolo: Label = TemaPixel.titolo(str(cartello["title"]), int(clampf(vista.y * 0.07, 14.0, 32.0)))
	titolo.add_theme_color_override("font_shadow_color", Color.BLACK)
	titolo.add_theme_constant_override("shadow_offset_x", 4)
	titolo.add_theme_constant_override("shadow_offset_y", 4)
	titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titolo)
	var sfida: HFlowContainer = HFlowContainer.new()
	sfida.alignment = FlowContainer.ALIGNMENT_CENTER
	sfida.add_theme_constant_override("h_separation", 18)
	col.add_child(sfida)
	sfida.add_child(_squadra(mia))
	var contro: Label = TemaPixel.etichetta("contro", 19, Color("#d1deec"))
	contro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sfida.add_child(contro)
	sfida.add_child(_squadra(avversaria))
	for testo in cartello["lines"]:
		_riga(col, str(testo), 20, Color("#dde6f1"))
	var via: Button = TemaPixel.pulsante("Si gioca", "go")
	via.name = "si_gioca"
	via.custom_minimum_size = Vector2(160, 40)
	via.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	via.pressed.connect(func() -> void:
		p.ses.comando("chiudi_finestra")
		p._chiudi())
	col.add_child(via)
	p.add_child(radice)
	p._aperto = radice


static func _riga(col: Container, testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return l


static func _squadra(nome: String) -> HBoxContainer:
	var l: Label = TemaPixel.etichetta(nome, 23, Color.WHITE)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return StemmaClub.accanto(nome, 34, l)
