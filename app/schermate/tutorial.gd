class_name SchermataTutorial
extends GuscioSchermata
## Il tutorial completo: capitoli, lezioni brevi e lezioni gia' lette. PWA: tutRender, openTut, openTutLesson (50-schermate/21-tutorial.js).
## E' solo interfaccia: non cambia nessuna regola del gioco.

## Dove aprire la schermata (vale una volta): id del capitolo e della lezione; vuoti = l'indice dei capitoli.
static var apri_capitolo: String = ""
static var apri_lezione: String = ""
## La schermata a cui torna «Indietro» (vale una volta); vuoto = il titolo.
static var ritorno: String = ""

var capitolo: String = ""
var lezione: String = ""
var _azzera_armato: bool = false
var _scorri: ScrollContainer
var _lista: VBoxContainer
var _piede: HBoxContainer


func _ready() -> void:
	TestiManuale.carica()
	capitolo = apri_capitolo
	lezione = apri_lezione
	apri_capitolo = ""
	apri_lezione = ""
	costruisci("Tutorial completo", ritorno if ritorno != "" else "res://app/main.tscn")
	ritorno = ""
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	_scorri.add_child(_lista)
	_piede = HBoxContainer.new()
	_piede.alignment = BoxContainer.ALIGNMENT_CENTER
	_piede.add_theme_constant_override("separation", 10)
	corpo.add_child(_piede)
	mostra(capitolo, lezione)


func _capitolo(id: String) -> Variant:
	for c in TestiManuale.capitoli():
		if c["id"] == id:
			return c
	return null


## PWA: tutRender(). Senza capitolo: l'indice; senza lezione: l'elenco del capitolo.
func mostra(ch: String = "", ls: String = "") -> void:
	var c: Variant = _capitolo(ch)
	var i: int = -1
	if c != null:
		for k in (c["les"] as Array).size():
			if c["les"][k]["id"] == ls:
				i = k
	capitolo = ch if c != null else ""
	lezione = ls if i >= 0 else ""
	_azzera_armato = false
	for n in _lista.get_children() + _piede.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	_scorri.scroll_vertical = 0
	if i >= 0:
		_pagina_lezione(c, i)
	elif c != null:
		_pagina_capitolo(c)
	else:
		_pagina_indice()


func _bottone(testo: String, tipo: String, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.pressed.connect(azione)
	_piede.add_child(b)
	return b


func _voce(testo: String, tipo: String, azione: Callable) -> void:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(azione)
	_lista.add_child(b)


func _pagina_lezione(c: Dictionary, i: int) -> void:
	var l: Dictionary = c["les"][i]
	imposta_titolo(str(l["t"]))
	TestiManuale.segna(str(l["id"]))   # aprirla vale come averla letta
	_lista.add_child(TestiManuale.testo_ricco("%s · lezione %d di %d%s" % [c["t"], i + 1, (c["les"] as Array).size(), " · " + str(l["w"]) if l.has("w") else ""], 16, TemaPixel.MUTE))
	for blocco in l["b"]:
		if blocco is Array:
			for voce in blocco:
				_lista.add_child(TestiManuale.testo_ricco("• " + str(voce)))
		else:
			_lista.add_child(TestiManuale.testo_ricco(str(blocco)))
	if l.has("tip"):
		var pan: PanelContainer = TemaPixel.pannello()
		pan.mouse_filter = Control.MOUSE_FILTER_PASS
		pan.add_child(TestiManuale.testo_ricco("<b>Trucco.</b> " + str(l["tip"])))
		_lista.add_child(pan)
	var tutte: Array = TestiManuale.lezioni()
	var qui: int = 0
	for k in tutte.size():
		if tutte[k]["l"]["id"] == l["id"]:
			qui = k
	var prima: Variant = tutte[qui - 1] if qui > 0 else null
	var dopo: Variant = tutte[qui + 1] if qui + 1 < tutte.size() else null
	var p: Button = _bottone("‹ Prima", "sec", func() -> void: mostra(prima["c"]["id"], prima["l"]["id"]))
	p.disabled = prima == null
	_bottone("Elenco", "sec", func() -> void: mostra(c["id"]))
	var avanti: String = "Fine" if dopo == null else ("Dopo ›" if dopo["c"]["id"] == c["id"] else "Capitolo dopo ›")
	_bottone(avanti, "go", func() -> void:
		if dopo == null:
			mostra()
		else:
			mostra(dopo["c"]["id"], dopo["l"]["id"]))


func _pagina_capitolo(c: Dictionary) -> void:
	imposta_titolo(str(c["t"]))
	_lista.add_child(TestiManuale.testo_ricco(str(c["intro"]), 18, TemaPixel.MUTE))
	for k in (c["les"] as Array).size():
		var l: Dictionary = c["les"][k]
		var letta: bool = TestiManuale.lette.has(l["id"])
		_voce("%s  %s" % ["✓" if letta else str(k + 1), l["t"]], "sec", func() -> void: mostra(c["id"], l["id"]))
	_bottone("‹ Tutti i capitoli", "sec", func() -> void: mostra())


func _pagina_indice() -> void:
	imposta_titolo("Tutorial completo")
	var tutte: Array = TestiManuale.lezioni()
	var fatte: int = 0
	var prossima: Variant = null
	for x in tutte:
		if TestiManuale.lette.has(x["l"]["id"]):
			fatte += 1
		elif prossima == null:
			prossima = x
	var testa: String = ("Hai letto %d lezioni su %d." % [fatte, tutte.size()]) if fatte > 0 else ("%d lezioni brevi, in ordine, per scoprire tutto il gioco." % tutte.size())
	_lista.add_child(TestiManuale.testo_ricco(testa + " Ogni capitolo si legge da solo: parti dall’inizio oppure vai dritto a ciò che ti serve.", 18, TemaPixel.MUTE))
	var barra: ProgressBar = ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 10)
	barra.max_value = tutte.size()
	barra.value = fatte
	barra.add_theme_stylebox_override("background", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.LINE, 1, Vector2.ZERO))
	barra.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD, TemaPixel.GOOD, 0, Vector2.ZERO))
	_lista.add_child(barra)
	for c in TestiManuale.capitoli():
		var lette: int = TestiManuale.lette_nel(c)
		var n: int = (c["les"] as Array).size()
		_voce("%s — %s\n%s%d di %d lezioni" % [c["t"], c["sub"], "✓ " if lette == n else "", lette, n], "sec", func() -> void: mostra(c["id"]))
	if prossima != null:
		_bottone("Continua da dove eri" if fatte > 0 else "Comincia", "go", func() -> void: mostra(prossima["c"]["id"], prossima["l"]["id"]))
	_bottone("Guida", "sec", func() -> void: get_tree().change_scene_to_file("res://app/schermate/guida.tscn"))
	if fatte > 0:
		var z: Button = _bottone("Azzera i progressi", "sec", Callable(self, "_azzera"))
		z.name = "Azzera"


## Due tocchi: niente finestre di sistema.
func _azzera() -> void:
	if not _azzera_armato:
		_azzera_armato = true
		(_piede.get_node("Azzera") as Button).text = "Tocca ancora per azzerare"
		return
	TestiManuale.azzera()
	mostra()
