extends Collaudo
## Il buffer a pixel: ingrandimento intero deciso sui pixel veri dello schermo, come resize() della PWA.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_per_riquadro() -> void:
	# telefono in orizzontale 2340x1080: Godot ha 390 unita' di altezza (scala 2,769); la web con 1080 pixel veri usa PXS 5 e 468x216
	var scala: float = 1080.0 / 390.0
	var t: Dictionary = SchermoPixel.per_riquadro(Vector2(2340.0 / scala, 390.0), scala)
	ok("sul telefono i pixel di gioco sono interi sui pixel veri", t["pxs"] == 5 and t["vw"] == 468 and t["vh"] == 216 and is_equal_approx(float(t["k"]) * scala, 5.0), str(t))
	var d: Dictionary = SchermoPixel.per_riquadro(Vector2(866, 390), 2.0)
	ok("come la web a 866x390 con densita' 2: PXS 3 e buffer 578x260", d["pxs"] == 3 and d["vw"] == 578 and d["vh"] == 260, str(d))
