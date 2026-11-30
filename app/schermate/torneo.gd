class_name SchermataTorneo
extends Control
## Il torneo personalizzato (PWA: schermata «tourn», renderTourn in 40-modalita/03-torneo.js): si crea (la tua squadra, quante squadre, da dove arrivano le avversarie, difficolta' e durata)
## e poi si gioca turno per turno sul tabellone; «Simula» gioca la partita al posto tuo. Provvisoria (tappa M6 la porta ai componenti definitivi); per ora i club sono quelli italiani.

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const DA_DOVE: Array = [["lg", "Del campionato"], ["grp", "Della tua serie"], ["all", "Tutti"]]

var _scelte: Dictionary = {"team": "Grem", "size": 8, "pool": "lg", "d": 0, "len": 7}
var _gruppi: Dictionary = {}
var _corpo: VBoxContainer
var _nota: Label
var _lista: ItemList


func _ready() -> void:
	Torneo.carica()
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = TemaPixel.BG
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)
	add_child(m)
	var esterno: VBoxContainer = VBoxContainer.new()
	esterno.add_theme_constant_override("separation", 6)
	m.add_child(esterno)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/main.tscn"))
	testa.add_child(indietro)
	var t: Label = TemaPixel.etichetta("Torneo", 30, TemaPixel.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	esterno.add_child(testa)
	_corpo = VBoxContainer.new()
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 6)
	esterno.add_child(_corpo)
	_mostra()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")


## PWA: femNow (tourn): il torneo di una squadra femminile.
func _dichiara_genere() -> void:
	var T: Dictionary = Torneo.attuale
	ContestoTesti.dichiara(self, Mondo.club_donne(str(_scelte["team"] if T.is_empty() else T["team"])))


func _mostra() -> void:
	_dichiara_genere()
	for c in _corpo.get_children():
		c.queue_free()
	if Torneo.attuale.is_empty():
		_creazione()
	else:
		_tabellone()


# ---------------------------------------------------------------- creazione

func _creazione() -> void:
	var intro: Label = TemaPixel.etichetta("Crea un torneo a eliminazione diretta con le squadre vere: scegli la tua, quante partecipano e da dove arrivano le avversarie. Le tue partite le giochi (o le simuli), le altre vengono simulate.", 16, TemaPixel.MUTE)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_corpo.add_child(intro)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	_corpo.add_child(riga)
	_lista = ItemList.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	_lista.add_theme_font_size_override("font_size", 20)
	_lista.add_theme_color_override("font_color", TemaPixel.INK)
	_lista.add_theme_color_override("font_selected_color", TemaPixel.ACCENT_INK)
	_lista.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.LINE, 2, Vector2(4, 4)))
	_lista.add_theme_stylebox_override("selected", TemaPixel.riquadro(TemaPixel.ACCENT, Color.BLACK, 0, Vector2(4, 2)))
	_lista.add_theme_stylebox_override("selected_focus", TemaPixel.riquadro(TemaPixel.ACCENT, Color.BLACK, 0, Vector2(4, 2)))
	for n in Torneo.club():
		var i: int = _lista.add_item("%s · %d" % [n, int(Js.arrotonda(Torneo.forza(n)))])
		_lista.set_item_metadata(i, n)
		if n == _scelte["team"]:
			_lista.select(i)
	_lista.item_selected.connect(func(i: int) -> void:
		_scelte["team"] = _lista.get_item_metadata(i)
		_dichiara_genere()
		_aggiorna_nota())
	riga.add_child(_lista)
	var scorri_opz: ScrollContainer = ScrollContainer.new()   # le scelte sono tante: scorrono
	scorri_opz.custom_minimum_size = Vector2(310, 0)
	scorri_opz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga.add_child(scorri_opz)
	var opz: VBoxContainer = VBoxContainer.new()
	opz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opz.add_theme_constant_override("separation", 4)
	scorri_opz.add_child(opz)
	var vai: Button = TemaPixel.pulsante("Crea il torneo", "go")
	vai.pressed.connect(func() -> void:
		Torneo.crea(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF), _scelte["team"], _scelte["size"], _scelte["pool"], _scelte["d"], _scelte["len"])
		_mostra())
	opz.add_child(vai)
	_gruppo(opz, "Squadre", "size", [[4, "4"], [8, "8"], [16, "16"]], 3)
	_gruppo(opz, "Avversarie", "pool", DA_DOVE, 1)
	_gruppo(opz, "Difficoltà", "d", [[0, "Facile"], [1, "Medio"], [2, "Difficile"], [3, "Estrema"]], 2)
	_gruppo(opz, "Durata (mete)", "len", [[7, "7"], [11, "11"], [15, "15"]], 3)
	_nota = TemaPixel.etichetta("", 15, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opz.add_child(_nota)
	_aggiorna_nota()


func _gruppo(dove: VBoxContainer, titolo: String, chiave: String, voci: Array, colonne: int) -> void:
	dove.add_child(TemaPixel.etichetta(titolo, 16, TemaPixel.MUTE))
	var g: GridContainer = GridContainer.new()
	g.columns = colonne
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	var bs: Array = []
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_scelte[chiave] = v[0]
			_colora()
			_aggiorna_nota())
		g.add_child(b)
		bs.append([b, v[0]])
	_gruppi[chiave] = bs
	dove.add_child(g)
	_colora()


func _colora() -> void:
	for k in _gruppi:
		for e in _gruppi[k]:
			TemaPixel.stile_pulsante(e[0], "acceso" if _scelte[k] == e[1] else "sec")
			e[0].add_theme_font_size_override("font_size", 17)


