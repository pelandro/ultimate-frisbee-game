class_name SchermataPartitaVeloce
extends GuscioSchermata
## La partita veloce (PWA: schermata «quick», 03-ultimate-team-veloce.html, renderQuick, updateQuick, qDivSet): in alto la divisione, i riquadri della tua squadra (blu) e dell'avversaria
## (rossa) con «Cambia» e lo scambio, poi difficolta', durata e chi inizia in attacco, e «Gioca». Le squadre sono quelle di tutti i campionati (PWA: qLgs, qDivAll, qGrps), le rose quelle di
## qRoster: la tua con 9 giocatori almeno, l'avversaria con 7, con lo stesso seme «qm|club».

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const DURATE: Array = [[7, "Arcade · 7"], [11, "Competitiva · 11"], [15, "Lunga · 15"]]
const NOTE_DIFFICOLTA: Array = ["", "Avversari con +2 a tutte le statistiche.", "Avversari con +4 a tutte le statistiche.", "Traiettoria del lancio solo all’inizio. Avversari con +6 a tutte le statistiche."]

const LEGHE_ORDINE: Array = ["IT", "US", "BE", "FR", "DE", "UK", "IW", "UKW", "BEW", "FRW", "DEW", "UW"]   # come LEAGUES della PWA

## PWA: QM. Le scelte restano finche' il gioco e' aperto. {div, a, b, d, len, s}; s: chi inizia in attacco (0 = tua/blu, 1 = avversaria/rossa).
static var scelte: Dictionary = {"div": "", "a": "", "b": "", "d": 0, "len": 7, "s": 1}
static var _lega_per_club: Dictionary = {}
static var _forze: Dictionary = {}      # forza di ogni club (cache, come qPowCache)

var _col: VBoxContainer
var _gioca: Button
var _div_tasti: HBoxContainer


static func rosa(nome: String, minimo: int) -> Array:
	if ClubUsa.team().has(nome) or FormatiLeghe.by().has(nome):
		return Mondo.foreign_roster(nome, "qm|" + nome, CarrieraApp.sv.season if CarrieraApp.attiva() else 1)   # PWA: qRoster (US_TEAM / LN_BY: foreignRoster)
	var real: Dictionary = Dati.italia()["real"]
	if real.has(nome):
		return RoseVere.real_roster(real[nome], "qm|" + nome, Italia.real_opt(nome, minimo), Precocita.valore)
	return GenerazioneRose.make_roster(float(Dati.italia()["team"][nome]["power"]), "qm|" + nome)


## PWA: qPower(n), con i decimali (serve a trovare l'avversaria piu' vicina).
static func forza_vera(nome: String) -> float:
	if not _forze.has(nome):
		_forze[nome] = Potenza.roster_power(rosa(nome, 7))
	return float(_forze[nome])


## La forza come si legge nelle schermate.
static func forza(nome: String) -> int:
	return int(Js.arrotonda(forza_vera(nome)))


## PWA: qLgs(d). I campionati della divisione.
static func leghe(div: String) -> Array:
	return LEGHE_ORDINE.filter(func(lk: String) -> bool: return Mondo.lega_donne(lk) == (div == "w"))


## PWA: LEAGUES[].clubs(), tutti o di una categoria.
static func club(lk: String, gruppo: String = "") -> Array:
	var tutti: Array
	if lk == "IT":
		tutti = Dati.italia()["serie"]["A"] + Dati.italia()["serie"]["B"] + Dati.italia()["serie"]["C"]
	elif lk == "US" or lk == "UW":
		tutti = ClubUsa.clubs(lk)
	else:
		tutti = Mondo.ln_clubs(lk)
	return tutti if gruppo == "" else tutti.filter(func(n: String) -> bool: return gruppo_di(n) == gruppo)


## PWA: qCatMap, qLgOf.
static func lega_di(n: String) -> String:
	if _lega_per_club.is_empty():
		for lk in LEGHE_ORDINE:
			for nome in club(lk):
				if not _lega_per_club.has(nome):
					_lega_per_club[nome] = lk
	return _lega_per_club.get(n, "IT")


## PWA: qGrp(n). «Serie A», «N1», «Northeast Conference».
static func gruppo_di(n: String) -> String:
	var t: String = LegaIncrociata.club_league_txt(n)
	var virgola: int = t.rfind(", ")
	var punto: int = t.rfind(" · ")
	var i: int = maxi(virgola + 2 if virgola >= 0 else 0, punto + 3 if punto >= 0 else 0)
	return t.substr(i) if i > 0 else t


