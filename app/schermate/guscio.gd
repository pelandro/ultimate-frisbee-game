class_name GuscioSchermata
extends Control
## L'ossatura comune delle schermate provvisorie (sfondo, margini, barra in alto con «Indietro» e titolo, corpo): le schermate della carriera la riempiono. Dai componenti definitivi (tappa M6) verra' sostituita.
## `indietro_a`: la scena a cui torna «Indietro» (vuoto = nessun pulsante).

var corpo: VBoxContainer
var _titolo: Label
var _testata: HBoxContainer


func costruisci(titolo: String, indietro_a: String = "res://app/main.tscn", musica: String = "home") -> void:
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = TemaPixel.BG
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 12)
	add_child(m)
	var esterno: VBoxContainer = VBoxContainer.new()
	esterno.add_theme_constant_override("separation", 6)
	m.add_child(esterno)
	_testata = HBoxContainer.new()
	if indietro_a != "":
		var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
		indietro.pressed.connect(func() -> void: get_tree().change_scene_to_file(indietro_a))
		_testata.add_child(indietro)
	_titolo = TemaPixel.etichetta(titolo, 30, TemaPixel.ACCENT)
	_titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_testata.add_child(_titolo)
	esterno.add_child(_testata)
	corpo = VBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 6)
	esterno.add_child(corpo)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null and musica != "":
		audio.sincronizza(musica)


func imposta_titolo(t: String) -> void:
	_titolo.text = t


func svuota() -> void:
	for c in corpo.get_children():
		c.queue_free()


## Una conferma dentro la schermata (mai dialoghi di sistema). `pericolo`: il pulsante di conferma e' rosso.
func conferma(titolo: String, testo: String, etichetta_ok: String, pericolo: bool, azione: Callable) -> void:
	var velo: Control = Control.new()
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(TemaPixel.velo())
	var pan: PanelContainer = TemaPixel.pannello()
	pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pan.custom_minimum_size = Vector2(460, 0)
	pan.position = Vector2(-230, -70)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pan.add_child(col)
	col.add_child(TemaPixel.etichetta(titolo, 26, TemaPixel.ACCENT))
	var t: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var annulla: Button = TemaPixel.pulsante("Annulla", "sec")
	annulla.pressed.connect(velo.queue_free)
	r.add_child(annulla)
	var ok: Button = TemaPixel.pulsante(etichetta_ok, "pericolo" if pericolo else "go")
	ok.pressed.connect(func() -> void:
		velo.queue_free()
		azione.call())
	r.add_child(ok)
	col.add_child(r)
	velo.add_child(pan)
	add_child(velo)
