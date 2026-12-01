class_name SchermataCarrieraMercato
extends GuscioCarriera
## Il mercato (PWA: schermata «market», renderMarket in 50-schermate/03-mercato.js): giovani promesse, club alla tua portata, internazionali veri, svincolati. Per ognuno forza, eta', potenziale (che si
## stringe osservando il giocatore), prezzo, motivazione e perche' non si puo' comprare; acquisto con riepilogo e conferma. Carte come nella web (volto, Overall,
## chi sostituirebbe, stipendio). Si ordina e si filtra come nella web; «Dettagli» ha il rapporto dell'osservatore e il confronto con il titolare.

const SCHEDE: Array = [["all", "Tutti"], ["int", "Internazionali"], ["you", "Giovani"], ["free", "Svincolati"], ["sale", "In vendita"]]

## PWA: MK_SORT (le chiavi di mkSort e i nomi nel menu «Ordina per»). Ordine e filtro restano finche' l'app e' aperta, come mkSort e mkOnly.
const ORDINI: Array = [["def", "Categoria"], ["price", "Prezzo"], ["ovr", "Overall"], ["pot", "Potenziale"], ["age", "Età"], ["val", "Qualità/prezzo"]]

static var ordine: String = "def"
static var solo_possibili: bool = false

var _scheda: String = "all"
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "market"
	costruisci("Mercato")
	aiuto("Mercato")
	if Consigli.mercato_nuovo(CarrieraApp.sv):   # PWA: showScreen('market'): il mercato nuovo ora e' visto
		CarrieraApp.sv.d["mkSeen"] = CarrieraApp.sv.d.get("mkN")
		CarrieraApp.salva()
	_mostra()
	fumetto.call_deferred("market")


## PWA: mkCat(m).
func _categoria(m: Dictionary) -> String:
	if m.get("star") or m.get("fc"):
		return "int"
	if m.get("kind") == "Giovane promessa":
		return "you"
	return "sale" if Js.vero(m.get("from")) else "free"


func _pot_txt(o: Dictionary) -> String:
	var r: Array = Progressione.pot_range(o)
	return str(int(r[0])) if r[0] == r[1] else "%d–%d" % [int(r[0]), int(r[1])]


