class_name SchermataGuida
extends GuscioSchermata
## La Guida a schede (PWA: openGuide, 50-schermate/05-avvisi-opzioni-guida-pausa.js; testi di 20-html/07-guida.html). Si apre dal titolo come schermata
## e dalla pausa di una partita come riquadro sopra il campo (`sovrapposta`): in quel caso «Chiudi» la toglie senza cambiare scena, altrimenti torna al titolo.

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
var _righe: CostruzioneProgressiva
var _versione: int = 0
static var _voci_per_scheda: Dictionary[int, Array] = {}
static var _tag: RegEx = RegEx.create_from_string("<[^>]*>")


func _ready() -> void:
	ContestoTesti.dichiara(self, false)   # la Guida resta com'e' scritta (PWA: FEM_EXCLUDE)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_riquadro()
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	corpo.add_child(riga)
	var dati: Array = TestiManuale.schede_guida()
	for i in dati.size():
		var b: Button = TemaPixel.pulsante(str(dati[i]["t"]), "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			chiave = ""
			mostra(i))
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
	_righe = CostruzioneProgressiva.new()
	_righe.completata.connect(_finita)
	add_child(_righe)
	mostra(apri_scheda)
	apri_scheda = 0


func mostra(i: int) -> void:
	_versione += 1
	var dati: Array = TestiManuale.schede_guida()
	scheda = clampi(i, 0, dati.size() - 1)
	for k in _schede.size():
		TemaPixel.stile_pulsante(_schede[k], "acceso" if k == scheda else "sec")
		_schede[k].add_theme_font_size_override("font_size", 18 if Traduttore.lingua == "it" else 15)   # in francese e tedesco le sette schede ci devono stare
		_schede[k].custom_minimum_size.y = 32
	for n in _lista.get_children():
		_lista.remove_child(n)
		n.queue_free()
	_scorri.scroll_vertical = 0
	if not _voci_per_scheda.has(scheda):
		var nuove: Array[Array] = []
		for voce in dati[scheda]["v"]:
			_elenca(nuove, voce, 0)
		_voci_per_scheda[scheda] = nuove
	var voci: Array = _voci_per_scheda[scheda]
	_righe.avvia(voci.size(), func(k: int) -> bool:
		_voce(voci[k][0], voci[k][1])
		return true, 6)


func _elenca(voci: Array[Array], voce: Dictionary, livello: int) -> void:
	voci.append([voce, livello])
	for sotto in voce.get("s", []):
		_elenca(voci, sotto, livello + 1)


func _finita() -> void:
	if chiave != "":
		var parola: String = chiave
		chiave = ""
		_vai_a(parola)


## La voce della scheda aperta che comincia con `parola` (null se non c'e').
func voce_di(parola: String) -> Control:
	for i in _lista.get_child_count():
		var nodo: Control = _lista.get_child(i)
		if _tag.sub(str(nodo.get_meta("testo", "")), "", true).strip_edges().to_lower().begins_with(parola.to_lower()):
			return nodo
	return null


## PWA: openGuide, la finestra (.gpanel): sul titolo c'e' lo stadio dietro il velo, in partita e in carriera si vede quello che c'era.
## In alto a destra «Guida passo passo» (solo fuori dalla partita) e «Chiudi».
func _riquadro() -> void:
	if not sovrapposta:
		add_child(SfondoStadio.new())
		var audio: Node = get_node_or_null("/root/Audio")
		if audio != null:
			audio.sincronizza("home")
	add_child(TemaPixel.velo())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, Layout.margine(lato) + 6)
	add_child(m)
	var pan: PanelContainer = TemaPixel.pannello()
	m.add_child(pan)
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 6)
	pan.add_child(corpo)
	var testata: HBoxContainer = HBoxContainer.new()
	testata.add_theme_constant_override("separation", 10)
	corpo.add_child(testata)
	var t: Label = TemaPixel.titolo("Guida")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testata.add_child(t)
	if not sovrapposta:
		var passo: Button = TemaPixel.pulsante("Guida passo passo", "sec")
		passo.add_theme_font_size_override("font_size", 18)
		passo.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/tutorial.tscn"))
		testata.add_child(passo)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(_chiudi)
	testata.add_child(chiudi)


func _chiudi() -> void:
	if sovrapposta:
		chiusa.emit()
		queue_free()
	else:
		Navigazione.apri("res://app/main.tscn")


## PWA: openGuide(tab,back,key), la parte che evidenzia la voce e la porta in cima.
func _vai_a(parola: String) -> void:
	var versione: int = _versione
	var nodo: Control = voce_di(parola)
	if nodo == null:
		return
	nodo.modulate = TemaPixel.ACCENT
	for i in 3:   # le voci hanno la loro altezza dopo l'impaginazione
		await get_tree().process_frame
	if versione == _versione and is_instance_valid(nodo):
		_scorri.scroll_vertical = int(nodo.position.y)


func _voce(voce: Dictionary, livello: int) -> void:
	var m: MarginContainer = MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", livello * 18)
	m.add_child(TestiManuale.testo_ricco(str(voce["x"]), 18 - livello, TemaPixel.INK, "• " if livello == 0 else "◦ "))
	m.set_meta("testo", str(voce["x"]))
	_lista.add_child(m)
