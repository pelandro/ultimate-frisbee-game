class_name Tendina
extends OptionButton
## Un menu a tendina con la veste dei pulsanti (PWA: select.qs): voci [[valore, testo], ...], con titoletti per raggrupparle.
## La lista che si apre ha righe alte, per toccarle col dito.

signal scelta(valore: Variant)


func _init() -> void:
	TemaPixel.stile_pulsante(self, "sec")
	add_theme_font_size_override("font_size", 18)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_text = true
	fit_to_longest_item = false
	var lista: PopupMenu = get_popup()
	lista.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	lista.add_theme_font_size_override("font_size", 18)
	lista.add_theme_constant_override("v_separation", 12)
	lista.add_theme_color_override("font_color", TemaPixel.INK)
	lista.add_theme_color_override("font_separator_color", TemaPixel.ACCENT)
	lista.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.BORDO, 3, Vector2(6, 4)))
	lista.add_theme_stylebox_override("hover", TemaPixel.riquadro(TemaPixel.CHIP, TemaPixel.BORDO, 0))
	lista.add_theme_font_override("font_separator", TemaPixel.font(TemaPixel.FONT_TESTO))
	lista.add_theme_font_size_override("font_separator_size", 18)
	var niente: ImageTexture = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))   # senza i pallini: la voce scelta si vede nel pulsante
	for icona in ["radio_checked", "radio_unchecked", "radio_checked_disabled", "radio_unchecked_disabled"]:
		lista.add_theme_icon_override(icona, niente)
	lista.max_size = Vector2i(2000, 340)
	item_selected.connect(func(i: int) -> void: scelta.emit(get_item_metadata(i)))


## Riempie la tendina e segna il valore scelto. Una voce [null, testo] e' un titoletto.
func riempi(voci: Array, valore: Variant) -> void:
	clear()
	var qui: int = -1
	for v in voci:
		if v[0] == null:
			add_separator(str(v[1]))
			continue
		add_item(str(v[1]))
		set_item_metadata(item_count - 1, v[0])
		if typeof(v[0]) == typeof(valore) and v[0] == valore:
			qui = item_count - 1
	select(qui)


func valore() -> Variant:
	return get_item_metadata(selected) if selected >= 0 else null
