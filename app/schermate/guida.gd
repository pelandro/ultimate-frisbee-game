class_name SchermataGuida
extends GuscioSchermata
## La Guida a schede (PWA: openGuide, 50-schermate/05-avvisi-opzioni-guida-pausa.js; testi di 20-html/07-guida.html). Si apre dal titolo come schermata
## e dalla pausa di una partita come riquadro sopra il campo (`sovrapposta`): in quel caso «Chiudi» la toglie senza cambiare scena.

signal chiusa

## La scheda da mostrare all'apertura (0 Inizio, 1 Attacco, 2 Difesa, 3 Schemi, 4 Partita, 5 Carriera, 6 Modalita'); vale una volta.
static var apri_scheda: int = 0

var sovrapposta: bool = false
## La parola con cui comincia la voce da mostrare (guida contestuale: il tasto «?» di una schermata porta al punto che la riguarda).
var chiave: String = ""
var scheda: int = 0
var _schede: Array[Button] = []
var _scorri: ScrollContainer
var _lista: VBoxContainer


func _ready() -> void:
	ContestoTesti.dichiara(self, false)   # la Guida resta com'e' scritta (PWA: FEM_EXCLUDE)
	if sovrapposta:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		costruisci("Guida", "", "")
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
		chiudi.pressed.connect(func() -> void:
			chiusa.emit()
			queue_free())
		corpo.add_child(chiudi)
	else:
		costruisci("Guida")
		var passo: Button = TemaPixel.pulsante("Guida passo passo", "sec")
		passo.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/tutorial.tscn"))
		corpo.add_child(passo)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 3)
	corpo.add_child(riga)
	var dati: Array = TestiManuale.schede_guida()
	for i in dati.size():
		var b: Button = TemaPixel.pulsante(str(dati[i]["t"]), "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: mostra(i))
		riga.add_child(b)
		_schede.append(b)
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	_scorri.add_child(_lista)
	mostra(apri_scheda)
	apri_scheda = 0
	if chiave != "":
		_vai_a(chiave)


func mostra(i: int) -> void:
	var dati: Array = TestiManuale.schede_guida()
	scheda = clampi(i, 0, dati.size() - 1)
	for k in _schede.size():
		TemaPixel.stile_pulsante(_schede[k], "acceso" if k == scheda else "sec")
		_schede[k].add_theme_font_size_override("font_size", 18)
	for n in _lista.get_children():
		_lista.remove_child(n)
		n.queue_free()
	_scorri.scroll_vertical = 0
	for voce in dati[scheda]["v"]:
		_voce(voce, 0)


## La voce della scheda aperta che comincia con `parola` (null se non c'e').
func voce_di(parola: String) -> Control:
	var tag: RegEx = RegEx.create_from_string("<[^>]*>")
	for i in _lista.get_child_count():
		var nodo: Control = _lista.get_child(i)
		if tag.sub(str(nodo.get_meta("testo", "")), "", true).strip_edges().to_lower().begins_with(parola.to_lower()):
			return nodo
	return null


## PWA: openGuide(tab,back,key), la parte che evidenzia la voce e la porta in cima.
func _vai_a(parola: String) -> void:
	var nodo: Control = voce_di(parola)
	if nodo == null:
		return
	nodo.modulate = TemaPixel.ACCENT
	for i in 3:   # le voci hanno la loro altezza dopo l'impaginazione
		await get_tree().process_frame
	if is_instance_valid(nodo):
		_scorri.scroll_vertical = int(nodo.position.y)


func _voce(voce: Dictionary, livello: int) -> void:
	var m: MarginContainer = MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", livello * 18)
	m.add_child(TestiManuale.testo_ricco(("• " if livello > 0 else "") + str(voce["x"]), 18 - livello))
	m.set_meta("testo", str(voce["x"]))
	_lista.add_child(m)
	for sotto in voce.get("s", []):
		_voce(sotto, livello + 1)
