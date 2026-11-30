class_name SchermataCarrieraCampionato
extends GuscioSchermata
## Il campionato (PWA: schermata «event», renderEvent): la classifica delle tre serie e i risultati della tua stagione. Provvisoria (tappa M6): mancano statistiche, premi, albo d'oro e tabellone dei playoff.

var _scheda: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Campionato", "res://app/schermate/carriera_home.tscn")
	_scheda = CarrieraApp.sv.sr
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 6)
	for s in ["A", "B", "C", "risultati"]:
		var b: Button = TemaPixel.pulsante("Risultati" if s == "risultati" else Campionato.SERIES_NAME[s], "acceso" if _scheda == s else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_scheda = s
			_mostra())
		tab.add_child(b)
	corpo.add_child(tab)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	if _scheda == "risultati":
		scorri.add_child(_risultati(sv))
	else:
		scorri.add_child(_tabella(sv, _scheda))


func _tabella(sv: StatoCarriera, sr: String) -> Control:
	var g: GridContainer = GridContainer.new()
	g.columns = 7
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	for t in ["", "Squadra", "V", "P", "PF", "PS", "Pt"]:
		g.add_child(TemaPixel.etichetta(t, 15, TemaPixel.MUTE))
	var tab: Variant = sv.d["tab"] if sr == sv.sr else Campionato.lg_tab(sv, sr)
	if not (tab is Dictionary):
		return g
	var nomi: Array = sv.d["mem"][sr]
	for i in nomi.size():
		var n: String = Calendario.ranking(tab, nomi)[i]
		var t: Dictionary = tab[n]
		var c: Color = TemaPixel.ACCENT if n == sv.team else TemaPixel.INK
		g.add_child(TemaPixel.etichetta(str(i + 1), 16, c))
		var nome: Label = TemaPixel.etichetta(n, 16, c)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		g.add_child(nome)
		for k in ["w", "l", "pf", "pa", "pts"]:
			g.add_child(TemaPixel.etichetta(str(int(t[k])), 16, c))
	return g


func _risultati(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var res: Array = sv.d.get("res", [])
	if res.is_empty():
		col.add_child(TemaPixel.etichetta("Nessuna partita giocata in questa stagione.", 17, TemaPixel.MUTE))
	for i in res.size():
		var r: Dictionary = res[i]
		var vinta: bool = int(r["su"]) > int(r["so"])
		col.add_child(TemaPixel.etichetta("%d. %s %d – %d %s" % [i + 1, sv.team, int(r["su"]), int(r["so"]), r["opp"]], 17, TemaPixel.GOOD if vinta else TemaPixel.BAD))
	return col
