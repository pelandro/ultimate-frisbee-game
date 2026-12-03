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
	# il resto sta dietro «Altro», che si apre e si chiude
	var menu: Control = radice.find_child("menu_altro", true, false) as Control
	var altro: Button = radice.find_child("altro", true, false) as Button
	ok("il menu «Altro» parte chiuso", menu != null and altro != null and not menu.visible)
	if menu != null and altro != null:
		altro.pressed.emit()
		var dentro: Array = menu.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
		ok("«Altro» si apre con tutte le voci", menu.visible and ["Guida", "Amministrazione", "Impostazioni"].all(func(v: String) -> bool: return dentro.has(v)) and not dentro.has("Guida passo passo") and menu.find_child("musica", true, false) != null, str(dentro))
		altro.pressed.emit()
		ok("«Altro» si richiude", not menu.visible)
	radice.queue_free()
	await albero.process_frame


func test_lo_stadio_del_titolo_viene_liberato() -> void:
	var riferimenti: Array[WeakRef] = []
	var solo_scenario: bool = true
	for i in 3:
		var sfondo: SfondoStadio = SfondoStadio.new()
		albero.root.add_child(sfondo)
		solo_scenario = solo_scenario and sfondo._vista.sim == null and sfondo._vista.omini == null
		riferimenti.append(weakref(sfondo._stato))
		sfondo.queue_free()
		await albero.process_frame
	ok("lo sfondo del titolo crea solo gli strati di scenario", solo_scenario)
	ok("chiudere ripetutamente il titolo libera lo stato dello scenario",
		riferimenti.all(func(r: WeakRef) -> bool: return r.get_ref() == null))
