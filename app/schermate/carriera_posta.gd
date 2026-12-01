class_name SchermataCarrieraPosta
extends GuscioSchermata
## La Posta come schermata a se' (per le prove di impaginazione e per aprirla da sola): il riquadro e' FinestraPosta, che di norma si apre sopra la schermata Partita.

var posta: FinestraPosta


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	ContestoTesti.dichiara(self, Mondo.donne_ora(CarrieraApp.sv))
	add_child(SfondoSchermata.new())
	posta = FinestraPosta.new()
	posta.chiusa.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn"))
	add_child(posta)
