class_name SchermataUtModalita
extends GuscioSchermata
## Ultimate Team: la scelta della modalita' (PWA: schermata «utMode», 03b-ultimate-team-real.html): il torneo contro il computer, le Sfide online con la tua squadra
## (nel codice «Real player») e Superpoteri (le stesse sfide, con gli eroi). Le due modalita' online passano da `UtOnline` (servizio online).


var _prima_preparazione: int


## Il catalogo delle carte si prepara dopo il primo disegno, mentre si sceglie come giocare.
func _process(_delta: float) -> void:
	if Engine.get_process_frames() < _prima_preparazione:
		return
	var fine: int = Time.get_ticks_usec() + CostruzioneProgressiva.BUDGET_US
	while Time.get_ticks_usec() < fine:
		if CarteUt.prepara(1):
			set_process(false)
			return


func _ready() -> void:
	_prima_preparazione = Engine.get_process_frames() + 2
	costruisci("Ultimate Team", "res://app/main.tscn")
	_voce("mod_computer", "schermo", "Torneo contro l’IA", "Torneo contro l’IA: apri pacchetti e vinci la coppa", true, func() -> void:
		UtApp.usa(false, false)
		UtApp.entra()
		_apri_modalita("res://app/schermate/ut_computer.tscn"))
	_voce("mod_online", "roster", "Sfide online", "Affronta le squadre degli altri giocatori, guidate dall’IA e sali in classifica", false, func() -> void:
		UtApp.online.msg = ""
		UtApp.entra_online(false)
		_apri_modalita("res://app/schermate/ut_real.tscn"))
	_voce("mod_eroi", "fulmine", "Superpoteri", "La tua squadra di Sfide online con gli eroi dei pacchetti", false, func() -> void:
		UtApp.online.msg = ""
		UtApp.entra_online(true)
		_apri_modalita("res://app/schermate/ut_real.tscn"))


func _apri_modalita(percorso: String) -> void:
	if (UtApp.ut["packs"] as Array).is_empty():
		Navigazione.apri(percorso)
	else:
		UtPacchetto.indietro = percorso
		Navigazione.apri("res://app/schermate/ut_pacchetto.tscn")


## Una voce della colonna (.smenu .hbtn): icona, titolo e riga di spiegazione; la prima e' dorata (.hp).
func _voce(nome: String, icona: String, titolo: String, sotto: String, dorata: bool, azione: Callable) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	var b: SchedaScelta = SchedaScelta.new(riga, "", Vector2(14, 6), 62.0)
	b.name = nome
	if dorata:
		TemaPixel.stile_pulsante(b, "go")
	var inchiostro: Color = TemaPixel.ACCENT_INK if dorata else TemaPixel.INK
	riga.add_child(IconaSezione.new(icona, 26.0, inchiostro))
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for testo in [[titolo, 24, inchiostro], [sotto, 15, inchiostro if dorata else TemaPixel.MUTE]]:
		var l: Label = TemaPixel.etichetta(testo[0], testo[1], testo[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	riga.add_child(v)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 440.0
	b.pressed.connect(azione)
	corpo.add_child(b)
