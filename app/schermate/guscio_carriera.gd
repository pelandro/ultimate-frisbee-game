class_name GuscioCarriera
extends GuscioSchermata
## L'ossatura delle schermate della carriera: in piu' del guscio comune ha i fumetti di primo accesso, la finestra «Consiglio» e la conferenza stampa.
## PWA: 50-schermate/09-consigli-fumetti.js (tipOnce, «Un altro»), 10-conferenza-stampa.js (openPress, pressApply), 21-tutorial.js («Scopri di più»).

static var salto_consiglio: int = 0   # PWA: tipSkip


## In un campionato femminile le scritte della carriera sono al femminile (PWA: femNow).
func costruisci(titolo: String, indietro_a: String = "res://app/main.tscn", musica: String = "home") -> void:
	ContestoTesti.dichiara(self, CarrieraApp.attiva() and Mondo.donne_ora(CarrieraApp.sv))
	super.costruisci(titolo, indietro_a, musica)


## I suggerimenti sono accesi (Impostazioni). Nelle prove senza autoload valgono accesi.
func _suggerimenti() -> bool:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	return imp == null or bool(imp.ottieni("suggerimenti"))


## Il tasto «?» in alto a destra: apre la Guida (scheda Carriera) sopra la schermata, al punto che la riguarda. PWA: .shelp e hHelp, openGuide(5,null,chiave).
func aiuto(chiave: String = "") -> void:
	var b: Button = TemaPixel.pulsante("?", "sec")
	b.name = "aiuto"
	b.custom_minimum_size = Vector2(44, 0)
	b.pressed.connect(func() -> void: apri_aiuto(chiave))
	_testata.add_child(b)


func apri_aiuto(chiave: String) -> void:
	if finestra_aperta() or get_node_or_null("Guida") != null:
		return
	SchermataGuida.apri_scheda = 5
	var g: SchermataGuida = (load("res://app/schermate/guida.tscn") as PackedScene).instantiate()
	g.name = "Guida"
	g.sovrapposta = true
	g.chiave = chiave
	add_child(g)


## PWA: tipOnce(key, after). La prima volta che si apre una schermata, un riquadro dice a che cosa serve; non copre mai un'altra finestra.
## `dopo`: che cosa fare quando si chiude con «OK». Ritorna true se il fumetto si e' aperto.
func fumetto(chiave: String, dopo: Callable = Callable()) -> bool:
	if not CarrieraApp.attiva() or finestra_aperta() or not _suggerimenti():
		return false
	var testo: String = Consigli.prendi_fumetto(CarrieraApp.sv, chiave)
	if testo == "":
		return false
	CarrieraApp.salva()
	var col: VBoxContainer = finestra("", testo, 560.0)
	var r: HBoxContainer = _riga_pulsanti(col)
	var di_piu: Button = TemaPixel.pulsante("Scopri di più", "sec")
	di_piu.pressed.connect(func() -> void: _apri_lezione(str(Consigli.TIP_LES.get(chiave, ""))))
	r.add_child(di_piu)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		if dopo.is_valid():
			dopo.call())
	r.add_child(ok)
	return true


## PWA: openTutLesson(id, back). La lezione della schermata; «Indietro» riporta qui.
func _apri_lezione(id: String) -> void:
	TestiManuale.carica()
	for x in TestiManuale.lezioni():
		if x["l"]["id"] == id:
			SchermataTutorial.apri_capitolo = str(x["c"]["id"])
			SchermataTutorial.apri_lezione = id
	SchermataTutorial.ritorno = scene_file_path
	get_tree().change_scene_to_file("res://app/schermate/tutorial.tscn")


## La finestra «Consiglio»: la cosa piu' utile adesso; «Un altro» passa alla seguente.
func consiglio() -> void:
	var col: VBoxContainer = finestra("Consiglio", Consigli.testo(CarrieraApp.sv, salto_consiglio), 560.0)
	var r: HBoxContainer = _riga_pulsanti(col)
	var altro: Button = TemaPixel.pulsante("Un altro", "sec")
	altro.pressed.connect(func() -> void:
		salto_consiglio += 1
		consiglio())
	r.add_child(altro)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.pressed.connect(chiudi_finestra)
	r.add_child(ok)


## PWA: openPress(c). La conferenza stampa, se la partita ha una storia e non c'e' un'altra finestra aperta. «Salta» non cambia niente.
## `dopo`: che cosa fare alla chiusura. Ritorna true se si e' aperta.
func conferenza(contesto: Dictionary, dopo: Callable = Callable()) -> bool:
	if not CarrieraApp.attiva() or finestra_aperta() or not ConferenzaStampa.merita(contesto):
		return false
	var pr: Dictionary = ConferenzaStampa.domanda(CarrieraApp.sv, contesto)
	var col: VBoxContainer = finestra("Conferenza stampa", "«%s»" % pr["q"], 600.0)
	for o in pr["opts"]:
		var b: Button = TemaPixel.pulsante("%s\n%s" % [o["tag"], o["t"]], "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			var effetto: String = ConferenzaStampa.applica(CarrieraApp.sv, o)
			CarrieraApp.salva()
			var esito: VBoxContainer = finestra("Conferenza stampa", effetto if effetto != "" else "Nessun effetto", 600.0)
			_riga_pulsanti(esito).add_child(_chiusura("OK", "go", dopo)))
		col.add_child(b)
	_riga_pulsanti(col).add_child(_chiusura("Salta", "sec", dopo))
	return true


func _chiusura(testo: String, tipo: String, dopo: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.pressed.connect(func() -> void:
		chiudi_finestra()
		if dopo.is_valid():
			dopo.call())
	return b


func _riga_pulsanti(col: VBoxContainer) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	col.add_child(r)
	return r
