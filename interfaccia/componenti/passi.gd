class_name Passi
extends HBoxContainer
## «1 Campionato · 2 Squadra · 3 Allenatore» in alto a destra nella carriera nuova (PWA: .steps, 10-css/10-carriera-ui.css).

const NOMI: Array = ["Campionato", "Squadra", "Allenatore"]


## Sotto questa larghezza (unita' logiche) resta il nome del solo passo in corso (PWA: .steps em nascosti sugli schermi stretti).
const LARGHEZZA_NOMI: float = 900.0

var _nomi: Array[Label] = []
var _ora: int = 1


## `ora`: il passo in corso (da 1); quelli prima sono fatti.
func _init(ora: int = 1) -> void:
	_ora = ora
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in NOMI.size():
		var n: int = i + 1
		var box: PanelContainer = PanelContainer.new()
		box.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.ACCENT if n == ora else Color("#304564"), Color.BLACK, 2, Vector2(7, 2)))
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 5)
		box.add_child(r)
		var chip: PanelContainer = PanelContainer.new()
		var fondo: Color = Color.WHITE if n == ora else (TemaPixel.GOOD if n < ora else TemaPixel.CHIP)
		chip.add_theme_stylebox_override("panel", TemaPixel.riquadro(fondo, Color.BLACK, 2, Vector2(4, 1)))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var numero: Label = TemaPixel.etichetta(str(n), 10, Color("#2e4361") if n == ora else (Color("#06240f") if n < ora else Color.WHITE), true)
		chip.add_child(numero)
		r.add_child(chip)
		var nome: Label = TemaPixel.etichetta(NOMI[i], 19, Color("#2e4361") if n == ora else (Color("#9fe3b3") if n < ora else Color("#c5d1df")))
		_nomi.append(nome)
		r.add_child(nome)
		add_child(box)
	ready.connect(_adatta)


func _adatta() -> void:
	var larga: bool = get_viewport_rect().size.x >= LARGHEZZA_NOMI or Traduttore.lingua == "it" and get_viewport_rect().size.x >= 840.0
	var stretta: bool = get_viewport_rect().size.x < 760.0
	for i in _nomi.size():
		_nomi[i].visible = larga or (i + 1 == _ora and not stretta)
