extends Collaudo
## La scheda «Comandi» delle Impostazioni (PWA: 05-input-impostazioni.js, 06-diagnostica-mira.js): sensibilita' del lancio, dimensione e posizione
## dei pulsanti di gioco si scelgono, restano salvate e la partita le usa.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## PWA: tbPx, defCenter, btnCenter. I posti predefiniti e quelli scelti, sempre dentro lo schermo.
func test_posto_e_dimensione_dei_pulsanti() -> void:
	var vista: Vector2 = Vector2(844, 390)
	var tb: float = PulsanteGioco.lato(vista.y)
	ok("«medi» e' la misura di prima, le altre sono in scala", tb == 54.0 and PulsanteGioco.lato(vista.y, 0) == 46.0 and PulsanteGioco.lato(vista.y, 4) == 62.0, str(tb))
	var scatto: Vector2 = PulsanteGioco.centro("sprint", vista, tb, {})
	var blocco: Vector2 = PulsanteGioco.centro("throw", vista, tb, {})
	var tuffo: Vector2 = PulsanteGioco.centro("hammer", vista, tb, {})
	ok("scatto nell'angolo, poi handblock e tuffo a sinistra", scatto == Vector2(793, 351) and blocco == Vector2(727, 351) and tuffo == Vector2(663, 351), "%s %s %s" % [scatto, blocco, tuffo])
	ok("un posto scelto vale in frazioni dello schermo", PulsanteGioco.centro("sprint", vista, tb, {"sprint": [0.5, 0.5]}) == Vector2(422, 195))
	ok("e non esce mai dallo schermo", PulsanteGioco.centro("sprint", vista, tb, {"sprint": [1, 0]}) == Vector2(815, 29))


func test_scheda_comandi() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = (imp.valori as Dictionary).duplicate(true)
	var dove: String = imp.percorso
	imp.percorso = "user://prova_comandi.json"
	SchermataImpostazioni.scheda = "ctl"
	var s: Control = (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate()
	albero.root.add_child(s)
	await albero.process_frame
	(s.find_child("sensibilita_3", true, false) as Button).pressed.emit()
	await albero.process_frame
	(s.find_child("pulsanti_4", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la scelta resta salvata", int(imp.ottieni("sensibilita")) == 3 and int(imp.ottieni("pulsanti")) == 4)
	(s.find_child("sposta_pulsanti", true, false) as Button).pressed.emit()
	await albero.process_frame
	var editor: EditorPulsanti = s.find_child("editor_pulsanti", true, false) as EditorPulsanti
	ok("«Sposta i pulsanti» apre l'editor con i tre pulsanti", editor != null and editor.find_child("posto_hammer", true, false) != null
			and editor.find_child("posto_throw", true, false) != null and editor.find_child("posto_sprint", true, false) != null)
	if editor != null:
		editor.sposta("sprint", editor.size * Vector2(0.25, 0.5))
		ok("il pulsante spostato si salva in frazioni", (imp.ottieni("posizioni") as Dictionary).get("sprint") == [0.25, 0.5], str(imp.ottieni("posizioni")))
		var riletto: ServizioImpostazioni = ServizioImpostazioni.new()
		riletto.percorso = imp.percorso
		riletto.carica()
		ok("e si rilegge dal file", PulsanteGioco.centro("sprint", Vector2(800, 400), 54.0, riletto.ottieni("posizioni")) == Vector2(200, 200), str(riletto.ottieni("posizioni")))
		riletto.free()
		(editor.find_child("ripristina", true, false) as Button).pressed.emit()
		ok("«Ripristina» torna al posto predefinito", (imp.ottieni("posizioni") as Dictionary).is_empty())
		(editor.find_child("fatto", true, false) as Button).pressed.emit()
		await albero.process_frame
		ok("«Fatto» chiude l'editor", s.find_child("editor_pulsanti", true, false) == null)
	s.queue_free()
	await albero.process_frame
	SchermataImpostazioni.scheda = "game"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_comandi.json"))
	imp.percorso = dove
	imp.valori = prima


## PWA: UZ_STEP. La grandezza dell'interfaccia: quattro scelte, senza far uscire le schermate dallo schermo.
func test_dimensione_dell_interfaccia() -> void:
	var tablet: Vector2 = Vector2(1100, 600)
	var telefono: Vector2 = Vector2(866, 390)
	ok("piu' piccola e automatica ovunque", ServizioImpostazioni.ingrandimento(0, telefono) == 0.75 and ServizioImpostazioni.ingrandimento(1, telefono) == 1.0)
	ok("su uno schermo grande si ingrandisce quanto scelto", ServizioImpostazioni.ingrandimento(2, tablet) == 1.25 and ServizioImpostazioni.ingrandimento(3, tablet) == 1.5)
	var molto: float = ServizioImpostazioni.ingrandimento(3, telefono)
	ok("sul telefono «molto piu' grande» si ferma dove le schermate stanno ancora", molto > 1.25 and molto < 1.3 and telefono.y / molto >= 304.9, str(molto))
	ok("uno schermo gia' stretto non si rimpicciolisce", ServizioImpostazioni.ingrandimento(2, Vector2(600, 300)) == 1.0)
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = (imp.valori as Dictionary).duplicate(true)
	var dove: String = imp.percorso
	imp.percorso = "user://prova_comandi.json"
	imp.imposta("interfaccia", 0)
	ok("la scelta si applica subito", is_equal_approx(albero.root.content_scale_factor, 0.75), str(albero.root.content_scale_factor))
	imp.imposta("interfaccia", 1)
	ok("e si torna indietro", is_equal_approx(albero.root.content_scale_factor, 1.0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_comandi.json"))
	imp.percorso = dove
	imp.valori = prima