func _breve(perche: String) -> String:
	if perche.contains("Rosa"):
		return "Rosa piena"
	if perche.contains("Fondi"):
		return "Fondi insufficienti"
	if perche.contains("titolare"):
		return "Vuole giocare"
	if perche.contains("Serie C"):
		return "Punta più in alto"
	return "Poca reputazione"


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	Tifosi.mk_reprice(sv)
	var mercato: Array = sv.d.get("market", [])
	corpo.add_child(TemaPixel.etichetta("Rosa %d/%d · reputazione %d: firmano giocatori fino a OVR %d%s" % [sv.squad.size(), RosaLinee.SQ_MAX, int(Js.arrotonda(sv.rep)), int(floorf(Economia.rep_cap(sv))), "  ·  " + _nota if _nota != "" else ""], 16, TemaPixel.ACCENT))
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 4)
	for s in SCHEDE:
		var n: int = mercato.size() if s[0] == "all" else mercato.filter(func(m: Dictionary) -> bool: return _categoria(m) == s[0]).size()
		var b: Button = TemaPixel.pulsante("%s %d" % [s[1], n], "acceso" if _scheda == s[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func() -> void:
			_scheda = s[0]
			_nota = ""
			_mostra())
		tab.add_child(b)
	corpo.add_child(tab)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: HFlowContainer = HFlowContainer.new()   # due carte affiancate quando ci stanno
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("h_separation", 8)
	lista.add_theme_constant_override("v_separation", 8)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 8)
	scorri.add_child(colonna)
	colonna.add_child(_barra_scelte(sv, mercato))   # in cima, a tutta larghezza; scorre con le carte
	colonna.add_child(lista)
	var visibili: Array = righe(sv, mercato)
	for i in visibili:
		lista.add_child(_carta(sv, i))
	if visibili.is_empty():
		var vuoto: String = "Nessun giocatore in questa categoria." if not mercato.is_empty() else "Il mercato si apre dalla prossima giornata."
		if solo_possibili and not mercato.is_empty():
			vuoto = "Nessun acquisto disponibile con questi filtri. Prova un’altra categoria o togli «Solo chi posso prendere»."
		var l: Label = TemaPixel.etichetta(vuoto, 17, TemaPixel.MUTE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(320, 0)
		lista.add_child(l)


## PWA: le righe di renderMarket: gli indici del mercato nella categoria scelta, filtrati e ordinati.
func righe(sv: StatoCarriera, mercato: Array) -> Array:
	var out: Array = range(mercato.size()).filter(func(i: int) -> bool: return (_scheda == "all" or _categoria(mercato[i]) == _scheda) and (not solo_possibili or Mercato.can_sign(sv, mercato[i]) == ""))
	if ordine == "def":
		return out
	return Js.ordina_stabile(out, func(a: int, b: int) -> float: return _confronta(mercato[a], mercato[b]))


func _confronta(a: Dictionary, b: Dictionary) -> float:
	var x: Dictionary = a["o"]
	var y: Dictionary = b["o"]
	match ordine:
		"price":
			return float(a["price"]) - float(b["price"])
		"ovr":
			return float(Overall.ovr_x(y) - Overall.ovr_x(x))
		"pot":
			var px: Array = Progressione.pot_range(x)
			var py: Array = Progressione.pot_range(y)
			return float(py[0] + py[1]) - float(px[0] + px[1])
		"age":
			return float(x["age"]) - float(y["age"])
		"val":
			return float(Overall.ovr_x(y)) / maxf(1.0, float(b["price"])) - float(Overall.ovr_x(x)) / maxf(1.0, float(a["price"]))
	return 0.0


## PWA: .rbar: «Solo chi posso prendere» e «Ordina per».
func _barra_scelte(sv: StatoCarriera, mercato: Array) -> Control:
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 8)
	var possibili: int = mercato.filter(func(m: Dictionary) -> bool: return (_scheda == "all" or _categoria(m) == _scheda) and Mercato.can_sign(sv, m) == "").size()
	var solo: Button = TemaPixel.pulsante("Solo chi posso prendere (%d)" % possibili, "acceso" if solo_possibili else "sec")
	solo.name = "solo_possibili"
	solo.pressed.connect(func() -> void:
		solo_possibili = not solo_possibili
		_mostra())
	r.add_child(solo)
	var per: Button = TemaPixel.pulsante("Ordina per", "sec")
	per.name = "ordina"
	per.pressed.connect(_scegli_ordine)
	var quale: Button = TemaPixel.pulsante(str(ORDINI.filter(func(o: Array) -> bool: return o[0] == ordine)[0][1]), "sec")
	quale.name = "ordine_scelto"
	quale.pressed.connect(_scegli_ordine)
	for b in [solo, per, quale]:
		b.add_theme_font_size_override("font_size", 16)
	r.add_child(per)
	r.add_child(quale)
	return r


func _scegli_ordine() -> void:
	var col: VBoxContainer = finestra("Ordina per", "", 300.0)
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	col.add_child(g)
	for o in ORDINI:
		var chiave: String = o[0]
		var b: Button = TemaPixel.pulsante(str(o[1]), "acceso" if ordine == chiave else "sec")
		b.name = "per_%s" % chiave
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			ordine = chiave
			chiudi_finestra()
			_mostra())
		g.add_child(b)


