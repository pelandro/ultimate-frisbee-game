extends Collaudo
## Smoke test: la scena di avvio si istanzia, entra nell'albero e mostra il menu e l'identità della build.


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
	var etichette: Array = radice.find_children("*", "Label", true, false)
	var versione: Label = null
	var voci: Array[String] = []
	for e in etichette:
		var l: Label = e as Label
		if l.text.begins_with("Versione "):
			versione = l
		voci.append(l.text)
	ok("c'è la versione", versione != null)
	if versione != null:
		uguale("la versione mostrata è quella dell'autoload Build", "Versione " + albero.root.get_node("Build").descrizione(), versione.text)
		ok("la versione dice di che build si tratta", versione.text.begins_with("Versione v0.") or versione.text.begins_with("Versione v1."), versione.text)
	ok("il menu ha la partita veloce e le impostazioni", voci.has("Partita veloce") and radice.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text == "Impostazioni"))
	radice.queue_free()
	await albero.process_frame
