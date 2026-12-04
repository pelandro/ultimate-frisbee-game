class_name CartaCambio
extends Button
## La carta di un giocatore nei Cambi: ritratto (con la «D» se e' tra i 7 migliori in difesa), nome, ruolo, Overall e barra dell'energia. PWA: chip in renderLineupBox, .lu button.
## Riceve tutto gia' pronto da chi la crea.

const MISURA: float = 140.0
const ALTEZZA: float = 56.0

var _tratteggio: bool = false


## `d`: {nome, sotto, ovr, energia, difensore, stato ('' | 'sel' | 'tgt' | 'dim'), in_campo, infortunato}. `volto`: il ritratto gia' pronto.
func _init(d: Dictionary, volto: Control) -> void:
	focus_mode = Control.FOCUS_NONE
	tooltip_text = str(d["nome"])
	custom_minimum_size = Vector2(MISURA, ALTEZZA)
	var scelto: bool = d["stato"] == "sel"
	var inchiostro: Color = Color("#1d1700") if scelto else Color.WHITE
	var bordo: Color = Color("#d93a41") if d["infortunato"] else (TemaPixel.ACCENT if scelto else (Color.BLACK if d["in_campo"] else TemaPixel.BORDO))
	var s: StyleBoxFlat = TemaPixel.riquadro(TemaPixel.ACCENT if scelto else TemaPixel.CHIP, bordo, 3, Vector2.ZERO)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(k, s)
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 7
	v.offset_right = -7
	v.offset_top = 4
	v.offset_bottom = -5
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	v.add_child(r)
	var faccia: VBoxContainer = VBoxContainer.new()
	faccia.add_theme_constant_override("separation", 1)
	volto.custom_minimum_size = Vector2(26, 26)
	faccia.add_child(volto)
	if d["difensore"]:
		var dd: Label = TemaPixel.etichetta("D", 10, Color.WHITE)
		dd.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#7138b0"), Color.BLACK, 2, Vector2(3, 0)))
		dd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dd.tooltip_text = "Tra i 7 più forti in difesa"
		faccia.add_child(dd)
	r.add_child(faccia)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.add_theme_constant_override("separation", -2)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	var nome: Label = TemaPixel.etichetta(str(d["nome"]), 17, inchiostro)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # un cognome non si traduce («Rossi» non e' la squadra dei rossi)
	testi.add_child(nome)
	testi.add_child(TemaPixel.etichetta(str(d["sotto"]), 15, Color(inchiostro, 0.8)))
	r.add_child(testi)
	r.add_child(CartaGiocatore.bollo_ovr(int(d["ovr"]), 9))
	var energia: ColorRect = ColorRect.new()
	energia.color = Color.BLACK
	energia.custom_minimum_size = Vector2(0, 5)
	var piena: ColorRect = ColorRect.new()
	piena.color = SegniGiocatore.colore_barra(float(d["energia"]))
	piena.anchor_right = clampf(float(d["energia"]) / 100.0, 0.0, 1.0)
	piena.anchor_bottom = 1.0
	energia.add_child(piena)
	v.add_child(energia)
	if scelto:
		v.add_child(TemaPixel.etichetta("✔ Selezionato", 14, inchiostro))
	_tratteggio = d["stato"] == "tgt"
	if d["stato"] == "dim":
		modulate.a = 0.38
	elif d["infortunato"]:
		modulate.a = 0.8
	_ignora_tocco(v)
	var misura: Callable = func() -> void: custom_minimum_size = v.get_combined_minimum_size().max(Vector2(MISURA - 14.0, ALTEZZA - 9.0)) + Vector2(14, 9)
	v.minimum_size_changed.connect(misura)
	misura.call_deferred()


## .lu button.tgt: il bordo giallo tratteggiato sopra chi si puo' scambiare con quello scelto.
func _notification(cosa: int) -> void:
	if cosa != NOTIFICATION_DRAW or not _tratteggio:
		return
	var a: Array = [Vector2(1, 1), Vector2(size.x - 1, 1), Vector2(size.x - 1, size.y - 1), Vector2(1, size.y - 1)]
	for i in 4:
		draw_dashed_line(a[i], a[(i + 1) % 4], TemaPixel.ACCENT, 2.0, 6.0)


## Il tocco deve arrivare alla carta, non ai pezzi che ci sono sopra.
func _ignora_tocco(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora_tocco(c)
