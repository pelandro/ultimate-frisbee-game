class_name SchermataPartitaVeloce
extends Control
## La scelta della partita veloce (PWA: schermata «quick», 03-ultimate-team-veloce.html, renderQuick, updateQuick): la tua squadra (blu), l'avversaria (rossa), difficolta', durata e chi
## inizia in attacco; poi «Gioca». Provvisoria (tappa M6 la porta al tema e ai componenti definitivi): per ora solo i club della Serie A, B e C italiane; gli altri campionati arrivano
## con la tappa M9. Le rose sono quelle di qRoster: la tua con 9 giocatori almeno, l'avversaria con 7, con lo stesso seme «qm|club».

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const DURATE: Array = [[7, "Arcade · 7 mete"], [11, "Competitiva · 11 mete"], [15, "Lunga · 15 mete"]]
const NOTE_DIFFICOLTA: Array = ["", "Avversari con +2 a tutte le statistiche.", "Avversari con +4 a tutte le statistiche.", "Traiettoria del lancio solo all’inizio. Avversari con +6 a tutte le statistiche."]

var _club: Array = []            # [{nome, serie, forza}]
var _a: String = ""
var _b: String = ""
var _d: int = 0
var _len: int = 7
var _s: int = 0
var _lista_a: ItemList
var _lista_b: ItemList
var _gioca: Button
var _nota: Label
var _scelte: Dictionary = {}     # nome del gruppo -> [pulsanti]


static func rosa(nome: String, minimo: int) -> Array:
	var real: Dictionary = Dati.italia()["real"]
	if real.has(nome):
		return RoseVere.real_roster(real[nome], "qm|" + nome, Italia.real_opt(nome, minimo), Precocita.valore)
	return GenerazioneRose.make_roster(float(Dati.italia()["team"][nome]["power"]), "qm|" + nome)


func _ready() -> void:
	_leggi_club()
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = TemaPixel.BG
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var radice: MarginContainer = MarginContainer.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		radice.add_theme_constant_override("margin_" + lato, 12)
	add_child(radice)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 6)
	radice.add_child(colonna)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/main.tscn"))
	testa.add_child(indietro)
	var titolo: Label = TemaPixel.etichetta("Partita veloce", 30, TemaPixel.ACCENT)
	titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(titolo)
	colonna.add_child(testa)
	var squadre: HBoxContainer = HBoxContainer.new()
	squadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	squadre.add_theme_constant_override("separation", 10)
	colonna.add_child(squadre)
	_lista_a = _colonna_squadre(squadre, "La tua squadra · blu", Color("#8db5ff"))
	_lista_b = _colonna_squadre(squadre, "Avversaria · rossa", Color("#ff9a9a"))
	_lista_a.item_selected.connect(func(i: int) -> void: _scegli_a(_lista_a.get_item_metadata(i)))
	_lista_b.item_selected.connect(func(i: int) -> void: _scegli_b(_lista_b.get_item_metadata(i)))
	var opzioni: VBoxContainer = VBoxContainer.new()   # terza colonna: difficolta', durata, chi inizia e «Gioca»
	opzioni.custom_minimum_size = Vector2(270, 0)
	opzioni.add_theme_constant_override("separation", 4)
	squadre.add_child(opzioni)
	_riga_scelte(opzioni, "Difficoltà", "d", DIFFICOLTA, 2)
	var durate: Array = []
	for x in DURATE:
		durate.append(str(x[0]))
	_riga_scelte(opzioni, "Durata (mete): arcade, competitiva, lunga", "len", durate, 3)
	_riga_scelte(opzioni, "Inizia in attacco", "s", ["Tua squadra", "Avversaria"], 2)
	_nota = TemaPixel.etichetta("", 16, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opzioni.add_child(_nota)
	var spazio: Control = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opzioni.add_child(spazio)
	_gioca = TemaPixel.pulsante("Gioca", "go")
	_gioca.pressed.connect(_avvia)
	opzioni.add_child(_gioca)
	_riempi(_lista_a)
	_riempi(_lista_b)
	_scegli_a(_club[0]["nome"])
	_scegli_b(_club[1]["nome"])
	_aggiorna_scelte()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")


## I club italiani con la loro forza (rosterPower della rosa di qRoster, come la PWA: qPower).
func _leggi_club() -> void:
	var it: Dictionary = Dati.italia()
	for serie in ["A", "B", "C"]:
		for nome in it["serie"][serie]:
			_club.append({"nome": nome, "serie": serie, "forza": Js.arrotonda(Potenza.roster_power(rosa(nome, 7)))})


func _colonna_squadre(dove: HBoxContainer, titolo: String, colore: Color) -> ItemList:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(TemaPixel.etichetta(titolo, 22, colore))
	var l: ItemList = ItemList.new()
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", TemaPixel.INK)
	l.add_theme_color_override("font_selected_color", TemaPixel.ACCENT_INK)
	l.add_theme_color_override("font_hovered_color", TemaPixel.INK)
	l.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.LINE, 2, Vector2(4, 4)))
	l.add_theme_stylebox_override("selected", TemaPixel.riquadro(TemaPixel.ACCENT, Color.BLACK, 0, Vector2(4, 2)))
	l.add_theme_stylebox_override("selected_focus", TemaPixel.riquadro(TemaPixel.ACCENT, Color.BLACK, 0, Vector2(4, 2)))
	l.add_theme_stylebox_override("hovered", TemaPixel.riquadro(TemaPixel.CHIP, TemaPixel.CHIP, 0, Vector2(4, 2)))
	l.add_theme_constant_override("v_separation", 4)
	v.add_child(l)
	dove.add_child(v)
	return l


