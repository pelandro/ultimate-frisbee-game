class_name SchermataCoppa
extends Control
## La festa del titolo a tutto schermo: il disegno a pixel di ScenaCoppa, titolo e squadra in alto, «Continua» in basso a destra, la canzoncina.
## Il risultato e' gia' registrato: qui non cambia nulla. PWA: openCupScene, cupFit, cupNext (50-schermate/32-alza-coppa.js), 10-css/21-celebrazioni.css.

signal chiusa

## «Riduci animazioni»: un solo fotogramma, a coppa alzata.
var ridotta: bool = false
var scena: ScenaCoppa
var tempo: float = 0.0
var larghezza: int = 256

var _dati: Dictionary
var _vista: SubViewport
var _tela: Node2D
var _quadro: TextureRect
var _titolo: Label
var _squadra: Label
var _avanti: Button


func _init(dati: Dictionary) -> void:
	_dati = dati


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = Color("#0b1430")
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	_vista = SubViewport.new()
	_vista.size = Vector2i(larghezza, ScenaCoppa.ALTO)
	_vista.disable_3d = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_vista)
	_tela = Node2D.new()
	_vista.add_child(_tela)
	scena = ScenaCoppa.new(_dati, _tela)
	_tela.draw.connect(func() -> void: scena.disegna(larghezza, tempo))
	_quadro = TextureRect.new()
	_quadro.texture = _vista.get_texture()
	_quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_quadro)
	var margini: MarginContainer = MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(margini)
	add_child(margini)
	var colonna: VBoxContainer = VBoxContainer.new()
	margini.add_child(colonna)
	_titolo = _scritta(str(_dati["titolo"]).to_upper(), TemaPixel.ACCENT)
	colonna.add_child(_titolo)
	_squadra = _scritta(str(_dati["team"]), Color.WHITE)
	colonna.add_child(_squadra)
	var vuoto: Control = Control.new()
	vuoto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonna.add_child(vuoto)
	_avanti = TemaPixel.pulsante("Continua", "go")
	_avanti.custom_minimum_size = Vector2(150, 44)
	_avanti.size_flags_horizontal = Control.SIZE_SHRINK_END
	_avanti.pressed.connect(chiudi)
	colonna.add_child(_avanti)
	resized.connect(_adatta)
	_adatta()
	ridotta = ridotta or Animazioni.ridotto()
	if ridotta:
		tempo = SquadraCoppa.STILL
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.festa(bool(_dati["fem"]))   # la canzoncina della vittoria parte adesso


func _scritta(testo: String, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 14, colore, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


## La larghezza del disegno e la grandezza delle scritte seguono lo schermo. PWA: cupFit(), clamp(14px,5.4vh,28px) e clamp(9px,2.8vh,14px).
func _adatta() -> void:
	larghezza = ScenaCoppa.larghezza(size.x, size.y)
	_vista.size = Vector2i(larghezza, ScenaCoppa.ALTO)
	if RegolePwa.solo_pwa:
		_titolo.add_theme_font_size_override("font_size", int(clampf(size.y * 0.036, 10.0, 20.0)))   # il carattere a pixel e' largo: circa 0,7 dei px della web
		_squadra.add_theme_font_size_override("font_size", int(clampf(size.y * 0.021, 7.0, 11.0)))
	else:
		# solo app: titolo e squadra piu' grandi (su un telefono in orizzontale erano 14 e 8 px, quasi illeggibili sopra la festa)
		_titolo.add_theme_font_size_override("font_size", int(clampf(size.y * 0.06, 12.0, 34.0)))
		_squadra.add_theme_font_size_override("font_size", int(clampf(size.y * 0.036, 9.0, 20.0)))
	_tela.queue_redraw()


func _process(dt: float) -> void:
	if ridotta:
		return
	tempo += dt
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:   # con l'audio il tempo e' quello della musica, cosi' il balletto resta a tempo
		var t: float = audio.festa_t()
		if t >= 0.0:
			tempo = t
	_tela.queue_redraw()


## «Continua»: la musica del menu torna e chi ha aperto la festa va avanti.
func chiudi() -> void:
	if is_queued_for_deletion():
		return
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")
	queue_free()
	chiusa.emit()
