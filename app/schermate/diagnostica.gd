extends Control
## Le prove di prestazioni e di costo usate sul telefono (cancelli G1 e C3): banco grafico, costo del motore, partita di prova e le due misure. Si apre da «Diagnostica» nel titolo.


func _ready() -> void:
	add_child(SfondoSchermata.new())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)
	add_child(m)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	m.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/main.tscn"))
	testa.add_child(indietro)
	var t: Label = TemaPixel.titolo("Diagnostica")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	col.add_child(testa)
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le prove scorrono
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	var prove: VBoxContainer = VBoxContainer.new()
	prove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prove.add_theme_constant_override("separation", 6)
	scorri.add_child(prove)
	_pulsante(prove, "Prova prestazioni grafiche", func() -> void: get_tree().change_scene_to_file("res://app/diagnostica/banco_prestazioni.tscn"))
	_pulsante(prove, "Prova costo del motore", func() -> void: get_tree().change_scene_to_file("res://app/diagnostica/banco_motore.tscn"))
	_pulsante(prove, "Partita di prova (rose generate)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	_pulsante(prove, "Misura partita (motore e grafica)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = true
		PartitaApp.livello_stadio = -1
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	_pulsante(prove, "Misura partita (stadio grande)", func() -> void:
		PartitaApp.veloce = {}
		PartitaApp.misura = true
		PartitaApp.livello_stadio = 5
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))


func _pulsante(dove: VBoxContainer, testo: String, azione: Callable) -> void:
	var b: Button = TemaPixel.pulsante(testo, "sec")
	b.custom_minimum_size = Vector2(0, 50)
	b.pressed.connect(azione)
	dove.add_child(b)
