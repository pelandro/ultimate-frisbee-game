class_name FiguraSerie
extends Control
## Una delle tre figure del passo «Le serie» dei Primi passi: su un quadretto di prato, un tuo giocatore fermo e uno che corre con la stella del lancio
## (positiva o negativa) o con gli indicatori della serie atletica. PWA: ppDrawStreaks (50-schermate/14-primi-passi.js), tela 92x37.

const LARGA: int = 92
const ALTA: int = 37
const NOMI: Array[String] = ["Lancio positivo", "Lancio negativo", "Serie atletica"]

static var _disegno: DisegnoOmini = null   # serve solo il suo «puppet»: uno per tutte le figure

var quale: int = 0
var divisa: Dictionary = {}
var aspetto: Dictionary = {}


func _init(i: int, uni: Dictionary, look: Dictionary) -> void:
	quale = i
	divisa = uni
	aspetto = look
	custom_minimum_size = Vector2(LARGA * 2, ALTA * 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var k: float = minf(size.x / LARGA, size.y / ALTA)
	draw_set_transform(Vector2((size.x - LARGA * k) / 2.0, 0.0), 0.0, Vector2(k, k))
	var p: Pittore = Pittore.new(self)
	p.px(0, 0, LARGA, ALTA, "#4b754f")
	for r in range(1, ALTA, 4):
		p.px(0, r, LARGA, 1, "#517d55")
	if quale == 2:
		SerieATerra.atletica(p, 21, 26, 5.0, 0.0, 3.6)
		SerieATerra.atletica(p, 67, 26, 5.0, 0.0, 3.6)
	else:
		SerieATerra.lancio(p, 21, 26, quale == 0)
		SerieATerra.lancio(p, 67, 26, quale == 0)
	if _disegno == null:
		_disegno = DisegnoOmini.new(p, null, null)
	var omini: DisegnoOmini = _disegno
	omini.p = p
	omini.a_ph_corrente = 0.0
	omini.puppet(21, 26, divisa, aspetto, 1, "run", 0.0, 0.0, 0.0, {})
	omini.a_ph_corrente = 3.6
	omini.puppet(67, 26, divisa, aspetto, 1, "run", 3.6, 0.8, 0.0, {})
