class_name PittoreMuto
extends Pittore
## Un Pittore che non disegna niente: serve a «provare» un disegno a vuoto per sapere quali sprite servono (le scene laterali calcolano gli omini in parallelo prima di disegnare).


func _init() -> void:
	super(null)


func px(_x: float, _y: float, _w: float, _h: float, _c: String) -> void:
	pass


func rett(_x: float, _y: float, _w: float, _h: float, _c: Color) -> void:
	pass


func pline(_x0f: float, _y0f: float, _x1f: float, _y1f: float, _c: String, _t: int = 1, _dash: int = 0) -> void:
	pass


func pring(_cxf: float, _cyf: float, _rx: float, _ry: float, _c: String, _t: int = 1, _dash: int = 0, _a0: Variant = null, _a1: Variant = null) -> void:
	pass


func pell(_cxf: float, _cyf: float, _rxf: float, _ryf: float, _c: String) -> void:
	pass


func immagine(_tex: Texture2D, _x: float, _y: float, _alfa: float = 1.0) -> void:
	pass


func immagine_scalata(_tex: Texture2D, _x: float, _y: float, _w: float, _h: float, _alfa: float = 1.0) -> void:
	pass


func ptext(_txt: String, _x: float, _y: float, _o: Dictionary = {}) -> int:
	return 0


func pbox(_xf: float, _yf: float, _w: float, _h: float, _bg: String, _bd: String = "") -> void:
	pass
