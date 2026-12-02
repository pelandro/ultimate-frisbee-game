class_name StratoLed
extends Node2D
## Il LED che scorre sul parapetto dell'anello superiore (livelli 4-5): strisce di 12 pixel nel colore della squadra di casa e in oro, che corrono a 20 pixel al secondo
## (PWA: concreteStand, 23-tribune.js). E' l'unica cosa delle tribune che cambia a ogni fotogramma: disegnarla qui, con una sola chiamata, evita di ridisegnare
## tutta la scenografia otto volte al secondo. Figlio dello strato della scenografia: ne segue posizione e scala.

const PASSO: int = 24

var padre: StratoScenario
var _tex: ImageTexture
var _chiave: String = ""


func _draw() -> void:
	if padre == null or padre.tribune.led.is_empty() or padre.vista == null or padre.vista.stato == null:
		return
	var led: Dictionary = padre.tribune.led
	var chiave: String = "%s|%s" % [led["home"], led["gold"]]
	if chiave != _chiave:   # la trama: 12 pixel di casa e 12 d'oro, alta 2
		_chiave = chiave
		var im: Image = Image.create_empty(PASSO, 2, false, Image.FORMAT_RGBA8)
		im.fill_rect(Rect2i(0, 0, 12, 2), Pittore.colore(str(led["home"])))
		im.fill_rect(Rect2i(12, 0, 12, 2), Pittore.colore(str(led["gold"])))
		_tex = ImageTexture.create_from_image(im)
	var cam: CameraPartita = padre.cam_sc
	var fase: int = posmod(cam.cx + Scena.ri(float(padre.vista.stato.tick) * 20.0), PASSO)   # le strisce partono da -fase (la PWA: x = -posmod(CX + ri(tick*20), 24))
	draw_texture_rect_region(_tex, Rect2(0, int(led["y"]), cam.vw, 2), Rect2(fase, 0, cam.vw, 2))
