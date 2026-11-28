extends Collaudo
## Smoke test: la scena di avvio si istanzia, entra nell'albero e mostra titolo e identità della build.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_la_scena_di_avvio_parte() -> void:
	var scena: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
	ok("la scena si carica", scena != null)
	if scena == null:
		return
	var radice: Control = scena.instantiate() as Control
	albero.root.add_child(radice)
	await albero.process_frame
	var titolo: Label = radice.get_node_or_null("Titolo") as Label
	var versione: Label = radice.get_node_or_null("%Versione") as Label
	ok("c'è il titolo", titolo != null and titolo.text == "Pixel Ultimate")
	ok("c'è la versione", versione != null)
	if versione != null:
		uguale("la versione mostrata è quella dell'autoload Build", albero.root.get_node("Build").descrizione(), versione.text)
		ok("la versione dice di che build si tratta", versione.text.begins_with("v0.") or versione.text.begins_with("v1."), versione.text)
	radice.queue_free()
	await albero.process_frame
