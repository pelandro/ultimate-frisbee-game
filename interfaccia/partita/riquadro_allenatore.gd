class_name RiquadroAllenatore
extends PanelContainer
## Il riquadro dell'allenatore, in alto al centro durante l'allenamento: titolo a pixel, spiegazione e obiettivo, largo quanto il testo. PWA: #coach (04-carriera-e-pannelli.css).

const MASSIMO: float = 560.0
const DIMENSIONI: Array[int] = [9, 18, 19]

var _righe: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color.BLACK
	st.border_color = Color.WHITE
	st.set_border_width_all(2)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 1
	st.shadow_offset = Vector2(3, 3)
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 6.0
	st.content_margin_bottom = 7.0
	add_theme_stylebox_override("panel", st)
	var v: VBoxContainer = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	for i in 3:
		var l: Label = TemaPixel.etichetta("", DIMENSIONI[i], [TemaPixel.ACCENT, Color.WHITE, TemaPixel.GOOD][i], i == 0)
		l.add_theme_constant_override("line_spacing", -3)
		l.uppercase = i == 0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		_righe.append(l)


## Titolo, spiegazione e obiettivo (una riga vuota sparisce); `schermo` e' la larghezza disponibile.
func mostra(testi: Array, schermo: float) -> void:
	var tetto: float = minf(MASSIMO, schermo * 0.62) - 28.0
	var largo: float = 0.0
	var cambiato: bool = false
	for i in 3:
		var l: Label = _righe[i]
		var t: String = str(testi[i])
		cambiato = cambiato or l.text != t
		l.text = t
		l.visible = t != ""
		var scritta: String = tr(t).to_upper() if l.uppercase else tr(t)
		largo = maxf(largo, l.get_theme_font("font").get_string_size(scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, DIMENSIONI[i]).x)
	if not cambiato:
		return
	var a_capo: bool = largo > tetto
	for l in _righe:   # a capo solo se serve: un'etichetta che va a capo senza larghezza misurerebbe un'altezza enorme
		l.custom_minimum_size.x = tetto if a_capo else 0.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if a_capo else TextServer.AUTOWRAP_OFF
	_sistema.call_deferred(schermo)


## Dopo l'impaginazione: alto e largo quanto il testo, al centro.
func _sistema(schermo: float) -> void:
	reset_size()
	position = Vector2(floorf((schermo - size.x) / 2.0), 33.0)
