class_name SchermataPartitaVeloce
extends Control
## La scelta della partita veloce (PWA: schermata «quick», 03-ultimate-team-veloce.html, renderQuick, updateQuick): la tua squadra (blu), l'avversaria (rossa), difficolta', durata e chi
## inizia in attacco; poi «Gioca». Provvisoria (tappa M6 la porta al tema e ai componenti definitivi). Le squadre sono quelle di tutti i campionati (PWA: qLgs, qDivAll): si sceglie la divisione
## (maschile o femminile), il campionato e la categoria; le due squadre devono essere della stessa divisione. Le rose sono quelle di qRoster: la tua con 9 giocatori almeno, l'avversaria con 7,
## con lo stesso seme «qm|club».

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const DURATE: Array = [[7, "Arcade · 7 mete"], [11, "Competitiva · 11 mete"], [15, "Lunga · 15 mete"]]
const NOTE_DIFFICOLTA: Array = ["", "Avversari con +2 a tutte le statistiche.", "Avversari con +4 a tutte le statistiche.", "Traiettoria del lancio solo all’inizio. Avversari con +6 a tutte le statistiche."]

const LEGHE_ORDINE: Array = ["IT", "US", "BE", "FR", "DE", "UK", "IW", "UKW", "BEW", "FRW", "DEW", "UW"]   # come LEAGUES della PWA

var _div: String = "m"           # divisione: m maschile, w femminile
var _lega: String = "IT"
var _gruppo: String = "A"
var _forze: Dictionary = {}      # forza di ogni club (cache, come qPowCache)
var _barra: VBoxContainer
var _a: String = ""
var _b: String = ""
var _d: int = 0
var _len: int = 7
var _s: int = 0
var _lista_a: ItemList
var _lista_b: ItemList
var _stemma_a: StemmaClub        # lo stemma del club scelto, sopra la sua lista
var _stemma_b: StemmaClub
var _gioca: Button
var _nota: Label
var _scelte: Dictionary = {}     # nome del gruppo -> [pulsanti]


static func rosa(nome: String, minimo: int) -> Array:
	if ClubUsa.team().has(nome) or FormatiLeghe.by().has(nome):
		return Mondo.foreign_roster(nome, "qm|" + nome, CarrieraApp.sv.season if CarrieraApp.attiva() else 1)   # PWA: qRoster (US_TEAM / LN_BY: foreignRoster)
	var real: Dictionary = Dati.italia()["real"]
	if real.has(nome):
		return RoseVere.real_roster(real[nome], "qm|" + nome, Italia.real_opt(nome, minimo), Precocita.valore)
	return GenerazioneRose.make_roster(float(Dati.italia()["team"][nome]["power"]), "qm|" + nome)


func _ready() -> void:
	ContestoTesti.dichiara(self, _div == "w")
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = TemaPixel.BG
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var radice: MarginContainer = MarginContainer.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(radice)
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
	_barra = VBoxContainer.new()   # divisione, campionato e categoria
	_barra.add_theme_constant_override("separation", 4)
	colonna.add_child(_barra)
	var squadre: HBoxContainer = HBoxContainer.new()
	squadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	squadre.add_theme_constant_override("separation", 10)
	colonna.add_child(squadre)
	_stemma_a = StemmaClub.new("", 30)
	_stemma_b = StemmaClub.new("", 30)
	_lista_a = _colonna_squadre(squadre, "La tua squadra · blu", Color("#8db5ff"), _stemma_a)
	_lista_b = _colonna_squadre(squadre, "Avversaria · rossa", Color("#ff9a9a"), _stemma_b)
	_lista_a.item_selected.connect(func(i: int) -> void: _scegli_a(_lista_a.get_item_metadata(i)))
	_lista_b.item_selected.connect(func(i: int) -> void: _scegli_b(_lista_b.get_item_metadata(i)))
	var scorri_opz: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le scelte scorrono
	scorri_opz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri_opz.custom_minimum_size = Vector2(240, 0)
	squadre.add_child(scorri_opz)
	var opzioni: VBoxContainer = VBoxContainer.new()   # terza colonna: difficolta', durata, chi inizia e «Gioca»
	opzioni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opzioni.add_theme_constant_override("separation", 4)
	scorri_opz.add_child(opzioni)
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
	var elenco: Array = _club_correnti()
	_a = str(elenco[0]["nome"])
	_b = str(elenco[1]["nome"])
	_barra_e_liste()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")


func _donne(lk: String) -> bool:
	return Mondo.lega_donne(lk)


## PWA: qLgTab. Il nome breve di un campionato nelle linguette.
func _nome_lega(lk: String) -> String:
	match lk:
		"IT":
			return "Italia"
		"US":
			return "USA"
		"UW":
			return "USA Women"
		_:
			return str(FormatiLeghe.def(lk)["cc"])


## PWA: qGrps. Le categorie di un campionato: [chiave, nome].
func _gruppi(lk: String) -> Array:
	if lk == "IT":
		return ["A", "B", "C"].map(func(g: String) -> Array: return [g, Campionato.SERIES_NAME[g]])
	if lk == "US" or lk == "UW":
		return StagioneUsa.ck().map(func(c: String) -> Array: return [c, StagioneUsa.conf_name(c)])
	return (FormatiLeghe.def(lk)["tiers"] as Array).map(func(t: Dictionary) -> Array: return [t["id"], t["name"]])


