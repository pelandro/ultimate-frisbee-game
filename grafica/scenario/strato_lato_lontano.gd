class_name StratoLatoLontano
extends StratoMondo
## Il lato alto del campo, davanti ai cartelloni: telecamere della TV (nel grande stadio quella centrale segue il gioco), la neve spalata contro i cartelloni e i coriandoli alla
## meta delle partite importanti (PWA: farCrew, snowBankH e drawConfetti chiamati da drawStands, 20-ui/23-tribune.js). Sta dopo i cartelloni. Si vede se il bordo alto del campo e'
## sotto la barra (come drawStands).

var bordo: Bordocampo


func _inizia() -> void:
	bordo = Bordocampo.new(scena, DisegnoCampo.new(null, cam_sc))


func _si_vede(cam: CameraPartita) -> int:
	return 1 if cam.oyi > cam.bar else 0


func _firma(_cam: CameraPartita) -> PackedInt32Array:
	var f: PackedInt32Array = PackedInt32Array()
	var g: StatoPartita = scena.g
	var segue: bool = scena.lv >= 5 and g.in_match and g.drill == null   # la telecamera centrale
	var festa: bool = scena.v.get("big") == true and g.mode == "banner"   # i coriandoli
	if segue or festa:
		f.append(int(float(g.tick) * 60.0))
	return f


func _disegna_tutto() -> void:
	bordo.sc = scena
	var y0: int = cam_sc.syw(0.0)
	bordo.squadra_lontana(y0)
	if scena.wx == 2:
		bordo.neve_orizzontale(y0 - 1, 2, 4, 11)   # la neve spalata dal campo, ammucchiata contro i cartelloni: copre le gambe dei cameraman
	if scena.v.get("big") == true and scena.g.mode == "banner":
		bordo.coriandoli(y0 - 16)
