extends Control
## Schermata di avvio provvisoria (tappa M2 del piano): mostra il titolo e l'identità della build.
## Serve a provare che il progetto parte su ogni piattaforma; la vera schermata del titolo arriva con la tappa M6.

@onready var _versione: Label = %Versione


func _ready() -> void:
	_versione.text = Build.descrizione()
