class_name StratoOro
extends Node2D
## La festa dello Stadio d'Oro sul campo alle mete (PWA: la parte mobile di oroField): cornice di luci, riflessi nelle mete, fari, fontane di scintille, fuochi e
## coriandoli. Sta sopra il campo (come nella PWA, prima di cartelloni e giocatori) e si ridisegna a ogni fotogramma solo mentre dura la festa.

var vista: VistaPartita
var _scena: Scena = Scena.new()


func aggiorna() -> void:
	var g: StatoPartita = vista.sim.g
	var attiva: bool = StadioOro.attivo(Stadio.venue_now(g)) and StadioOro.festa(g)
	if attiva or visible:
		visible = attiva
		queue_redraw()


func _draw() -> void:
	if vista == null or vista.sim == null or not visible:
		return
	var cam: CameraPartita = vista.cam
	_scena.p = vista.pittore_strato(self)
	_scena.g = vista.sim.g
	_scena.cam = cam
	StadioOro.campo_festa(_scena, cam.sxw(0.0), cam.sxw(Campo.FIELD_L), cam.syw(0.0), cam.syw(Campo.FIELD_W))