## PWA: qGrps(l). Le categorie di un campionato, nell'ordine dei club.
static func gruppi(lk: String) -> Array:
	var out: Array = []
	for n in club(lk):
		var g: String = gruppo_di(n)
		if not out.has(g):
			out.append(g)
	return out


## PWA: qLgTab. Il nome breve di un campionato nelle linguette.
static func linguetta(lk: String) -> String:
	match lk:
		"IT":
			return "Italia"
		"US":
			return "USA"
		"UW":
			return "USA Women"
		_:
			return str(FormatiLeghe.def(lk)["cc"])


static func _di_divisione(div: String) -> Array:
	var out: Array = []
	for lk in leghe(div):
		out.append_array(club(lk))
	return out


## PWA: qDivSet(d). Le due squadre devono essere della divisione: se non lo sono, la tua (carriera o Grem) e l'avversaria piu' vicina in forza, meglio se dello stesso campionato.
static func prepara_divisione(div: String) -> void:
	scelte["div"] = div
	var tutti: Array = _di_divisione(div)
	if not tutti.has(scelte["a"]):
		var mia: String = CarrieraApp.sv.team if CarrieraApp.attiva() else ""
		scelte["a"] = mia if tutti.has(mia) else (str(tutti[1]) if div == "w" else "Grem")
	if not tutti.has(scelte["b"]) or scelte["b"] == scelte["a"]:
		var potenza: float = forza_vera(scelte["a"])
		var lega: String = lega_di(scelte["a"])
		var altri: Array = tutti.filter(func(n: String) -> bool: return n != scelte["a"])
		var vicini: Array = altri.filter(func(n: String) -> bool: return lega_di(n) == lega)
		var da: Array = vicini if not vicini.is_empty() else altri
		var avversaria: String = da[0]
		var distanza: float = absf(forza_vera(avversaria) - potenza)
		for i in range(1, da.size()):
			var costo: float = absf(forza_vera(da[i]) - potenza)
			if costo < distanza:   # a parità di forza resta il primo club, come nell'ordinamento stabile
				avversaria = da[i]
				distanza = costo
		scelte["b"] = avversaria


func _ready() -> void:
	if scelte["div"] == "":
		scelte["div"] = "w" if CarrieraApp.attiva() and Mondo.donne_ora(CarrieraApp.sv) else "m"
	prepara_divisione(scelte["div"])
	costruisci("Partita veloce")
	_div_tasti = HBoxContainer.new()
	_div_tasti.add_theme_constant_override("separation", 6)
	in_testata(_div_tasti)
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le scelte scorrono, «Gioca» resta sempre in vista sotto
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.alignment = BoxContainer.ALIGNMENT_CENTER   # le scelte stanno al centro dell'altezza, non schiacciate in alto
	_col.add_theme_constant_override("separation", 16)
	scorri.add_child(_col)
	_gioca = TemaPixel.pulsante("Gioca", "go")
	_gioca.name = "gioca"
	_gioca.custom_minimum_size = Vector2(280, 52)
	_gioca.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_gioca.pressed.connect(_avvia)
	corpo.add_child(_gioca)
	_disegna()


## PWA: qDivSet dal selettore in alto.
func _imposta_divisione(d: String) -> void:
	prepara_divisione(d)
	_disegna()


