extends Control
## Le prove di prestazioni e di costo usate sul telefono (cancelli G1 e C3): banco grafico, costo del motore, partita di prova e le due misure. Si apre da «Diagnostica» nel titolo.


func _ready() -> void:
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = TemaPixel.BG
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 14)
	add_child(m)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	m.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/main.tscn"))
	testa.add_child(indietro)
	var t: Label = TemaPixel.etichetta("Diagnostica", 30, TemaPixel.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	col.add_child(testa)
	_pulsante(col, "Prova prestazioni grafiche", func() -> void: get_tree().change_scene_to_file("res://app/diagnostica/banco_prestazioni.tscn"))
	_pulsante(col, "Prova costo del motore", func() -> void: get_tree().change_scene_to_file("res://app/diagnostica/banco_motore.tscn"))
	_pulsante(col, "Partita di prova (rose generate)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	_pulsante(col, "Misura partita (motore e grafica)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = true
		PartitaApp.livello_stadio = -1
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	_pulsante(col, "Misura partita (stadio grande)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = true
		PartitaApp.livello_stadio = 5
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))


func _pulsante(dove: VBoxContainer, testo: String, azione: Callable) -> void:
	var b: Button = TemaPixel.pulsante(testo, "sec")
	b.custom_minimum_size = Vector2(0, 50)
	b.pressed.connect(azione)
	dove.add_child(b)
