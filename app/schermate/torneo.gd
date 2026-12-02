class_name SchermataTorneo
extends GuscioSchermata
## Il torneo personalizzato (PWA: schermata «tourn», renderTourn in 40-modalita/03-torneo.js): si crea (filtri per trovare la tua squadra, quante squadre, da dove arrivano le
## avversarie, difficolta' e durata) e poi si gioca turno per turno sul tabellone; «Simula» gioca la partita al posto tuo.

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const SQUADRE: Array = [[4, "4 · semifinali e finale"], [8, "8 · dai quarti"], [16, "16 · dagli ottavi"]]
const AVVERSARIE: Array = [["lg", "Dal suo campionato"], ["grp", "Dalla sua serie"], ["all", "Da tutti i campionati"]]
const DURATE: Array = [[7, "Arcade · 7 punti"], [11, "Competitiva · 11 punti"], [15, "Lunga · 15 punti"]]
const INTRO: String = "Crea un torneo a eliminazione diretta con le squadre vere: scegli la tua (di qualsiasi campionato), quante partecipano e da dove arrivano le avversarie: le squadre femminili giocano solo tra loro. Le tue partite le giochi (o le simuli), le altre vengono simulate. Il torneo resta salvato finché non ne crei un altro."

## PWA: TN_SET. Le scelte restano finche' il gioco e' aperto.
static var scelte: Dictionary = {"team": "", "size": 8, "pool": "lg", "d": 0, "len": 7}

var _filtri: Dictionary = {"div": "", "lg": "", "grp": "", "cerca": ""}
var _tendine: Dictionary = {}
var _nota: Label
var _vai: Button
var _senza_forza: Array[int] = []   # le righe della lista «La tua squadra» che aspettano la forza (si calcola un poco a fotogramma)


func _ready() -> void:
	Torneo.carica()
	costruisci("Torneo")
	_mostra()


## La forza di ogni club costa qualche millisecondo: si scrive nella lista poco alla volta, senza fermare il telefono.
func _prepara_forze() -> int:
	if _senza_forza.is_empty():
		return LavoriInterfaccia.Esito.FINITO
	var i: int = _senza_forza.back()
	var squadre: Tendina = _tendine["team"]
	if not SchermataPartitaVeloce.prepara_forza(str(squadre.get_item_metadata(i))):
		return LavoriInterfaccia.Esito.ATTESA
	_senza_forza.pop_back()
	_scrivi_forza(squadre, i)
	return LavoriInterfaccia.Esito.AVANZATO


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())

func _scrivi_forza(squadre: Tendina, i: int) -> void:
	var n: String = str(squadre.get_item_metadata(i))
	squadre.set_item_text(i, "%s (%d)" % [n, SchermataPartitaVeloce.forza(n)])
	if i == squadre.selected:
		squadre.text = squadre.get_item_text(i)


## PWA: femNow (tourn): il torneo di una squadra femminile.
func _dichiara_genere() -> void:
	var T: Dictionary = Torneo.attuale
	ContestoTesti.dichiara(self, Mondo.club_donne(str(scelte["team"] if T.is_empty() else T["team"])))


func _mostra() -> void:
	_senza_forza.clear()
	Navigazione.lavori.annulla(get_instance_id())
	if Torneo.attuale.is_empty() and (str(scelte["team"]) == "" or not Torneo.club().has(scelte["team"])):
		scelte["team"] = CarrieraApp.sv.team if CarrieraApp.attiva() and Torneo.club().has(CarrieraApp.sv.team) else "Grem"
	_dichiara_genere()
	for c in corpo.get_children():
		corpo.remove_child(c)
		c.queue_free()
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	if Torneo.attuale.is_empty():
		_creazione(col)
	else:
		_tabellone(col)


