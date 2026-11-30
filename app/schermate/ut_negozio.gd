class_name SchermataUtNegozio
extends GuscioSchermata
## Il Negozio di Ultimate Team (PWA: schermata «utShop», 05-ut-negozio.js): i pacchetti si comprano con i gettoni (nel torneo contro il computer e in Real player i prezzi sono diversi: le due squadre hanno gettoni
## separati). Un pacchetto comprato si apre subito. Provvisoria (tappa M6).


func _ready() -> void:
	if not UtApp.caricata():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Negozio", "res://app/schermate/ut_computer.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	corpo.add_child(TemaPixel.etichetta("Gettoni: %d" % int(ut["coins"]), 20, TemaPixel.ACCENT))
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	scorri.add_child(lista)
	for it in UltimateTeam.shop_list(ut):
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 10)
		riga.add_child(DiscoUt.new(int(it["q"]), str(it["cards"]), str(it["role"])))
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(TemaPixel.etichetta(str(it["n"]), 20, TemaPixel.INK))
		var d: Label = TemaPixel.etichetta(str(it["d"]), 14, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		riga.add_child(v)
		var c: int = int(it["cost"][1 if Js.vero(ut.get("rp")) else 0])
		var b: Button = TemaPixel.pulsante("Compra\n%d gettoni" % c, "go")
		b.disabled = int(ut["coins"]) < c
		b.pressed.connect(func() -> void:
			if UltimateTeam.compra(ut, it["k"]):
				UtApp.salva()
				UtPacchetto.indietro = "res://app/schermate/ut_negozio.tscn"   # si apre subito, poi si torna al Negozio
				get_tree().change_scene_to_file("res://app/schermate/ut_pacchetto.tscn"))
		riga.add_child(b)
		lista.add_child(riga)
