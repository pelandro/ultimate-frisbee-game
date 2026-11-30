class_name SchermataUtComputer
extends GuscioSchermata
## Ultimate Team contro il computer (PWA: schermata «ut», renderUT): la rosa e la forza, gli obiettivi, i sei turni del torneo, «Gioca» e «Simula», la squadra, l'equipaggiamento, il Negozio e la difficolta'.
## Un pacchetto in attesa si apre subito (come nella PWA, dove non c'e' il pulsante «Apri»). Provvisoria (tappa M6).


func _ready() -> void:
	if not UtApp.caricata():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	if not (UtApp.ut["packs"] as Array).is_empty():
		UtPacchetto.indietro = "res://app/schermate/ut_computer.tscn"
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_pacchetto.tscn")
		return
	costruisci("Ultimate Team", "res://app/schermate/ut_modalita.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	var ha: bool = not (ut["col"] as Array).is_empty()
	var gioca_ok: bool = ut["st"] == "play" and ha and (ut["sel"] as Array).size() == 7
	var stato: Label = TemaPixel.etichetta(("Rosa: %d giocatori · Forza: %d (titolari %d/7) · Gettoni: %d" % [(ut["col"] as Array).size(), UltimateTeam.power(ut), (ut["sel"] as Array).size(), int(ut["coins"])]) if ha else "Apri il tuo primo pacchetto per iniziare.", 18, TemaPixel.INK)
	stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(stato)
	if ha:
		_obiettivi(ut)
	_turni(ut)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	if ut["st"] == "play" and ha:
		var r: int = mini(int(ut["round"]), 5)
		var o: Variant = ut["opp"][r] if r < (ut["opp"] as Array).size() else null
		col.add_child(TemaPixel.etichetta("Gioca: %s" % UltimateTeam.UT_ROUNDS[r], 22, TemaPixel.ACCENT))
		col.add_child(TemaPixel.etichetta(("Contro %s · forza %d (tu %d)" % [o["name"], int(o["power"]), UltimateTeam.power(ut)]) if (o != null and (ut["sel"] as Array).size() == 7) else "Scegli 7 titolari nella tua squadra", 17, TemaPixel.MUTE))
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		var g: Button = TemaPixel.pulsante("Gioca", "go")
		g.disabled = not gioca_ok
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.pressed.connect(func() -> void:
			PartitaApp.ut_attivo = true
			PartitaApp.veloce = {}
			PartitaApp.allenamento_cfg = {}
			PartitaApp.torneo_attivo = false
			PartitaApp.carriera_attiva = false
			PartitaApp.misura = false
			PartitaApp.livello_stadio = -1
			get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
		riga.add_child(g)
		var s: Button = TemaPixel.pulsante("Simula", "sec")
		s.disabled = not gioca_ok
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.pressed.connect(_simula)
		riga.add_child(s)
		col.add_child(riga)
	var menu: HBoxContainer = HBoxContainer.new()
	menu.add_theme_constant_override("separation", 6)
	for v in [["La tua squadra", "res://app/schermate/ut_squadra.tscn"], ["Equipaggiamento", "res://app/schermate/ut_equipaggiamento.tscn"], ["Negozio", "res://app/schermate/ut_negozio.tscn"]]:
		var b: Button = TemaPixel.pulsante(v[0], "sec")
		b.disabled = not ha
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(v[1]))
		menu.add_child(b)
	col.add_child(menu)
	if ut["st"] != "play":
		var nuovo: Button = TemaPixel.pulsante("Nuovo torneo", "go")
		nuovo.pressed.connect(func() -> void:
			UltimateTeam.nuovo_torneo(ut)
			UtApp.salva()
			get_tree().change_scene_to_file("res://app/schermate/ut_computer.tscn"))
		col.add_child(nuovo)
	# difficolta'
	col.add_child(TemaPixel.etichetta("Difficoltà", 16, TemaPixel.MUTE))
	var diff: HBoxContainer = HBoxContainer.new()
	diff.add_theme_constant_override("separation", 4)
	for i in UltimateTeam.UT_DIFF.size():
		var b2: Button = TemaPixel.pulsante(str(UltimateTeam.UT_DIFF[i]["name"]), "acceso" if i == int(ut["d"]) else "sec")
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(func() -> void:
			ut["d"] = i
			UtApp.salva()
			_mostra())
		diff.add_child(b2)
	col.add_child(diff)
	var plus: int = int(Punto.DIFF_PLUS[clampi(int(ut["d"]), 0, 3)])
	var nd: Label = TemaPixel.etichetta("%s Le avversarie hanno la forza del turno%s" % [UltimateTeam.UT_DIFF[int(ut["d"])]["txt"], (", con +%d a tutte le statistiche." % plus) if plus != 0 else "."], 15, TemaPixel.MUTE)
	nd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nd)
	var msg: String = str(ut["res"]) if str(ut["res"]) != "" else ("Schiera 7 titolari per giocare il turno." if (ut["st"] == "play" and ha and (ut["sel"] as Array).size() != 7) else "")
	if msg != "":
		var m: Label = TemaPixel.etichetta(msg, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(m)


## I tre obiettivi da riscuotere (PWA: #uObj).
func _obiettivi(ut: Dictionary) -> void:
	var n: int = 0
	for o in UltimateTeam.UT_OBJ:
		if ut["claimed"].get(o["id"]):
			continue
		n += 1
		if n > 3:
			break
		var riga: HBoxContainer = HBoxContainer.new()
		var t: Label = TemaPixel.etichetta("%s · %s · premio %d gettoni" % [o["txt"], UltimateTeam.obj_pr(ut, o["id"]), int(o["rw"])], 15, TemaPixel.MUTE)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		riga.add_child(t)
		var ok: bool = UltimateTeam.obj_ok(ut, o["id"])
		var b: Button = TemaPixel.pulsante("Riscuoti" if ok else "In corso", "go" if ok else "sec")
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not ok
		b.pressed.connect(func() -> void:
			UltimateTeam.riscuoti(ut, o["id"])
			UtApp.salva()
			_mostra())
		riga.add_child(b)
		corpo.add_child(riga)


## I sei turni (PWA: #uRounds).
func _turni(ut: Dictionary) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 4)
	for i in 6:
		var stato: String = ""
		if ut["st"] == "won" or i < int(ut["round"]):
			stato = "fatto"
		elif i == int(ut["round"]):
			stato = "perso" if ut["st"] == "out" else "in corso"
		var c: Color = TemaPixel.GOOD if stato == "fatto" else (TemaPixel.BAD if stato == "perso" else (TemaPixel.ACCENT if stato == "in corso" else TemaPixel.MUTE))
		var p: PanelContainer = TemaPixel.pannello()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var a: Label = TemaPixel.etichetta(str(UltimateTeam.UT_ROUNDS[i]), 11, c)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		a.clip_text = true
		v.add_child(a)
		var b: Label = TemaPixel.etichetta(str(UltimateTeam.UT_POWERS[i]), 16, c, true)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(b)
		p.add_child(v)
		riga.add_child(p)
	corpo.add_child(riga)


## PWA: simUTMatch + showSim. La partita si gioca da sola con la forza di oggi; poi il risultato.
func _simula() -> void:
	StatisticheAnonime.istanza.conta("utteam", true)
	var r: Dictionary = UltimateTeam.sim_match(UtApp.ut, UtApp.rng())
	if r.is_empty():
		return
	UtApp.salva()
	var col: VBoxContainer = finestra("Vittoria!" if r["win"] else "Sconfitta", "Ultimate Team %d – %d %s\n%s" % [r["a"], r["b"], r["opp"]["name"], r["msg"]], 560.0)
	var ok: Button = TemaPixel.pulsante("Ok", "go")
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		get_tree().change_scene_to_file("res://app/schermate/ut_computer.tscn"))
	col.add_child(ok)
