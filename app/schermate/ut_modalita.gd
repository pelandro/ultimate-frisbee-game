class_name SchermataUtModalita
extends GuscioSchermata
## Ultimate Team: la scelta della modalita' (PWA: schermata «utMode», 03b-ultimate-team-real.html): il torneo contro il computer, le Sfide online con la tua squadra
## (nel codice «Real player») e Superpoteri (le stesse sfide, con gli eroi). Le due modalita' online passano da `UtOnline` (servizio online).


## Il catalogo delle carte si prepara mentre si sceglie come giocare (un club a fotogramma): aprendo un pacchetto e' gia' pronto, senza attese sul telefono.
func _process(_delta: float) -> void:
	if CarteUt.prepara(1):
		set_process(false)


func _ready() -> void:
	costruisci("Ultimate Team", "res://app/main.tscn")
	var larga: bool = get_viewport_rect().size.x >= 640.0
	var scatola: BoxContainer = HBoxContainer.new() if larga else VBoxContainer.new()   # tre schede affiancate; su uno schermo stretto una sotto l'altra
	scatola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scatola.add_theme_constant_override("separation", 10)
	corpo.add_child(scatola)
	for scheda in [
		_voce("mod_computer", "schermo", "Torneo contro l’IA", "Apri pacchetti e vinci la coppa", "Contro il computer", func() -> void:
			UtApp.usa(false, false)
			UtApp.entra()
			get_tree().change_scene_to_file("res://app/schermate/ut_computer.tscn")),
		_voce("mod_online", "roster", "Sfide online", "Affronta le squadre degli altri giocatori, guidate dall’IA e sali in classifica", "Online", func() -> void:
			UtApp.online.msg = ""
			UtApp.entra_online(false)
			get_tree().change_scene_to_file("res://app/schermate/ut_real.tscn")),
		_voce("mod_eroi", "fulmine", "Superpoteri", "La tua squadra di Sfide online con gli eroi dei pacchetti", "Online · con gli eroi", func() -> void:
			UtApp.online.msg = ""
			UtApp.entra_online(true)
			get_tree().change_scene_to_file("res://app/schermate/ut_real.tscn")),
	]:
		scheda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scatola.add_child(scheda)


## Una scheda della scelta: icona grande, titolo, spiegazione e un'etichetta che dice dove si gioca. Sono tutte uguali (nessuna dorata): la modalita' si sceglie toccandola.
func _voce(nome: String, icona: String, titolo: String, sotto: String, etichetta: String, azione: Callable) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	var piccolo: bool = get_viewport_rect().size.y < 340.0   # schermi bassi (e testi lunghi in tedesco/francese): scritte e icona piu' piccole
	var b: SchedaScelta = SchedaScelta.new(v, "", Vector2(10, 6) if piccolo else Vector2(14, 12), 0.0 if piccolo else 150.0)
	b.name = nome
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var simbolo: IconaSezione = IconaSezione.new(icona, 36.0 if piccolo else 60.0, TemaPixel.ACCENT)
	simbolo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	simbolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(simbolo)
	for r in [[titolo, 24 if piccolo else 32, TemaPixel.INK], [sotto, 15 if piccolo else 20, TemaPixel.MUTE], [etichetta, 14 if piccolo else 17, TemaPixel.ACCENT]]:
		var l: Label = b.riga(r[0], r[1], r[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(azione)
	return b
