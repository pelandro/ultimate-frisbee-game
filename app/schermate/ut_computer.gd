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
	var stato: Label = TemaPixel.etichetta(("Rosa: %d giocatori · Forza: %d (titolari %d/7) · Gettoni: %d" % [(ut["col"] as Array).size(), UltimateTeam.power(ut), (ut["sel"] as Array).size(), int(ut["coins"])]) if ha else "Apri il tuo primo pacchetto per iniziare.", 17, TemaPixel.INK)
	stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(stato)
	_turni(ut)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var due: HBoxContainer = HBoxContainer.new()
	due.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	due.add_theme_constant_override("separation", 16)
	scorri.add_child(due)
	var sinistra: VBoxContainer = _colonna_meta(due)
	var destra: VBoxContainer = _colonna_meta(due)
	_menu_ut(sinistra, ut, ha)
	if ha:
		var negozio: Button = TemaPixel.pulsante("Negozio", "sec")
		negozio.name = "negozio"
		negozio.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		negozio.add_theme_font_size_override("font_size", 15)
		negozio.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/ut_negozio.tscn"))
		destra.add_child(negozio)
		_obiettivi(destra, ut)
	_difficolta(destra, ut)
	var msg: String = str(ut["res"]) if str(ut["res"]) != "" else ("Schiera 7 titolari per giocare il turno." if (ut["st"] == "play" and ha and (ut["sel"] as Array).size() != 7) else "")
	if msg != "":
		var m: Label = TemaPixel.etichetta(msg, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		destra.add_child(m)


func _colonna_meta(dove: HBoxContainer) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	dove.add_child(v)
	return v


## PWA: #uMenu: «Gioca» e «Simula», la squadra, l'equipaggiamento e, a torneo finito, «Nuovo torneo».
func _menu_ut(dove: VBoxContainer, ut: Dictionary, ha: bool) -> void:
	var gioca_ok: bool = ut["st"] == "play" and ha and (ut["sel"] as Array).size() == 7
	if ut["st"] == "play" and ha:
		var r: int = mini(int(ut["round"]), 5)
		var o: Variant = ut["opp"][r] if r < (ut["opp"] as Array).size() else null
		var contro: String = "" if o == null else (("Contro %s · forza %d (tu %d)" % [o["name"], int(o["power"]), UltimateTeam.power(ut)]) if (ut["sel"] as Array).size() == 7 else "Scegli 7 titolari nella tua squadra")
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		dove.add_child(riga)
		var g: SchedaScelta = RiquadriCasa.tasto("gioca", "disco", "Gioca: %s" % UltimateTeam.UT_ROUNDS[r], contro, true, false, 56.0)
		g.disabled = not gioca_ok
		g.size_flags_stretch_ratio = 1.8
		g.pressed.connect(_gioca)
		riga.add_child(g)
		var s: SchedaScelta = RiquadriCasa.tasto("simula", "avanti", "Simula", "partita", false, false, 56.0)
		s.disabled = not gioca_ok
		s.pressed.connect(_simula)
		riga.add_child(s)
	if ha:
		var accessori: int = (ut["eq"]["on"] as Dictionary).size()
		for v in [["squadra", "roster", "La tua squadra", "%d giocatori · scegli i 7 titolari" % (ut["col"] as Array).size(), "res://app/schermate/ut_squadra.tscn"],
				["equipaggiamento", "maglia", "Equipaggiamento", ("%d/6 accessori · divisa" % accessori) if accessori > 0 else "Accessori e divisa", "res://app/schermate/ut_equipaggiamento.tscn"]]:
			var b: SchedaScelta = RiquadriCasa.tasto(v[0], v[1], v[2], v[3], false, false, 56.0)
			var scena: String = v[4]
			b.pressed.connect(func() -> void: get_tree().change_scene_to_file(scena))
			dove.add_child(b)
	if ut["st"] != "play":
		var nuovo: SchedaScelta = RiquadriCasa.tasto("nuovo_torneo", "coppa", "Nuovo torneo", "Tieni i tuoi giocatori e apri un nuovo pacchetto", true, false, 56.0)
		nuovo.pressed.connect(func() -> void:
			UltimateTeam.nuovo_torneo(ut)
			UtApp.salva()
			get_tree().change_scene_to_file("res://app/schermate/ut_computer.tscn"))
		dove.add_child(nuovo)


func _gioca() -> void:
	PartitaApp.ut_attivo = true
	PartitaApp.veloce = {}
	PartitaApp.allenamento_cfg = {}
	PartitaApp.torneo_attivo = false
	PartitaApp.carriera_attiva = false
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")


func _difficolta(dove: VBoxContainer, ut: Dictionary) -> void:
	var titolo: Label = TemaPixel.etichetta("Difficoltà", 10, TemaPixel.ACCENT)
	titolo.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	titolo.uppercase = true
	dove.add_child(titolo)
	var diff: HBoxContainer = HBoxContainer.new()
	diff.add_theme_constant_override("separation", 6)
	for i in UltimateTeam.UT_DIFF.size():
		var b: Button = TemaPixel.pulsante(str(UltimateTeam.UT_DIFF[i]["name"]), "acceso" if i == int(ut["d"]) else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			ut["d"] = i
			UtApp.salva()
			_mostra())
		diff.add_child(b)
	dove.add_child(diff)
	var plus: int = int(Punto.DIFF_PLUS[clampi(int(ut["d"]), 0, 3)])
	var nd: Label = TemaPixel.etichetta("%s Le avversarie hanno la forza del turno%s" % [UltimateTeam.UT_DIFF[int(ut["d"])]["txt"], (", con +%d a tutte le statistiche." % plus) if plus != 0 else "."], 15, TemaPixel.MUTE)
	nd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(nd)


## I tre obiettivi da riscuotere (PWA: #uObj, .chal): titolo, avanzamento e premio, il tasto a destra e una riga sotto.
func _obiettivi(dove: VBoxContainer, ut: Dictionary) -> void:
	var n: int = 0
	for o in UltimateTeam.UT_OBJ:
		if ut["claimed"].get(o["id"]):
			continue
		n += 1
		if n > 3:
			break
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		var testi: VBoxContainer = VBoxContainer.new()
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testi.add_theme_constant_override("separation", 0)
		riga.add_child(testi)
		for pezzo in [[str(o["txt"]), 17, TemaPixel.INK], ["%s · premio %d gettoni" % [UltimateTeam.obj_pr(ut, o["id"]), int(o["rw"])], 14, TemaPixel.MUTE]]:
			var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			testi.add_child(l)
		var ok: bool = UltimateTeam.obj_ok(ut, o["id"])
		var b: Button = TemaPixel.pulsante("Riscuoti" if ok else "In corso", "go")
		b.add_theme_font_size_override("font_size", 15)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not ok
		b.pressed.connect(func() -> void:
			UltimateTeam.riscuoti(ut, o["id"])
			UtApp.salva()
			_mostra())
		riga.add_child(b)
		dove.add_child(riga)
		var linea: ColorRect = ColorRect.new()
		linea.color = Color("#1c2a40")
		linea.custom_minimum_size = Vector2(0, 2)
		dove.add_child(linea)


## I sei turni (PWA: #uRounds, .uchip): quello in corso pieno di giallo, quelli passati in verde, quello perso in rosso.
func _turni(ut: Dictionary) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	for i in 6:
		var fatto: bool = ut["st"] == "won" or i < int(ut["round"])
		var ora: bool = not fatto and i == int(ut["round"])
		var perso: bool = ora and ut["st"] == "out"
		var fondo: Color = TemaPixel.ACCENT if ora and not perso else Color("#3f5a80")
		var tinta: Color = TemaPixel.BAD if perso else (TemaPixel.GOOD if fatto else (TemaPixel.ACCENT_INK if ora else TemaPixel.INK))
		var p: PanelContainer = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", TemaPixel.riquadro(fondo, Color.BLACK, 3, Vector2(2, 6)))
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var a: Label = TemaPixel.etichetta(str(UltimateTeam.UT_ROUNDS[i]), 11, tinta)
		var b: Label = TemaPixel.etichetta(str(UltimateTeam.UT_POWERS[i]), 14, tinta, true)
		for l in [a, b]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			v.add_child(l)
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
