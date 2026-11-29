class_name StratoLatoVicino
extends StratoMondo
## Il lato basso del campo: panchine, staff, segnapunti, cameraman e la neve spalata (PWA: nearSide e drawSideline, 20-ui/24-bordocampo-persone.js e 15-bordocampo.js). Sta prima dei
## cartelloni in basso, che stanno davanti. Si vede se il bordo basso del campo e' sullo schermo (come drawSideline: if(y1>VH)return). Chi segue l'azione (steadicam e carrello,
## dal livello 4) si muove a ogni fotogramma, e cosi' i panchinari che esultano alla meta: la firma lo dice.

var bordo: Bordocampo


func _inizia() -> void:
	bordo = Bordocampo.new(scena, DisegnoCampo.new(null, cam_sc))


func _si_vede(cam: CameraPartita) -> int:
	return 1 if cam.syw(Campo.FIELD_W) <= cam.vh else 0


func _chiave_contesto(g: StatoPartita) -> Array:
	return [g.score[0], g.score[1], g.drill == null]


func _firma(_cam: CameraPartita) -> PackedInt32Array:
	var f: PackedInt32Array = PackedInt32Array()
	var g: StatoPartita = scena.g
	if not (g.in_match and g.drill == null):
		return f
	if scena.lv >= 4:
		f.append(int(float(g.tick) * 20.0))   # steadicam e carrello si muovono lentamente: 20 ridisegni al secondo bastano (a 60 il lato vicino costava piu' di 3 ms a fotogramma sul telefono)
	elif g.mode == "banner" and g.banner != null:
		var bit: int = 0   # chi e' in panchina salta alla meta: un bit per persona
		for t in 2:
			for i in 7:
				bit = (bit << 1) | (1 if (int(g.banner["team"]) == t and sin(float(g.tick) * 11.0 + i) > 0.2) else 0)
		f.append(bit)
	return f


func _disegna_tutto() -> void:
	bordo.sc = scena
	var y1: int = cam_sc.syw(Campo.FIELD_W)
	bordo.lato_vicino(y1)
	if scena.wx == 2:
		bordo.neve_orizzontale(y1 + 13, 3, 6, 23)
