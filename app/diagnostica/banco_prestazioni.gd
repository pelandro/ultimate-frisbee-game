extends Control
## Banco di prova delle prestazioni grafiche (cancello G1 del piano): disegna un carico simile a un fotogramma di partita della PWA
## (misurato: circa 5.000 rettangoli per fotogramma) in due modi e misura quanto costa allo script e quanto dura il fotogramma.
##   immediato  tutto ridisegnato a ogni fotogramma (come la PWA sul canvas)
##   strati     le parti ferme disegnate una volta (campo, tribune), 14 omini ridisegnati solo quando cambiano posa, poche cose a ogni fotogramma
##   cache      come «strati», ma le parti ferme diventano una texture (SubViewport aggiornata una volta): alla GPU arriva un solo quadrato
## I rettangoli sono calcolati prima: si misura solo il costo del disegno, non quello di inventarli.
## Risultati sullo schermo e in user://banco_prestazioni.txt. Si apre dalla schermata di avvio provvisoria o con l'argomento --banco.

const RETT_TOTALI: int = 5000
const RETT_FERMI: int = 3800      # campo, tribune, cartelloni: cambiano raramente
const RETT_OMINO: int = 60        # un omino a pixel
const OMINI: int = 14
const RETT_MOBILI: int = 360      # disco, effetti, pubblico che si muove, HUD sul campo
const SECONDI_PER_MODO: float = 4.0

var _vista: SubViewport
var _uscita: Label
var _modo: String = ""
var _t: float = 0.0
var _fotogrammi: int = 0
var _usec_script: int = 0
var _risultati: Array[String] = []
var _strato_immediato: Node2D
var _strato_fermo: Node2D
var _strato_mobile: Node2D
var _omini: Array[Node2D] = []
var _palette: Array[Color] = []
var _rng: Rng = Rng.new(2026)
var _cache_rett: Dictionary = {}
var _vista_ferma: SubViewport


func _ready() -> void:
	var dim: Dictionary = SchermoPixel.calcola(int(get_viewport_rect().size.x), int(get_viewport_rect().size.y))
	for i in 24:
		_palette.append(Color.from_hsv(_rng.prossimo(), 0.5 + _rng.prossimo() * 0.4, 0.4 + _rng.prossimo() * 0.6))
	var contenitore: SubViewportContainer = SubViewportContainer.new()
	contenitore.stretch = true
	contenitore.stretch_shrink = dim["pxs"]
	contenitore.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenitore.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(contenitore)
	_vista = SubViewport.new()
	_vista.size = Vector2i(dim["vw"], dim["vh"])
	contenitore.add_child(_vista)
	_uscita = Label.new()
	_uscita.position = Vector2(8, 8)
	_uscita.add_theme_color_override("font_color", Color.WHITE)
	add_child(_uscita)
	_risultati.append("Schermo %s, buffer di gioco %dx%d (x%d), %s, %s" % [get_viewport_rect().size, dim["vw"], dim["vh"], dim["pxs"], OS.get_name(), RenderingServer.get_video_adapter_name()])
	_avvia("immediato")


func _nodo_disegno(funzione: Callable) -> Node2D:
	var n: Node2D = Node2D.new()
	n.draw.connect(funzione.bind(n))
	_vista.add_child(n)
	return n


func _avvia(modo: String) -> void:
	for c in _vista.get_children():
		c.queue_free()
	_omini.clear()
	_modo = modo
	_t = 0.0
	_fotogrammi = 0
	_usec_script = 0
	if modo == "immediato":
		_strato_immediato = _nodo_disegno(_disegna_tutto)
	elif modo == "cache":
		# le parti ferme si disegnano una volta in una vista a parte, poi si mostrano come una sola texture
		_vista_ferma = SubViewport.new()
		_vista_ferma.size = _vista.size
		_vista_ferma.render_target_update_mode = SubViewport.UPDATE_ONCE
		_vista.add_child(_vista_ferma)
		var n: Node2D = Node2D.new()
		n.draw.connect(_disegna_fermo.bind(n))
		_vista_ferma.add_child(n)
		var tr: TextureRect = TextureRect.new()
		tr.texture = _vista_ferma.get_texture()
		_vista.add_child(tr)
		for i in OMINI:
			_omini.append(_nodo_disegno(_disegna_omino))
		_strato_mobile = _nodo_disegno(_disegna_mobile)
	else:
		_strato_fermo = _nodo_disegno(_disegna_fermo)
		for i in OMINI:
			var o: Node2D = _nodo_disegno(_disegna_omino)
			_omini.append(o)
		_strato_mobile = _nodo_disegno(_disegna_mobile)