func _disegna() -> void:
	ContestoTesti.dichiara(self, scelte["div"] == "w")
	for c in _div_tasti.get_children():
		_div_tasti.remove_child(c)
		c.queue_free()
	for d in [["m", "Maschile"], ["w", "Femminile"]]:
		var b: Button = TemaPixel.pulsante(d[1], "acceso" if scelte["div"] == d[0] else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(_imposta_divisione.bind(d[0]))
		_div_tasti.add_child(b)
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	var squadre: HBoxContainer = HBoxContainer.new()
	squadre.add_theme_constant_override("separation", 8)
	_col.add_child(squadre)
	_squadra(squadre, "a", "La tua squadra · blu", Color("#6fa8f0"))
	var scambia: Button = TemaPixel.pulsante("⇄", "sec")
	scambia.name = "scambia"
	scambia.tooltip_text = "Scambia le squadre"
	scambia.custom_minimum_size = Vector2(38, 38)
	scambia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scambia.pressed.connect(func() -> void:
		var a: String = scelte["a"]
		scelte["a"] = scelte["b"]
		scelte["b"] = a
		_disegna())
	squadre.add_child(scambia)
	_squadra(squadre, "b", "Avversaria · rossa", Color("#ff6b70"))
	var imp: VBoxContainer = _riquadro(_col, "Impostazioni della partita", TemaPixel.ACCENT)
	_riga(imp, "Difficoltà", "d", DIFFICOLTA.map(func(t: String) -> Array: return [DIFFICOLTA.find(t), t]), NOTE_DIFFICOLTA[scelte["d"]])
	_riga(imp, "Durata", "len", DURATE)
	_riga(imp, "Inizia in attacco", "s", [[0, scelte["a"]], [1, scelte["b"]]])
	_gioca.disabled = scelte["a"] == scelte["b"]
	_gioca.text = "Scegli due squadre diverse" if scelte["a"] == scelte["b"] else "Gioca"


## Un riquadro con la fascia del suo colore (PWA: .qpan). Ritorna la colonna del contenuto.
func _riquadro(dove: Container, titolo: String, colore: Color) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, Color.BLACK, 3, Vector2(3, 3)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dove.add_child(p)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	var fascia: PanelContainer = PanelContainer.new()
	fascia.add_theme_stylebox_override("panel", TemaPixel.riquadro(colore, colore, 0, Vector2(9, 3)))
	col.add_child(fascia)
	var t: Label = TemaPixel.etichetta(titolo, 9, Color("#14202f"), true)
	t.uppercase = true
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fascia.add_child(t)
	var m: MarginContainer = MarginContainer.new()
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 6)
	col.add_child(m)
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 5)
	m.add_child(dentro)
	return dentro


## Il pulsante di una squadra: stemma grande, nome, serie e forza, «Cambia» (PWA: .qpick).
func _squadra(dove: Container, lato: String, titolo: String, colore: Color) -> void:
	var dentro: VBoxContainer = _riquadro(dove, titolo, colore)
	var nome: String = scelte[lato]
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	var s: SchedaScelta = SchedaScelta.new(riga, "", Vector2(8, 4), 68.0)
	s.name = "scegli_" + lato
	riga.add_child(StemmaClub.new(nome, 56))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", 0)
	riga.add_child(testi)
	var n: Label = TemaPixel.etichetta(nome, 20)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_constant_override("line_spacing", -6)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	testi.add_child(n)
	var sotto: Label = TemaPixel.etichetta("%s · forza %d" % [LegaIncrociata.club_league_txt(nome), forza(nome)], 16, TemaPixel.MUTE)
	sotto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sotto.add_theme_constant_override("line_spacing", -6)
	testi.add_child(sotto)
	var cambia: PanelContainer = PanelContainer.new()
	cambia.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, Color.BLACK, 2, Vector2(8, 2)))
	cambia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cambia.add_child(TemaPixel.etichetta("Cambia", 16))
	riga.add_child(cambia)
	for e in riga.find_children("*", "Control", true, false):
		(e as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.pressed.connect(_scegli.bind(lato))
	dentro.add_child(s)


## PWA: openPick(side).
func _scegli(lato: String) -> void:
	var altro: String = "b" if lato == "a" else "a"
	var f: SceltaSquadra = SceltaSquadra.new("Tua squadra (blu)" if lato == "a" else "Avversaria (rossa)", scelte["div"], scelte[lato], scelte[altro])
	f.name = "scelta_squadra"
	f.scelta.connect(func(n: String) -> void:
		scelte[lato] = n
		_disegna())
	add_child(f)


## Una scelta a pulsanti affiancati (PWA: .qrow, .qseg). `voci`: [[valore, testo], ...].
func _riga(dove: Container, titolo: String, chiave: String, voci: Array, nota: String = "") -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	dove.add_child(r)
	var l: Label = TemaPixel.etichetta(titolo, 18, TemaPixel.MUTE)
	l.custom_minimum_size = Vector2(140, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_child(l)
	var tasti: HFlowContainer = HFlowContainer.new()
	tasti.add_theme_constant_override("h_separation", 4)
	tasti.add_theme_constant_override("v_separation", 4)
	tasti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(tasti)
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if scelte[chiave] == v[0] else "sec")
		b.name = "%s_%d" % [chiave, v[0]]
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			scelte[chiave] = v[0]
			_disegna())
		tasti.add_child(b)
	if nota != "":
		var n: Label = TemaPixel.etichetta(nota, 13, TemaPixel.MUTE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(220, 0)
		tasti.add_child(n)


func _avvia() -> void:
	if scelte["a"] == scelte["b"]:
		return
	PartitaApp.veloce = {"a": scelte["a"], "b": scelte["b"], "rosa_a": rosa(scelte["a"], 9), "rosa_b": rosa(scelte["b"], 7), "d": scelte["d"], "len": scelte["len"], "s": scelte["s"]}
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")