## PWA: tnPoolPreview(). Da dove arrivano le avversarie, in numeri.
func _aggiorna_nota() -> void:
	var resto: int = int(_scelte["size"]) - 1
	var parti: PackedStringArray = PackedStringArray()
	for g in Torneo.gruppi(_scelte["team"], _scelte["pool"]):
		var n: int = mini(resto, (g[0] as Array).size())
		if n > 0:
			parti.append("%d %s" % [n, g[1]])
		resto -= n
	_nota.text = "Avversarie: " + " · ".join(parti)


# ---------------------------------------------------------------- tabellone

func _tabellone() -> void:
	var T: Dictionary = Torneo.attuale
	if T["st"] == "play":
		var opp: String = Torneo.avversario()
		var testa: Label = TemaPixel.etichetta("%s · contro %s · forza %d (tu %d)" % [Torneo.nome_turno((Torneo.turno_corrente() as Array).size()), opp, int(Js.arrotonda(Torneo.forza(opp))), int(Js.arrotonda(Torneo.forza(T["team"])))], 20, TemaPixel.INK)
		_corpo.add_child(testa)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var gioca: Button = TemaPixel.pulsante("Gioca", "go")
		gioca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gioca.pressed.connect(func() -> void:
			PartitaApp.torneo_attivo = true
			PartitaApp.veloce = {}
			PartitaApp.allenamento_cfg = {}
			PartitaApp.misura = false
			PartitaApp.livello_stadio = -1
			get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
		r.add_child(gioca)
		var sim: Button = TemaPixel.pulsante("Simula", "sec")
		sim.pressed.connect(func() -> void:
			StatisticheAnonime.istanza.conta("torneo", true)
			var x: Dictionary = Torneo.simula_la_tua(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF))
			Torneo.messaggio = "%s %d – %d %s. %s" % [T["team"], x["su"], x["so"], x["contro"], x["messaggio"]]
			_mostra())
		r.add_child(sim)
		_corpo.add_child(r)
	else:
		var fin: Label = TemaPixel.etichetta(("Hai vinto il torneo con %s!" % T["team"]) if T["st"] == "won" else ("Eliminati. Vince %s." % T["champ"]), 24, TemaPixel.GOOD if T["st"] == "won" else TemaPixel.BAD)
		_corpo.add_child(fin)
	if Torneo.messaggio != "":
		var m: Label = TemaPixel.etichetta(Torneo.messaggio, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_corpo.add_child(m)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_child(scorri)
	var colonne: HBoxContainer = HBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	scorri.add_child(colonne)
	for ri in (T["rounds"] as Array).size():
		var t: Array = T["rounds"][ri]
		var res: Variant = T["res"][ri] if ri < (T["res"] as Array).size() else null
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.add_child(TemaPixel.etichetta(Torneo.nome_turno(t.size()), 17, TemaPixel.ACCENT))
		for i in range(0, t.size(), 2):
			col.add_child(_partita(t[i], t[i + 1], res[i / 2] if res != null else null, T["team"]))
		colonne.add_child(col)
	var basso: HBoxContainer = HBoxContainer.new()
	var nuovo: Button = TemaPixel.pulsante("Nuovo torneo", "sec")
	nuovo.pressed.connect(_chiedi_nuovo)
	basso.add_child(nuovo)
	_corpo.add_child(basso)


func _partita(a: String, b: String, r: Variant, mio: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	p.custom_minimum_size = Vector2(250, 0)
	var corrente: bool = (a == mio or b == mio) and r == null and Torneo.attuale["st"] == "play"
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.CHIP if corrente else TemaPixel.PANEL, TemaPixel.ACCENT if corrente else TemaPixel.LINE, 2, Vector2(8, 4)))
	var v: VBoxContainer = VBoxContainer.new()
	p.add_child(v)
	for k in 2:
		var n: String = [a, b][k]
		var vinto: bool = r != null and int(r[k]) > int(r[1 - k])
		var h: HBoxContainer = HBoxContainer.new()
		var l: Label = TemaPixel.etichetta(n, 16, TemaPixel.ACCENT if n == mio else (TemaPixel.INK if vinto or r == null else TemaPixel.MUTE))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h.add_theme_constant_override("separation", 6)
		h.add_child(StemmaClub.new(n, 13))
		h.add_child(l)
		h.add_child(TemaPixel.etichetta("" if r == null else str(int(r[k])), 16, TemaPixel.INK if vinto else TemaPixel.MUTE, false))
		v.add_child(h)
	return p


## Un nuovo torneo cancella quello in corso: passa da una conferma nella schermata (mai dialoghi di sistema).
func _chiedi_nuovo() -> void:
	var velo: Control = Control.new()
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(TemaPixel.velo())
	var pan: PanelContainer = TemaPixel.pannello()
	pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pan.custom_minimum_size = Vector2(460, 0)
	pan.position = Vector2(-230, -70)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pan.add_child(col)
	col.add_child(TemaPixel.etichetta("Creare un nuovo torneo?", 26, TemaPixel.ACCENT))
	var t: Label = TemaPixel.etichetta(("Perderai il turno in corso (%s) e i risultati del torneo." % Torneo.nome_turno((Torneo.turno_corrente() as Array).size())) if Torneo.attuale["st"] == "play" else "Il tabellone attuale sarà sostituito.", 17, TemaPixel.MUTE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var annulla: Button = TemaPixel.pulsante("Annulla", "sec")
	annulla.pressed.connect(velo.queue_free)
	r.add_child(annulla)
	var ok: Button = TemaPixel.pulsante("Nuovo torneo", "pericolo" if Torneo.attuale["st"] == "play" else "go")
	ok.pressed.connect(func() -> void:
		Torneo.nuovo()
		Torneo.messaggio = ""
		velo.queue_free()
		_mostra())
	r.add_child(ok)
	col.add_child(r)
	velo.add_child(pan)
	add_child(velo)