## PWA: la carta di renderMarket (.mcard).
func _carta(sv: StatoCarriera, i: int) -> Control:
	var m: Dictionary = sv.d["market"][i]
	var o: Dictionary = m["o"]
	var perche: String = Mercato.can_sign(sv, m)
	var pos: String = Overall.pos_of(o)
	var p: PanelContainer = PanelContainer.new()
	p.name = "carta%d" % i
	p.custom_minimum_size = Vector2(320, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.ACCENT if m.get("star") else Color(CartaGiocatore.COL_RUOLO.get(pos, "#2f7bff")), 2, Vector2(8, 6)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 8)
	v.add_child(testa)
	var volto: TextureRect = Ritratti.controllo(_per_ritratto(m), 40, sv.team)
	volto.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	testa.add_child(volto)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	testa.add_child(t)
	var nome: String = "%s%s" % [str(o.get("label", o.get("n"))), "  ★" if m.get("star") else ""]
	t.add_child(_riga_testo(nome, 18, TemaPixel.INK))
	var origine: String = (" (%s)" % m["from"]) if Js.vero(m.get("from")) else ((" · %s" % m["nat"]) if Js.vero(m.get("nat")) else "")
	t.add_child(_riga_testo("%s · %d anni · %s%s" % [Overall.POS_NAME[pos], int(o["age"]), m["kind"], origine], 14, TemaPixel.MUTE))
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		var blocco: String = Mercato.mot_block(sv, m)
		t.add_child(_riga_testo("%s%s" % [Tifosi.MOT[m["mot"]][0], (": " + blocco.to_lower()) if blocco != "" else ""], 13, TemaPixel.BAD if blocco != "" else TemaPixel.INTESTAZIONE))
	testa.add_child(CartaGiocatore.bollo_ovr(Overall.ovr(o), 14))
	var dati: HFlowContainer = HFlowContainer.new()
	dati.add_theme_constant_override("h_separation", 10)
	v.add_child(dati)
	dati.add_child(TemaPixel.etichetta("Pot. %s" % _pot_txt(o), 14, TemaPixel.MUTE))
	var stessi: Array = _stesso_ruolo(sv, pos)
	if not stessi.is_empty():   # chi sostituirebbe: il piu' debole del suo ruolo
		var d: int = Overall.ovr(o) - Overall.ovr(stessi[0])
		dati.add_child(TemaPixel.etichetta("%s %s%d su %s" % ["▲" if d > 0 else ("▼" if d < 0 else "="), "+" if d > 0 else "", d, _nome_breve(stessi[0])], 14, TemaPixel.GOOD if d > 0 else (TemaPixel.BAD if d < 0 else TemaPixel.MUTE)))
	dati.add_child(TemaPixel.etichetta("stip. %s/partita" % Js.stringa(Js.arrotonda(Economia.wage_of(o) / 1.5) / 10.0).replace(".", ","), 14, TemaPixel.MUTE))
	dati.add_child(TemaPixel.etichetta("%d %s" % [int(m["price"]), TraduzioneGioco.MONETA], 16, TemaPixel.ACCENT))
	var azioni: HBoxContainer = HBoxContainer.new()
	azioni.add_theme_constant_override("separation", 8)
	v.add_child(azioni)
	var dettagli: Button = TemaPixel.pulsante("Dettagli", "sec")
	dettagli.pressed.connect(func() -> void: _dettagli(sv, m))
	var compra: Button = TemaPixel.pulsante("Acquista" if perche == "" else _breve(perche), "go" if perche == "" else "sec")
	compra.disabled = perche != ""
	compra.pressed.connect(func() -> void: _riepilogo(sv, m))
	for b in [dettagli, compra]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		azioni.add_child(b)
	return p


