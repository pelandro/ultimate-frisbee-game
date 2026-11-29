class_name StratoFondi
extends StratoMondo
## Il fondo del campo dietro le mete: erba, terra, sentiero, rete, siepe o ringhiera secondo l'impianto, e le cose per terra (zaini e borracce sui campetti, il gazebo della squadra,
## i fotografi in ginocchio negli stadi), con la neve (PWA: drawEnds, 20-ui/24-bordocampo-persone.js e 24b-fondi-campo.js). Statico: si ridisegna solo quando cambia il contesto.
## Sta dopo i cartelloni, come nella PWA (drawEnds viene dopo drawStands e drawSideline).

var bordo: Bordocampo


func _inizia() -> void:
	bordo = Bordocampo.new(scena, DisegnoCampo.new(null, cam_sc))
	soglia_zoom = 0.10   # costa molto (rete, sentiero, terra, siepe: migliaia di rettangoli): durante lo zoom si ridisegna di rado
	attesa_zoom = 20


## Si vede se una delle due mete e' in vista (xs = dove cade, sullo schermo, un punto a 3 m dalla linea di fondo).
func _si_vede(cam: CameraPartita) -> int:
	var sx: int = cam.sxw(-3.0)
	var dx: int = cam.sxw(Campo.FIELD_L + 3.0)
	return 1 if (sx >= -30 or dx <= cam.vw + 30) else 0


func _disegna_tutto() -> void:
	bordo.sc = scena
	bordo.fondi()