func _elenco(quanti: int, seme: int, area: Vector2) -> Array[Rect2]:
	var chiave: String = "%d|%d|%s" % [quanti, seme, area]
	if not _cache_rett.has(chiave):
		var r: Rng = Rng.new(seme)
		var l: Array[Rect2] = []
		for i in quanti:
			l.append(Rect2(int(r.prossimo() * area.x), int(r.prossimo() * area.y), 1 + int(r.prossimo() * 6), 1 + int(r.prossimo() * 3)))
		_cache_rett[chiave] = l
	return _cache_rett[chiave]


func _rettangoli(n: Node2D, quanti: int, seme: int, area: Vector2) -> void:
	var l: Array[Rect2] = _elenco(quanti, seme, area)
	var np: int = _palette.size()
	var t0: int = Time.get_ticks_usec()
	for i in quanti:
		n.draw_rect(l[i], _palette[i % np])
	_usec_script += Time.get_ticks_usec() - t0


func _disegna_tutto(n: Node2D) -> void:
	_rettangoli(n, RETT_TOTALI, 1 + _fotogrammi % 7, Vector2(_vista.size))


func _disegna_fermo(n: Node2D) -> void:
	_rettangoli(n, RETT_FERMI, 3, Vector2(_vista.size))


func _disegna_omino(n: Node2D) -> void:
	_rettangoli(n, RETT_OMINO, 11 + (_fotogrammi / 6) % 6, Vector2(12, 20))


func _disegna_mobile(n: Node2D) -> void:
	_rettangoli(n, RETT_MOBILI, 5 + _fotogrammi % 5, Vector2(_vista.size))


func _process(delta: float) -> void:
	if _modo == "":
		return
	_t += delta
	_fotogrammi += 1
	if _modo == "immediato":
		_strato_immediato.queue_redraw()
	else:
		for i in _omini.size():
			var o: Node2D = _omini[i]
			o.position = Vector2(40 + (i * 37 + _fotogrammi) % maxi(1, _vista.size.x - 80), 50 + (i * 23) % maxi(1, _vista.size.y - 80))
			if _fotogrammi % 6 == 0:   # cambio di posa: sei fotogrammi di corsa al secondo circa, come gli omini della PWA
				o.queue_redraw()
		_strato_mobile.queue_redraw()
	_uscita.text = "%s · %d fotogrammi · %.1f FPS" % [_modo, _fotogrammi, _fotogrammi / maxf(_t, 0.001)]
	if _t >= SECONDI_PER_MODO:
		var riga: String = "%-9s %6.1f FPS · fotogramma %5.2f ms · script di disegno %5.2f ms per fotogramma" % [_modo, _fotogrammi / _t, 1000.0 * _t / _fotogrammi, _usec_script / 1000.0 / _fotogrammi]
		_risultati.append(riga)
		if _modo == "immediato":
			_avvia("strati")
		elif _modo == "strati":
			_avvia("cache")
		else:
			_modo = ""
			var testo: String = "\n".join(_risultati)
			_uscita.text = testo
			var f: FileAccess = FileAccess.open("user://banco_prestazioni.txt", FileAccess.WRITE)
			f.store_string(testo + "\n")
			f.close()
			if OS.get_cmdline_user_args().has("--esci"):
				get_tree().quit()