func _nota_in(dove: Container, testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(l)
	return l


# ---------------------------------------------------------------- creazione

func _creazione(col: VBoxContainer) -> void:
	_nota_in(col, INTRO)
	var g: GridContainer = GridContainer.new()   # .tnset: due colonne
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 8)
	# al massimo 640 di larghezza (.tnset): lo spazio in piu' resta a destra
	var stretta: MarginContainer = MarginContainer.new()
	stretta.add_theme_constant_override("margin_right", maxi(0, int(get_viewport_rect().size.x) - Layout.margine("left") - Layout.margine("right") - 40 - 640))
	stretta.add_child(g)
	col.add_child(stretta)
	var cerca: LineEdit = LineEdit.new()
	cerca.name = "cerca"
	cerca.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	cerca.add_theme_font_size_override("font_size", 18)
	cerca.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.CHIP, Color.BLACK, 3, Vector2(8, 4)))
	cerca.text_changed.connect(func(t: String) -> void:
		_filtri["cerca"] = t
		_filtra())
	_campo(g, "Cerca squadra", cerca)
	_tendine = {}
	var leghe: Array = [["", "Tutti"]]
	for lk in SchermataPartitaVeloce.LEGHE_ORDINE:
		leghe.append([lk, _nome_lega(lk)])
	for v in [["div", "Divisione", [["", "Tutte"], ["m", "Open e Men"], ["w", "Women"]], _filtri["div"]], ["lg", "Campionato", leghe, _filtri["lg"]], ["grp", "Serie o livello", [["", "Tutte"]], ""], ["team", "La tua squadra", [], ""],
			["size", "Squadre", SQUADRE, scelte["size"]], ["pool", "Avversarie", AVVERSARIE, scelte["pool"]], ["d", "Difficoltà", range(4).map(func(i: int) -> Array: return [i, DIFFICOLTA[i]]), scelte["d"]], ["len", "Durata", DURATE, scelte["len"]]]:
		var t: Tendina = Tendina.new()
		t.name = "tendina_" + str(v[0])
		t.riempi(v[2], v[3])
		_tendine[v[0]] = t
		var chiave: String = v[0]
		t.scelta.connect(func(valore: Variant) -> void: _cambiata(chiave, valore))
		_campo(g, v[1], t)
	_nota = _nota_in(col, "")
	_vai = TemaPixel.pulsante("Crea il torneo", "go")
	_vai.name = "crea"
	_vai.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_vai.pressed.connect(func() -> void:
		Torneo.crea(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF), scelte["team"], scelte["size"], scelte["pool"], scelte["d"], scelte["len"])
		_mostra())
	col.add_child(_vai)
	_filtra()


func _campo(dove: GridContainer, titolo: String, controllo: Control) -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.add_child(TemaPixel.etichetta(titolo, 18, TemaPixel.ACCENT))
	controllo.custom_minimum_size.y = 36
	v.add_child(controllo)
	dove.add_child(v)


## PWA: LEAGUES[].name.
static func _nome_lega(lk: String) -> String:
	match lk:
		"IT":
			return "Campionato italiano"
		"US":
			return "USA Men’s Club"
		"UW":
			return str(Campionato.SERIES_NAME["UW"])
		_:
			return str(FormatiLeghe.def(lk)["name"])


func _cambiata(chiave: String, valore: Variant) -> void:
	if chiave in ["div", "lg", "grp"]:
		_filtri[chiave] = valore
		_filtra()
		return
	scelte[chiave] = valore
	if chiave == "team":
		var squadre: Tendina = _tendine["team"]
		if _senza_forza.has(squadre.selected):
			_senza_forza.erase(squadre.selected)
			_senza_forza.append(squadre.selected)
		_dichiara_genere()
	_aggiorna_nota()


## PWA: tnFilterTeams(). Le categorie e le squadre che restano con i filtri scelti.
func _filtra() -> void:
	var categorie: Array = []
	for n in Torneo.catalogo(_filtri["div"], _filtri["lg"]):
		if not categorie.has(Torneo.serie_di(n)):
			categorie.append(Torneo.serie_di(n))
	if not categorie.has(_filtri["grp"]):
		_filtri["grp"] = ""
	(_tendine["grp"] as Tendina).riempi([["", "Tutte"]] + categorie.map(func(c: String) -> Array: return [c, c]), _filtri["grp"])
	var nomi: Array = Torneo.catalogo(_filtri["div"], _filtri["lg"], _filtri["grp"], _filtri["cerca"])
	if not nomi.has(scelte["team"]) and not nomi.is_empty():
		scelte["team"] = nomi[0]
	var voci: Array = []
	var ultimo: String = ""
	for n in nomi:
		var titolo: String = "%s · %s" % [SchermataPartitaVeloce.linguetta(SchermataPartitaVeloce.lega_di(n)), Torneo.serie_di(n)]
		if titolo != ultimo:
			voci.append([null, titolo])
			ultimo = titolo
		voci.append([n, n])
	var squadre: Tendina = _tendine["team"]
	squadre.riempi(voci, scelte["team"])
	_senza_forza.clear()
	for i in range(squadre.item_count - 1, -1, -1):   # si prendono dal fondo: prima le righe in cima
		if squadre.get_item_metadata(i) != null:
			_senza_forza.append(i)
	if squadre.selected >= 0:
		_senza_forza.erase(squadre.selected)
		_senza_forza.append(squadre.selected)
	Navigazione.lavori.accoda(get_instance_id(), _prepara_forze)
	_vai.disabled = nomi.is_empty()
	_dichiara_genere()
	_aggiorna_nota()


## PWA: tnPoolPreview(). Da dove arrivano le avversarie, in numeri.
func _aggiorna_nota() -> void:
	if (_tendine["team"] as Tendina).selected < 0:
		_nota.text = "Nessuna squadra trovata."
		return
	var resto: int = int(scelte["size"]) - 1
	var parti: PackedStringArray = PackedStringArray()
	for g in Torneo.gruppi(scelte["team"], scelte["pool"]):
		var n: int = mini(resto, (g[0] as Array).size())
		if n > 0:
			parti.append("%d %s" % [n, g[1]])
		resto -= n
	_nota.text = "Avversarie: " + " · ".join(parti)


