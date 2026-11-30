class_name SchermataCarrieraHome
extends GuscioSchermata
## La schermata principale della carriera (PWA: «home» e «event», renderHome/renderEvent): la prossima partita, la classifica e i conti. Provvisoria (tappa M6): per ora si gioca la partita
## e, a stagione chiusa, si apre la nuova; rosa, mercato, club, allenamenti e posta arrivano con le schermate seguenti di M8.

func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("%s" % CarrieraApp.sv.team, "res://app/main.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	corpo.add_child(TemaPixel.etichetta("%s · stagione %d · crediti %d" % [Campionato.SERIES_NAME.get(sv.sr, ""), sv.season, sv.cash], 18, TemaPixel.MUTE))
	if CarrieraApp.messaggio != "":
		var m: Label = TemaPixel.etichetta(CarrieraApp.messaggio, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(m)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 12)
	corpo.add_child(riga)
	riga.add_child(_colonna_partita(sv))
	riga.add_child(_classifica(sv))


func _colonna_partita(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(330, 0)
	col.add_theme_constant_override("separation", 8)
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		col.add_child(TemaPixel.etichetta("Stagione conclusa", 24, TemaPixel.ACCENT))
		var nuova: Button = TemaPixel.pulsante("Nuova stagione", "go")
		nuova.pressed.connect(func() -> void:
			if GiroStagione.new_season(sv, CarrieraApp.ctx):
				CarrieraApp.messaggio = "Comincia la stagione %d." % sv.season
				CarrieraApp.salva()
			_mostra())
		col.add_child(nuova)
		return col
	col.add_child(TemaPixel.etichetta(str(m["label"]), 20, TemaPixel.ACCENT))
	col.add_child(TemaPixel.etichetta("contro %s" % m["name"], 26, TemaPixel.INK))
	col.add_child(TemaPixel.etichetta("forza: tu %d · loro %d" % [int(Js.arrotonda(Forza.squad_power(sv))), int(Js.arrotonda(EconomiaPartita.opp_pow_of(sv, m["name"])))], 17, TemaPixel.MUTE))
	var pubblico: String = PartitaCarriera.crowd_txt(sv, CarrieraApp.ctx, m)
	if pubblico != "":
		col.add_child(TemaPixel.etichetta(pubblico, 16, TemaPixel.MUTE))
	var gioca: Button = TemaPixel.pulsante("Gioca", "go")
	gioca.pressed.connect(func() -> void:
		PartitaApp.carriera_attiva = true
		PartitaApp.veloce = {}
		PartitaApp.allenamento_cfg = {}
		PartitaApp.torneo_attivo = false
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1
		CarrieraApp.messaggio = ""
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	col.add_child(gioca)
	return col


func _classifica(sv: StatoCarriera) -> Control:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g: GridContainer = GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	scorri.add_child(g)
	for t in ["", "Squadra", "V", "P", "Pt"]:
		g.add_child(TemaPixel.etichetta(t, 15, TemaPixel.MUTE))
	var nomi: Array = sv.d["mem"][sv.sr]
	var ord: Array = Calendario.ranking(sv.d["tab"], nomi)
	for i in ord.size():
		var n: String = ord[i]
		var t: Dictionary = sv.d["tab"][n]
		var c: Color = TemaPixel.ACCENT if n == sv.team else TemaPixel.INK
		g.add_child(TemaPixel.etichetta(str(i + 1), 16, c))
		var nome: Label = TemaPixel.etichetta(n, 16, c)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		g.add_child(nome)
		g.add_child(TemaPixel.etichetta(str(int(t["w"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["l"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["pts"])), 16, c))
	return scorri
