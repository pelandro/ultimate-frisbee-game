class_name SchermataCarrieraCampionato
extends GuscioCarriera
## Il campionato (PWA: schermata «event», renderEvent): le classifiche (le tre serie italiane, le Conference degli USA o i gironi della tua lega europea), le fasi finali delle leghe europee e i risultati
## della tua stagione. Provvisoria (tappa M6): mancano statistiche, premi, albo d'oro e tabellone grafico dei playoff.

var _scheda: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Campionato", "res://app/schermate/carriera_home.tscn")
	_mostra()
	fumetto.call_deferred("event")


## Le classifiche da mostrare: [chiave, etichetta, tabella, nomi]. La prima e' la tua.
func _schede(sv: StatoCarriera) -> Array:
	var out: Array = []
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		out.append(["_mio", StagioneUsa.conf_name(U["cf"]), sv.d["tab"], sv.d["mem"][sv.sr]])
		var lg: Variant = sv.d.get("lg")
		for c in StagioneUsa.ck():
			if c != U["cf"] and lg is Dictionary and lg.has(c):
				out.append([c, StagioneUsa.conf_name(c), lg[c]["tab"], U["conf"][c]])
	elif Mondo.is_ln(sv):
		var ps: Array = StagioneLega.comp(sv)["pools"]
		var tr: Dictionary = StagioneLega.tier_def(sv)
		for i in ps.size():
			var t: Variant = StagioneLega.pool_tab(sv, i)
			if t != null:
				var nome: String = str(tr["name"]) if ps.size() == 1 else "Girone " + FormatiLeghe.pool_name(tr, i)
				out.append(["_mio" if i == int(sv.d["ln"]["pi"]) else "p%d" % i, nome, t, ps[i]])
	else:
		for s in Campionato.SERIE:
			var t2: Variant = sv.d["tab"] if s == sv.sr else Campionato.lg_tab(sv, s)
			if t2 is Dictionary:
				out.append(["_mio" if s == sv.sr else s, Campionato.SERIES_NAME[s], t2, sv.d["mem"][s]])
	return out


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var schede: Array = _schede(sv)
	if _scheda == "" and not schede.is_empty():
		_scheda = schede[0][0]
	var barra: ScrollContainer = ScrollContainer.new()
	barra.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	barra.custom_minimum_size = Vector2(0, 52)
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 6)
	barra.add_child(tab)
	var voci: Array = schede.map(func(x: Array) -> Array: return [x[0], x[1]])
	if Mondo.is_ln(sv) and sv.d["ln"].get("F") != null:
		voci.append(["fasi", "Fasi finali"])
	voci.append(["risultati", "Risultati"])
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if _scheda == v[0] else "sec")
		b.pressed.connect(func() -> void:
			_scheda = v[0]
			_mostra())
		tab.add_child(b)
	corpo.add_child(barra)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	if _scheda == "risultati":
		scorri.add_child(_risultati(sv))
	elif _scheda == "fasi":
		scorri.add_child(_fasi(sv))
	else:
		for x in schede:
			if x[0] == _scheda:
				scorri.add_child(_tabella(sv, x[2], x[3]))


func _tabella(sv: StatoCarriera, tab: Dictionary, nomi: Array) -> Control:
	var g: GridContainer = GridContainer.new()
	g.columns = 7
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	for t in ["", "Squadra", "V", "P", "PF", "PS", "Pt"]:
		g.add_child(TemaPixel.etichetta(t, 15, TemaPixel.MUTE))
	var ord: Array = Calendario.ranking(tab, nomi)
	for i in ord.size():
		var n: String = ord[i]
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


## Le fasi finali delle leghe europee: ogni livello del tabellone con le partite del turno in corso e quelle giocate.
func _fasi(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	var F: Variant = sv.d["ln"].get("F")
	if not (F is Dictionary):
		col.add_child(TemaPixel.etichetta("Le fasi finali cominciano a fine girone.", 17, TemaPixel.MUTE))
		return col
	for lv in F["lv"]:
		var titolo: String = str(lv.get("tag", "Posti %d°–%d°" % [int(lv["base"]), int(lv["base"]) + (lv["T"] as Array).size() - 1]))
		col.add_child(TemaPixel.etichetta(titolo, 18, TemaPixel.ACCENT))
		for rd in lv["R"].size():
			for m in lv["R"][rd]:
				if m[0] == null or m[1] == null:
					continue
				var testo: String = "%s – %s" % [m[0], m[1]]
				if m[2] != null:
					testo = "%s %d – %d %s" % [m[0], int(m[2]), int(m[3]), m[1]]
				var mia: bool = m[0] == sv.team or m[1] == sv.team
				col.add_child(TemaPixel.etichetta(testo, 16, TemaPixel.ACCENT if mia else TemaPixel.INK))
	return col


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
