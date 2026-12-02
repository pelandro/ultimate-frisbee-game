class_name SchermataUtNegozio
extends GuscioSchermata
## Il Negozio di Ultimate Team (PWA: schermata «utShop», 05-ut-negozio.js): i pacchetti si comprano con i gettoni (nel torneo contro il computer e in Real player i prezzi sono diversi: le due squadre hanno gettoni
## separati). Un pacchetto comprato si apre subito.


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Negozio", UtApp.casa())
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	corpo.add_child(TemaPixel.etichetta("Gettoni: %d" % int(ut["coins"]), 20, TemaPixel.ACCENT))
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var griglia: HFlowContainer = HFlowContainer.new()   # PWA: .shopl, carte affiancate e centrate
	griglia.alignment = FlowContainer.ALIGNMENT_CENTER
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	scorri.add_child(griglia)
	for it in UltimateTeam.shop_list(ut):
		griglia.add_child(_pacchetto(ut, it))


## PWA: .shopi. Il disco, il nome, che cosa contiene e «Compra».
func _pacchetto(ut: Dictionary, it: Dictionary) -> Control:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(196, 0)
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, Color("#e8eef7"), 2, Vector2(8, 8)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var disco: DiscoUt = DiscoUt.new(int(it["q"]), str(it["cards"]), str(it["role"]))
	disco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(disco)
	for pezzo in [[str(it["n"]), 18, TemaPixel.INK], [str(it["d"]), 13, RiquadriCasa.PICCOLA]]:
		var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(180, 0)
		l.add_theme_constant_override("line_spacing", -4)
		v.add_child(l)
	var spazio: Control = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spazio)
	var c: int = int(it["cost"][1 if Js.vero(ut.get("rp")) else 0])
	var b: Button = TemaPixel.pulsante("Compra · %d gettoni" % c, "go")
	b.name = "compra_%s" % it["k"]
	b.add_theme_font_size_override("font_size", 16)
	b.disabled = int(ut["coins"]) < c
	b.pressed.connect(func() -> void:
		if Navigazione.sta_aprendo("res://app/schermate/ut_pacchetto.tscn"):
			return
		if UltimateTeam.compra(ut, it["k"]):
			UtApp.salva()
			UtPacchetto.indietro = "res://app/schermate/ut_negozio.tscn"   # si apre subito, poi si torna al Negozio
			Navigazione.apri("res://app/schermate/ut_pacchetto.tscn"))
	v.add_child(b)
	return p
