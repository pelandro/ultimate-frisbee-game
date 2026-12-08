class_name SegniGiocatore
extends Control
## I piccoli segni disegnati accanto a un giocatore: le stelle (anche mezze), la faccina dell'umore, la barra colorata e (solo app) la freccia di tendenza. PWA: starsHTML, moodFace (30-carriera/20-tifosi-umore.js), condBar e barColor
## (50-schermate/01-cruscotto-rosa.js).

const COL_UMORE: Dictionary = {"g": "#ffd23f", "o": "#ff9a3a", "s": "#ff7a5c", "a": "#e03a3a"}
const TESTO_UMORE: Dictionary = {"g": "contento", "o": "così così", "s": "deluso", "a": "arrabbiato"}
const SCURO: Color = Color("#1a1020")
const COL_TENDENZA: Array = ["#ff9a3a", "#ffd23f", "#5fd068"]   # in calo, stabile, in crescita (Tendenza)
## I vertici della stella in un quadrato di lato 10.
const STELLA: Array = [5, 0, 6.2, 3.6, 10, 3.8, 7, 6, 8, 10, 5, 7.6, 2, 10, 3, 6, 0, 3.8, 3.8, 3.6]

var _cosa: String
var _valore: Variant
var limite: float = 0.0   ## sulle barre degli attributi: dove si ferma la crescita (0 = non si sa)


func _init(cosa: String, valore: Variant, misura: Vector2) -> void:
	_cosa = cosa
	_valore = valore
	custom_minimum_size = misura
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func stelle(quante: float) -> SegniGiocatore:
	var s: SegniGiocatore = SegniGiocatore.new("stelle", quante, Vector2(54, 10))
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return s


static func umore(chiave: String) -> SegniGiocatore:
	var s: SegniGiocatore = SegniGiocatore.new("umore", chiave, Vector2(14, 14))
	s.tooltip_text = TESTO_UMORE[chiave]
	return s


## Solo app: la freccia di tendenza (-1 in calo, 0 stabile, 1 in crescita), 14x14 come la faccina dell'umore.
static func tendenza(verso: int, testo: String) -> SegniGiocatore:
	var s: SegniGiocatore = SegniGiocatore.new("tendenza", clampi(verso, -1, 1), Vector2(14, 14))
	s.tooltip_text = testo
	return s


static func barra(valore: float, larghezza: float = 60.0, alta: float = 8.0) -> SegniGiocatore:
	return SegniGiocatore.new("barra", valore, Vector2(larghezza, alta))


## PWA: barColor(st). Dal rosso al verde.
static func colore_barra(v: float) -> Color:
	var h: float = roundf(clampf(v, 0.0, 100.0) * 1.2) / 360.0
	var l: float = 0.45
	var q: float = l + 0.7 * minf(l, 1.0 - l)   # da HSL (saturazione 70%) a HSV
	return Color.from_hsv(h, 2.0 * (1.0 - l / q), q)


func _draw() -> void:
	match _cosa:
		"stelle":
			for i in 5:
				var pieno: float = clampf(float(_valore) - i, 0.0, 1.0)
				_stella(i * 11.0, 10.0, Color("#405c82"))
				if pieno > 0.0:
					_stella(i * 11.0, 10.0 if pieno >= 1.0 else 5.0, TemaPixel.ACCENT)
		"umore":
			draw_rect(Rect2(2, 1, 10, 12), SCURO)
			draw_rect(Rect2(1, 2, 12, 10), SCURO)
			draw_rect(Rect2(2, 2, 10, 10), Color(COL_UMORE[_valore]))
			draw_rect(Rect2(4, 5, 2, 2), SCURO)
			draw_rect(Rect2(8, 5, 2, 2), SCURO)
			match str(_valore):
				"g":
					draw_rect(Rect2(4, 9, 1, 1), SCURO)
					draw_rect(Rect2(5, 10, 4, 1), SCURO)
					draw_rect(Rect2(9, 9, 1, 1), SCURO)
				"o":
					draw_rect(Rect2(4, 10, 6, 1), SCURO)
				_:
					draw_rect(Rect2(4, 10, 1, 1), SCURO)
					draw_rect(Rect2(5, 9, 4, 1), SCURO)
					draw_rect(Rect2(9, 10, 1, 1), SCURO)
					if _valore == "a":
						draw_rect(Rect2(3, 3, 3, 1), SCURO)
						draw_rect(Rect2(8, 3, 3, 1), SCURO)
		"tendenza":
			var v: int = int(_valore)
			var punte: PackedVector2Array
			match v:
				1:
					punte = PackedVector2Array([Vector2(7, 0), Vector2(14, 8), Vector2(10, 8), Vector2(10, 14), Vector2(4, 14), Vector2(4, 8), Vector2(0, 8)])
				-1:
					punte = PackedVector2Array([Vector2(7, 14), Vector2(14, 6), Vector2(10, 6), Vector2(10, 0), Vector2(4, 0), Vector2(4, 6), Vector2(0, 6)])
				_:
					punte = PackedVector2Array([Vector2(14, 7), Vector2(7, 0), Vector2(7, 4), Vector2(0, 4), Vector2(0, 10), Vector2(7, 10), Vector2(7, 14)])
			draw_colored_polygon(punte, Color(COL_TENDENZA[v + 1]))
			punte.append(punte[0])
			draw_polyline(punte, SCURO, 1.0)
		"barra":
			draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
			draw_rect(Rect2(1, 1, (size.x - 2.0) * clampf(float(_valore), 0.0, 100.0) / 100.0, size.y - 2.0), colore_barra(float(_valore)))
			if limite > float(_valore):
				draw_rect(Rect2(1.0 + (size.x - 2.0) * minf(limite, 100.0) / 100.0 - 1.0, 0, 2, size.y), Color.WHITE)


## La stella disegnata, tagliata a `fino` pixel di larghezza (le mezze stelle).
func _stella(x: float, fino: float, c: Color) -> void:
	var punti: PackedVector2Array = PackedVector2Array()
	for i in range(0, STELLA.size(), 2):
		punti.append(Vector2(x + STELLA[i], STELLA[i + 1]))
	if fino >= 10.0:
		draw_colored_polygon(punti, c)
		return
	for pezzo in Geometry2D.intersect_polygons(punti, PackedVector2Array([Vector2(x, 0), Vector2(x + fino, 0), Vector2(x + fino, 10), Vector2(x, 10)])):
		draw_colored_polygon(pezzo, c)