## PWA: «Dettagli»: la motivazione e l'osservazione, che restringe l'incertezza sul potenziale.
func _dettagli(sv: StatoCarriera, m: Dictionary) -> void:
	var o: Dictionary = m["o"]
	var col: VBoxContainer = finestra(str(o.get("label", o.get("n"))), "Ogni osservazione riduce l’incertezza sul potenziale.", 520.0)
	col.add_child(TemaPixel.etichetta("Pot. %s" % _pot_txt(o), 18, TemaPixel.ACCENT))
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		col.add_child(_riga_testo("Motivazione: %s." % str(Tifosi.MOT[m["mot"]][0]).to_lower(), 16, TemaPixel.MUTE))
	col.add_child(_riga_testo("%s: %s." % [Traduttore.tr_testo("Compatibilità tattica"), Traduttore.tr_testo(RapportoGiocatore.FIT_TXT[Mercato.fit_of(sv, o)])], 16, TemaPixel.MUTE))
	for riga in RapportoGiocatore.righe_osservatore(sv, o):
		col.add_child(RapportoGiocatore.riga(riga))
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	col.add_child(r)
	var al_massimo: bool = int(o.get("sk", 0)) >= 3
	var osserva: Button = TemaPixel.pulsante("Osservato al massimo" if al_massimo else "Osserva · %d crediti" % Mercato.scout_cost(sv, o), "sec")
	osserva.disabled = al_massimo or sv.cash < Mercato.scout_cost(sv, o)
	osserva.pressed.connect(func() -> void:
		if Mercato.scout_player(sv, o):
			_nota = "Osservato %s: potenziale %s." % [str(o.get("label", o.get("n"))), _pot_txt(o)]
			CarrieraApp.salva()
		_mostra()
		_dettagli(sv, m))
	r.add_child(osserva)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(chiudi_finestra)
	r.add_child(chiudi)
	var titolare: Variant = ProgressioneClub.cmp_target(sv, o)
	if titolare != null:
		col.add_child(_riga_testo("%s %s, %s" % [Traduttore.tr_testo("Confronto con"), Notizie.pname(titolare), Traduttore.tr_testo("il titolare più debole nel ruolo")], 16, TemaPixel.ACCENT))
		col.add_child(RapportoGiocatore.confronto(o, titolare, str(o.get("label", o.get("n"))), Notizie.pname(titolare)))


func _riga_testo(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _per_ritratto(m: Dictionary) -> Dictionary:
	var o: Dictionary = (m["o"] as Dictionary).duplicate()
	if not o.has("name"):
		o["name"] = o.get("n")
	return o


## I giocatori in rosa nello stesso ruolo, dal piu' debole.
func _stesso_ruolo(sv: StatoCarriera, pos: String) -> Array:
	return Js.ordina_stabile(sv.squad.filter(func(q: Dictionary) -> bool: return Overall.pos_of(q) == pos), func(a: Dictionary, b: Dictionary) -> float: return float(Overall.ovr(a) - Overall.ovr(b)))


func _nome_breve(p: Dictionary) -> String:
	return str(p.get("nick", "")) if Js.vero(p.get("nick")) else str(p["name"])


## PWA: mkBuySummary(m). Prezzo, crediti che restano, posto in rosa e chi sostituirebbe nel suo ruolo.
func _riepilogo(sv: StatoCarriera, m: Dictionary) -> void:
	var o: Dictionary = m["o"]
	var pos: String = Overall.pos_of(o)
	var stessi: Array = _stesso_ruolo(sv, pos)
	var dopo: int = sv.cash - int(m["price"])
	var testo: String = "%s · %s · %d anni · OVR %d · pot. %s\nPrezzo %d, ti restano %d crediti.\nRosa %d → %d su %d." % [str(o.get("label", o.get("n"))), Overall.POS_NAME[pos], int(o["age"]), Overall.ovr(o), _pot_txt(o), int(m["price"]), dopo, sv.squad.size(), sv.squad.size() + 1, RosaLinee.SQ_MAX]
	if not stessi.is_empty():
		var d: int = Overall.ovr(o) - Overall.ovr(stessi[0])
		testo += "\nNel suo ruolo: %s%d sul più debole (%s)." % ["+" if d > 0 else "", d, _nome_breve(stessi[0])]
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		testo += "\nMotivazione: %s." % str(Tifosi.MOT[m["mot"]][0]).to_lower()
	conferma("Confermi l’acquisto?", testo, "Acquista per %d" % int(m["price"]), false, func() -> void:
		var k: int = (sv.d["market"] as Array).find(m)
		if k >= 0 and Mercato.sign_player(sv, CarrieraApp.ctx, k):
			_nota = "%s entra in rosa. Assegna una linea da Rosa." % str(o.get("label", o.get("n")))
			CarrieraApp.salva()
		_mostra())