func _forza(nome: String) -> int:
	if not _forze.has(nome):
		_forze[nome] = int(Js.arrotonda(Potenza.roster_power(rosa(nome, 7))))
	return int(_forze[nome])


## I club del campionato e della categoria scelti, con la forza (rosterPower della rosa di qRoster, come la PWA: qPower).
func _club_correnti() -> Array:
	var out: Array = []
	var nomi: Array = []
	if _lega == "IT":
		nomi = Dati.italia()["serie"][_gruppo]
	elif _lega == "US" or _lega == "UW":
		for n in ClubUsa.clubs(_lega):
			if ClubUsa.team()[n]["conf"] == _gruppo:
				nomi.append(n)
	else:
		for n in Mondo.ln_clubs(_lega):
			if FormatiLeghe.by()[n]["t"] == _gruppo:
				nomi.append(n)
	for n in nomi:
		out.append({"nome": n, "forza": _forza(n)})
	return out


func _squadra_donne(n: String) -> bool:
	return Mondo.club_donne(n)


## Le linguette (divisione, campionato, categoria) e le due liste di club.
func _barra_e_liste() -> void:
	for f in _barra.get_children():
		f.queue_free()
	var riga_div: HBoxContainer = HBoxContainer.new()
	riga_div.add_theme_constant_override("separation", 6)
	for d in [["m", "Maschile"], ["w", "Femminile"]]:
		var b: Button = TemaPixel.pulsante(str(d[1]), "acceso" if _div == d[0] else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void: _imposta_divisione(d[0]))
		riga_div.add_child(b)
	var leghe: HBoxContainer = HBoxContainer.new()
	leghe.add_theme_constant_override("separation", 6)
	for lk in LEGHE_ORDINE.filter(func(x: String) -> bool: return _donne(x) == (_div == "w")):
		var b2: Button = TemaPixel.pulsante(_nome_lega(lk), "acceso" if _lega == lk else "sec")
		b2.add_theme_font_size_override("font_size", 17)
		b2.pressed.connect(func() -> void:
			_lega = lk
			_gruppo = _gruppi(lk)[0][0]
			_barra_e_liste())
		leghe.add_child(b2)
	var riga_leghe: ScrollContainer = ScrollContainer.new()
	riga_leghe.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga_leghe.custom_minimum_size = Vector2(0, 46)
	riga_leghe.add_child(leghe)
	var gruppi: Array = _gruppi(_lega)
	var gr: HBoxContainer = HBoxContainer.new()
	gr.add_theme_constant_override("separation", 6)
	for g in gruppi:
		var b3: Button = TemaPixel.pulsante(str(g[1]), "acceso" if _gruppo == g[0] else "sec")
		b3.add_theme_font_size_override("font_size", 15)
		b3.pressed.connect(func() -> void:
			_gruppo = g[0]
			_barra_e_liste())
		gr.add_child(b3)
	var riga_gruppi: ScrollContainer = ScrollContainer.new()
	riga_gruppi.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga_gruppi.custom_minimum_size = Vector2(0, 42)
	riga_gruppi.add_child(gr)
	var riga_alto: HBoxContainer = HBoxContainer.new()
	riga_alto.add_theme_constant_override("separation", 10)
	riga_alto.add_child(riga_div)
	riga_leghe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga_alto.add_child(riga_leghe)
	_barra.add_child(riga_alto)
	if gruppi.size() > 1:
		_barra.add_child(riga_gruppi)
	_riempi(_lista_a)
	_riempi(_lista_b)
	_seleziona(_lista_a, _a)
	_seleziona(_lista_b, _b)
	_aggiorna_scelte()


## PWA: qDivSet(d). Cambiando divisione, le due squadre devono essere della nuova: se non lo sono, si prendono la prima e quella piu' vicina in forza.
func _imposta_divisione(d: String) -> void:
	_div = d
	ContestoTesti.dichiara(self, d == "w")
	_lega = "IT" if d == "m" else "IW"
	_gruppo = _gruppi(_lega)[0][0]
	var tutti: Array = []
	for lk in LEGHE_ORDINE.filter(func(x: String) -> bool: return _donne(x) == (d == "w")):
		for g in _gruppi(lk):
			var old_l: String = _lega
			var old_g: String = _gruppo
			_lega = lk
			_gruppo = g[0]
			for c in _club_correnti():
				tutti.append(c["nome"])
			_lega = old_l
			_gruppo = old_g
	if not tutti.has(_a):
		_a = str(tutti[1] if d == "w" else tutti[0])
	if not tutti.has(_b) or _b == _a:
		var potenza: int = _forza(_a)
		var altri: Array = tutti.filter(func(n: String) -> bool: return n != _a)
		altri = Js.ordina_stabile(altri, func(x: String, y: String) -> float: return float(absi(_forza(x) - potenza) - absi(_forza(y) - potenza)))
		_b = str(altri[0])
	_barra_e_liste()


func _colonna_squadre(dove: HBoxContainer, titolo: String, colore: Color, stemma: StemmaClub) -> ItemList:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 6)
	testa.add_child(stemma)
	var nome: Label = TemaPixel.etichetta(titolo, 22, colore)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # in francese e tedesco il titolo va a capo accanto allo stemma
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(nome)
	v.add_child(testa)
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
	l.clear()
	for c in _club_correnti():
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
	_stemma_a.imposta(_a)
	_stemma_b.imposta(_b)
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
