class_name IndizioScorrimento
extends Control
## Il segno che una lista continua sotto il bordo: una sfumatura scura in fondo alla lista con una freccetta verso il basso. Si vede solo se c'e' altro
## sotto e sparisce quando si arriva in fondo. Lo aggiunge a ogni lista che scorre in verticale l'autoload «Scorrimento».
## E' un figlio «top_level» della lista: i contenitori non lo impaginano e la lista continua ad avere un solo contenuto. Si ridisegna solo quando la lista
## scorre o cambia misura (niente lavoro a ogni fotogramma).

const ALTEZZA: float = 34.0
const SCURO: Color = Color(0.05, 0.07, 0.12, 0.55)
## Pixel di contenuto nascosto sotto i quali non vale la pena segnalarlo (un bordo o un'ombra).
const MARGINE_FONDO: float = 16.0

var _lista: ScrollContainer


static func aggiungi(id: int) -> void:
	var lista: ScrollContainer = instance_from_id(id) as ScrollContainer
	if lista == null or not lista.is_inside_tree() or lista.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return
	var i: IndizioScorrimento = IndizioScorrimento.new()
	i._lista = lista
	lista.add_child(i, false, Node.INTERNAL_MODE_BACK)   # interno: chi cerca i figli della lista non lo vede


func _ready() -> void:
	name = "indizio_scorrimento"
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.resized.connect(_aggiorna)
	_lista.item_rect_changed.connect(_aggiorna)
	_lista.visibility_changed.connect(_aggiorna)
	var barra: VScrollBar = _lista.get_v_scroll_bar()
	barra.value_changed.connect(func(_v: float) -> void: _aggiorna())
	barra.changed.connect(_aggiorna)   # il contenuto e' cresciuto o calato
	_aggiorna.call_deferred()


func _aggiorna() -> void:
	if not is_instance_valid(_lista):
		return
	var barra: VScrollBar = _lista.get_v_scroll_bar()
	var resta: float = barra.max_value - barra.page - barra.value
	var serve: bool = _lista.is_visible_in_tree() and resta > MARGINE_FONDO and _lista.size.y > ALTEZZA * 3.0
	if serve:
		var r: Rect2 = _lista.get_global_rect()
		global_position = Vector2(r.position.x, r.end.y - ALTEZZA)
		size = Vector2(r.size.x, ALTEZZA)
	if visible != serve:
		visible = serve
	elif serve:
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(SCURO, 0.0), Color(SCURO, 0.0), SCURO, SCURO]))
	# la freccetta: un triangolo giallo come gli accenti del gioco, con il bordo scuro
	var cx: float = roundf(w / 2.0)
	var y: float = h - 15.0
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 13, y - 2), Vector2(cx + 13, y - 2), Vector2(cx, y + 12)]), Color(0, 0, 0, 0.75))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 10, y), Vector2(cx + 10, y), Vector2(cx, y + 9)]), TemaPixel.ACCENT)