# ---------------------------------------------------------------- tabellone

func _tabellone(col: VBoxContainer) -> void:
	var T: Dictionary = Torneo.attuale
	if T["st"] == "play":
		var opp: String = Torneo.avversario()
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var gioca: SchedaScelta = _grande("gioca", "Gioca: %s" % Torneo.nome_turno((Torneo.turno_corrente() as Array).size()), "Contro %s · forza %d (tu %d)" % [opp, SchermataPartitaVeloce.forza(opp), SchermataPartitaVeloce.forza(T["team"])], true)
		gioca.pressed.connect(func() -> void:
			Navigazione.apri(Navigazione.PARTITA, func() -> void:
				PartitaApp.torneo_attivo = true
				PartitaApp.veloce = {}
				PartitaApp.allenamento_cfg = {}
				PartitaApp.misura = false
				PartitaApp.livello_stadio = -1))
		r.add_child(gioca)
		var sim: SchedaScelta = _grande("simula", "Simula", "partita", false)
		sim.size_flags_stretch_ratio = 0.35
		sim.pressed.connect(func() -> void:
			if Navigazione.sta_aprendo(Navigazione.PARTITA):
				return
			StatisticheAnonime.istanza.conta("torneo", true)
			var x: Dictionary = Torneo.simula_la_tua(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF))
			Torneo.messaggio = "%s %d – %d %s. %s" % [T["team"], x["su"], x["so"], x["contro"], x["messaggio"]]
			_mostra())
		r.add_child(sim)
		col.add_child(r)
	else:
		col.add_child(TemaPixel.etichetta(("Hai vinto il torneo con %s!" % T["team"]) if T["st"] == "won" else ("Eliminati. Vince %s." % T["champ"]), 24, TemaPixel.GOOD if T["st"] == "won" else TemaPixel.BAD))
	if Torneo.messaggio != "":
		var m: Label = _nota_in(col, Torneo.messaggio)
		m.add_theme_color_override("font_color", TemaPixel.ACCENT)
	var scorri: ScrollContainer = ScrollContainer.new()   # il tabellone scorre di lato
	scorri.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	var colonne: HBoxContainer = HBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(colonne)
	for ri in (T["rounds"] as Array).size():
		var t: Array = T["rounds"][ri]
		var res: Variant = T["res"][ri] if ri < (T["res"] as Array).size() else null
		var turno: VBoxContainer = VBoxContainer.new()
		turno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		turno.add_theme_constant_override("separation", 5)
		turno.add_child(TemaPixel.titolo(Torneo.nome_turno(t.size()), 9))
		for i in range(0, t.size(), 2):
			turno.add_child(_partita(t[i], t[i + 1], res[i / 2] if res != null else null, T["team"]))
		colonne.add_child(turno)
	var basso: HBoxContainer = HBoxContainer.new()
	basso.add_theme_constant_override("separation", 12)
	var nuovo: Button = TemaPixel.pulsante("Nuovo torneo", "sec")
	nuovo.name = "nuovo"
	nuovo.pressed.connect(_chiedi_nuovo)
	basso.add_child(nuovo)
	var info: Label = TemaPixel.etichetta("Difficoltà: %s · si vince a %d punti" % [DIFFICOLTA[clampi(int(T["d"]), 0, 3)], int(T["len"])], 16, TemaPixel.MUTE)
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	basso.add_child(info)
	col.add_child(basso)


## I due grandi pulsanti sopra il tabellone (.hbtn): titolo e riga sotto.
func _grande(nome: String, titolo: String, sotto: String, dorato: bool) -> SchedaScelta:
	var b: SchedaScelta = SchedaScelta.new(null, "", Vector2(14, 5), 56.0)
	b.name = nome
	if dorato:
		TemaPixel.stile_pulsante(b, "go")
	var inchiostro: Color = TemaPixel.ACCENT_INK if dorato else TemaPixel.INK
	b.riga(titolo, 22, inchiostro)
	b.riga(sotto, 15, inchiostro if dorato else TemaPixel.MUTE)
	return b


func _partita(a: String, b: String, r: Variant, mio: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	p.custom_minimum_size = Vector2(200, 0)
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
	var in_corso: bool = Torneo.attuale["st"] == "play"
	conferma("Creare un nuovo torneo?", ("Perderai il turno in corso (%s) e i risultati del torneo." % Torneo.nome_turno((Torneo.turno_corrente() as Array).size())) if in_corso else "Il tabellone attuale sarà sostituito.", "Nuovo torneo", in_corso, func() -> void:
		Torneo.nuovo()
		Torneo.messaggio = ""
		_mostra())