func _riempi(l: ItemList) -> void:
	var ultima: String = ""
	for c in _club:
		if c["serie"] != ultima:
			ultima = c["serie"]
			var i: int = l.add_item("— %s —" % Dati.italia()["nomi_serie"][ultima], null, false)
			l.set_item_disabled(i, true)
			l.set_item_custom_fg_color(i, TemaPixel.ACCENT)
		var k: int = l.add_item("%s · %d" % [c["nome"], int(c["forza"])])
		l.set_item_metadata(k, c["nome"])


func _riga_scelte(dove: VBoxContainer, titolo: String, chiave: String, voci: Array, colonne: int) -> void:
	dove.add_child(TemaPixel.etichetta(titolo, 17, TemaPixel.MUTE))
	var r: GridContainer = GridContainer.new()
	r.columns = colonne
	r.add_theme_constant_override("h_separation", 4)
	r.add_theme_constant_override("v_separation", 4)
	var bs: Array = []
	for i in voci.size():
		var b: Button = TemaPixel.pulsante(String(voci[i]), "sec")
		b.add_theme_font_size_override("font_size", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _imposta(chiave, i))
		r.add_child(b)
		bs.append(b)
	_scelte[chiave] = bs
	dove.add_child(r)


func _imposta(chiave: String, i: int) -> void:
	match chiave:
		"d":
			_d = i
		"len":
			_len = int(DURATE[i][0])
		"s":
			_s = i
	_aggiorna_scelte()


func _aggiorna_scelte() -> void:
	var attivi: Dictionary = {"d": _d, "len": DURATE.map(func(x: Array) -> int: return x[0]).find(_len), "s": _s}
	for k in _scelte:
		for i in (_scelte[k] as Array).size():
			TemaPixel.stile_pulsante(_scelte[k][i], "acceso" if i == attivi[k] else "sec")
			_scelte[k][i].add_theme_font_size_override("font_size", 18)
	_nota.text = NOTE_DIFFICOLTA[_d]
	_gioca.disabled = _a == _b
	_gioca.text = "Scegli due squadre diverse" if _a == _b else "Gioca"


func _seleziona(l: ItemList, nome: String) -> void:
	for i in l.item_count:
		if l.get_item_metadata(i) == nome:
			l.select(i)
			l.ensure_current_is_visible()
			return


func _scegli_a(nome: String) -> void:
	_a = nome
	_seleziona(_lista_a, nome)
	_aggiorna_scelte()


func _scegli_b(nome: String) -> void:
	_b = nome
	_seleziona(_lista_b, nome)
	_aggiorna_scelte()


func _avvia() -> void:
	if _a == _b:
		return
	PartitaApp.veloce = {"a": _a, "b": _b, "rosa_a": rosa(_a, 9), "rosa_b": rosa(_b, 7), "d": _d, "len": _len, "s": _s}
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")
