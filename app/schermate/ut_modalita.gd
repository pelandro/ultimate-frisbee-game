class_name SchermataUtModalita
extends GuscioSchermata
## Ultimate Team: la scelta della modalita' (PWA: schermata «utMode», 04-ut-online.js): il torneo contro il computer, Real player (sfide online con la tua squadra) e Superpoteri (le stesse sfide, con gli eroi).
## Provvisoria (tappa M6). Le due modalita' online passano da `UtOnline` (servizio online).


## Il catalogo delle carte si prepara mentre si sceglie come giocare (un club a fotogramma): aprendo un pacchetto e' gia' pronto, senza attese sul telefono.
func _process(_delta: float) -> void:
	if CarteUt.prepara(1):
		set_process(false)


func _ready() -> void:
	costruisci("Ultimate Team", "res://app/main.tscn")
	var nota: Label = TemaPixel.etichetta("Apri pacchetti di giocatori veri, schiera i 7 titolari e vinci il torneo. Scegli come giocare.", 17, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(nota)
	_voce("Computer", "Torneo a eliminazione contro il computer: sei turni, ogni vittoria apre un pacchetto.", true, func() -> void:
		UtApp.usa(false, false)
		UtApp.entra()
		get_tree().change_scene_to_file("res://app/schermate/ut_computer.tscn"))
	_voce("Real player", "Sfide a distanza contro le squadre degli altri giocatori, con classifica e stagioni. Serve la rete.", true, func() -> void:
		UtApp.online.msg = ""
		UtApp.entra_online(false)
		get_tree().change_scene_to_file("res://app/schermate/ut_real.tscn"))
	_voce("Superpoteri", "Le sfide online con la tua squadra e gli eroi: telecinesi, lupo, giraffa, clone, ghiaccio... Serve la rete.", true, func() -> void:
		UtApp.online.msg = ""
		UtApp.entra_online(true)
		get_tree().change_scene_to_file("res://app/schermate/ut_real.tscn"))


func _voce(titolo: String, testo: String, attiva: bool, azione: Callable) -> void:
	var b: Button = TemaPixel.pulsante("%s\n%s%s" % [titolo, testo, "" if attiva else "  (in arrivo)"], "go" if attiva else "sec")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 18)
	b.disabled = not attiva
	if attiva:
		b.pressed.connect(azione)
	corpo.add_child(b)
