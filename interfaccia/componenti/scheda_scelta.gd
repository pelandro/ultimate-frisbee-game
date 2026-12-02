class_name SchedaScelta
extends Button
## Una scheda da toccare con piu' righe dentro (PWA: .ecard, .lgcard, .tteam): un pulsante che si misura sul proprio contenuto.
## Con `bandiera` (id di un campionato) lo sfondo e' la bandiera del paese (PWA: .lgflag).

var contenuto: Container
var _altezza_minima: float = 0.0
var _bandiera: String = ""
var _margini: MarginContainer


func _init(interno: Container = null, bandiera: String = "", margine: Vector2 = Vector2(10, 6), altezza_minima: float = 0.0) -> void:
	contenuto = interno if interno != null else VBoxContainer.new()
	_bandiera = bandiera
	TemaPixel.stile_pulsante(self, "sec")
	if bandiera != "":
		for stato in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.BORDO, 2))
		draw.connect(_disegna_bandiera)
	_altezza_minima = altezza_minima
	custom_minimum_size.y = altezza_minima
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margini = MarginContainer.new()
	_margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lato in ["left", "right"]:
		_margini.add_theme_constant_override("margin_" + lato, int(margine.x))
	for lato in ["top", "bottom"]:
		_margini.add_theme_constant_override("margin_" + lato, int(margine.y))
	add_child(_margini)
	contenuto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margini.add_child(contenuto)
	# Button ignora _get_minimum_size(): l'altezza delle righe diventa la sua misura minima
	_margini.minimum_size_changed.connect(_misura)
	ready.connect(_misura)


## Una riga di testo bianco (con l'ombra sulle bandiere) che va a capo dentro la scheda.
func riga(testo: String, dimensione: int, colore: Color = TemaPixel.INK) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bandiera != "":
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
	contenuto.add_child(l)
	return l


## Chi sa di avere spazio avanzato alza la scheda (resta cosi' anche quando il contenuto cambia).
func alza_altezza_minima(h: float) -> void:
	_altezza_minima = maxf(_altezza_minima, h)
	_misura()


func _misura() -> void:
	custom_minimum_size.y = maxf(_altezza_minima, _margini.get_combined_minimum_size().y)


func _disegna_bandiera() -> void:
	# il pulsante disegna prima il suo riquadro (trasparente), poi arriva questo: i figli (le scritte) restano sopra
	Bandiere.disegna(self, Rect2(Vector2(2, 2), size - Vector2(4, 4)), _bandiera)
