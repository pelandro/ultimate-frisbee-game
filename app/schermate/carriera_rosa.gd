class_name SchermataCarrieraRosa
extends GuscioCarriera
## La rosa della carriera (PWA: schermata «roster», renderRoster): i giocatori con forza, condizione e infortuni, le due linee (attacco e difesa) da modificare, e le azioni sul singolo (riposo, colloquio,
## vendita con conferma). Due viste come nella web: «Carte» (si tocca una carta per la scheda) e «Tabella». Mancano i rinnovi.

## La vista scelta: «carte» o «tabella». Resta quella finche' l'app e' aperta (PWA: rView).
static var vista: String = "carte"

var _nota: String = ""
var _ordine: String = "ovr"   # PWA: rSort
var _info: bool = false   # le spiegazioni dietro la «i»


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "roster"
	costruisci("Squadra")
	aiuto("Rosa")
	_mostra()
	fumetto.call_deferred("roster")


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	RosaLinee.fix_lines(sv)
	_nota = CarrieraApp.messaggio
	CarrieraApp.messaggio = ""
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	scorri.add_child(lista)
	lista.add_child(_testata_rosa(sv))
	if _info:
		for paragrafo in TestataRosa.INFO:
			lista.add_child(TestiManuale.testo_ricco(Traduttore.tr_testo(paragrafo), 16, TemaPixel.MUTE))
	var testo: String = _nota if _nota != "" else TestataRosa.avviso(sv)
	if testo != "":
		lista.add_child(TestataRosa.riga_avviso(testo))
	lista.add_child(_barra_viste())
	var ordine: Array = TestataRosa.ordinati(sv, _ordine)
	if vista == "tabella":
		lista.add_child(_intestazione_tabella())
		for i in ordine:
			lista.add_child(_riga(sv, i))
		return
	var griglia: HFlowContainer = HFlowContainer.new()   # tante carte per riga quante ce ne stanno, anche con i margini del notch
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	griglia.add_theme_constant_override("h_separation", 6)
	griglia.add_theme_constant_override("v_separation", 8)
	lista.add_child(griglia)
	for i in ordine:
		var c: CartaGiocatore = SchedaGiocatore.carta(sv, sv.squad[i])
		c.name = "carta%d" % i
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		c.pressed.connect(_scheda.bind(sv, i))
		griglia.add_child(c)


## PWA: .rtop. La «i», quanti in rosa, le due linee e le due azioni sulle linee.
func _testata_rosa(sv: StatoCarriera) -> Control:
	var riga: HFlowContainer = HFlowContainer.new()
	riga.add_theme_constant_override("h_separation", 8)
	riga.add_theme_constant_override("v_separation", 4)
	var info: Button = TemaPixel.pulsante("i", "acceso" if _info else "sec")
	info.name = "informazioni"
	info.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	info.add_theme_font_size_override("font_size", 9)
	info.custom_minimum_size = Vector2(26, 26)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.pressed.connect(func() -> void:
		_info = not _info
		_mostra())
	riga.add_child(info)
	for pezzo in ["Rosa", "%d/%d" % [sv.squad.size(), RosaLinee.SQ_MAX]]:
		var quanti: Label = TemaPixel.etichetta(pezzo, 16, TemaPixel.INK)
		quanti.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(quanti)
	riga.add_child(TestataRosa.linea(sv, "lineO", "Attacco"))
	riga.add_child(TestataRosa.linea(sv, "lineD", "Difesa"))
	var spazio: Control = Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(spazio)
	var consigliate: Button = TemaPixel.pulsante("Linee consigliate", "sec")
	consigliate.add_theme_font_size_override("font_size", 16)
	consigliate.pressed.connect(func() -> void:
		var nuove: Dictionary = RosaLinee.suggested_lines(sv)
		conferma("Applicare le linee consigliate?", "", "Applica linee", false, func() -> void:
			for k in nuove:
				sv.d[k] = nuove[k]
			RosaLinee.fix_lines(sv)
			CarrieraApp.salva()
			CarrieraApp.messaggio = "Linee aggiornate."
			_mostra(), TestataRosa.cambi(sv, nuove)))
	riga.add_child(consigliate)
	var cambi: Button = TemaPixel.pulsante("Cambi intelligenti: sì" if Js.vero(sv.d.get("autoSub")) else "Cambi intelligenti: no", "sec")
	cambi.name = "cambi_intelligenti"
	cambi.add_theme_font_size_override("font_size", 16)
	cambi.pressed.connect(func() -> void:
		sv.d["autoSub"] = not Js.vero(sv.d.get("autoSub"))
		CarrieraApp.salva()
		_mostra())
	riga.add_child(cambi)
	return riga


## PWA: .rbar. «Carte» o «Tabella» e «Ordina per».
func _barra_viste() -> Control:
	var barra: HBoxContainer = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 4)
	for w in [["carte", "Carte"], ["tabella", "Tabella"]]:
		var bv: Button = TemaPixel.pulsante(w[1], "acceso" if vista == w[0] else "sec")
		bv.add_theme_font_size_override("font_size", 17)
		bv.custom_minimum_size = Vector2(70, 32)
		bv.pressed.connect(func() -> void:
			vista = w[0]
			_mostra())
		barra.add_child(bv)
	var spazio: Control = Control.new()
	spazio.custom_minimum_size = Vector2(8, 0)
	barra.add_child(spazio)
	var l: Label = TemaPixel.etichetta("Ordina per", 16, RiquadriCasa.SCRITTA)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.add_child(l)
	var scelta: Tendina = Tendina.new()
	scelta.name = "ordina"
	scelta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scelta.custom_minimum_size = Vector2(130, 32)
	scelta.riempi(TestataRosa.ORDINI, _ordine)
	scelta.scelta.connect(func(v: Variant) -> void:
		_ordine = str(v)
		_mostra())
	barra.add_child(scelta)
	return barra


## PWA: cardPanel(p). La scheda del giocatore, con le linee e le azioni.
func _scheda(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	var col: VBoxContainer = finestra(str(p.get("label", p["name"])), "", 600.0)
	col.add_child(SchedaGiocatore.testata(sv, p))   # le azioni vengono subito dopo, senza dover scorrere
	var azioni: HFlowContainer = HFlowContainer.new()
	azioni.alignment = FlowContainer.ALIGNMENT_CENTER
	azioni.add_theme_constant_override("h_separation", 8)
	azioni.add_theme_constant_override("v_separation", 8)
	col.add_child(azioni)
	for k in [["lineO", "ATT"], ["lineD", "DIF"]]:
		var dentro: bool = (sv.d[k[0]] as Array).has(p["full"])
		var b: Button = TemaPixel.pulsante(k[1], "acceso" if dentro else "sec")
		b.pressed.connect(func() -> void:
			chiudi_finestra()
			_linea(sv, k[0], p, dentro))
		azioni.add_child(b)
	for a in [[0, "Riposo", "sec"], [1, "Colloquio", "sec"], [2, "Vendi", "pericolo"]]:
		var b: Button = TemaPixel.pulsante(a[1], a[2])
		b.pressed.connect(func() -> void:
			chiudi_finestra()
			_azione(sv, i, a[0]))
		azioni.add_child(b)
	var soprannome: Button = TemaPixel.pulsante("Soprannome", "sec")
	soprannome.name = "soprannome"
	soprannome.pressed.connect(_soprannome.bind(sv, i))
	azioni.add_child(soprannome)
	if int(p.get("sk", 0)) < 3:
		var osserva: Button = TemaPixel.pulsante("Osserva (%d crediti)" % Mercato.scout_cost(sv, p), "sec")
		osserva.name = "osserva"
		osserva.disabled = sv.cash < Mercato.scout_cost(sv, p)
		osserva.pressed.connect(func() -> void:
			if Mercato.scout_player(sv, p):
				CarrieraApp.salva()
			_mostra()
			_scheda(sv, i))
		azioni.add_child(osserva)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(chiudi_finestra)
	azioni.add_child(chiudi)
	var parti: HBoxContainer = HBoxContainer.new()
	parti.add_theme_constant_override("separation", 4)
	col.add_child(parti)
	var aperta: String = SchedaGiocatore.scelta(p)
	for l in SchedaGiocatore.LINGUETTE:
		var chiave: String = l[0]
		var b: Button = TemaPixel.pulsante(l[1], "acceso" if aperta == chiave else "sec")
		b.name = "linguetta_%s" % chiave
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		TemaPixel.stringi_se_tradotto(b, 16)
		b.pressed.connect(func() -> void:
			SchedaGiocatore.linguetta[p["full"]] = chiave
			_scheda(sv, i))
		parti.add_child(b)
	var pezzi: Array = []
	match aperta:
		"pre":
			pezzi = SchedaGiocatore.prestazioni(sv, p)
		"svi":
			pezzi = SchedaGiocatore.sviluppo(sv, p, func(id: String) -> void:
				CarrieraApp.messaggio = Staff.set_spec(sv, p, id)
				CarrieraApp.salva()
				_mostra()
				_scheda(sv, i))
			var priorita: Button = TemaPixel.pulsante("★ Priorità del programma" if Js.vero(p.get("pri")) else "Segna come priorità", "acceso" if Js.vero(p.get("pri")) else "sec")
			priorita.name = "priorita"
			priorita.tooltip_text = "il programma automatico gli riserva un lavoro individuale" if Js.vero(p.get("pri")) else "fino a 3 giocatori: il programma automatico allena prima loro"
			priorita.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			priorita.pressed.connect(_priorita.bind(sv, i))
			pezzi.append(priorita)
			pezzi.append(RapportoGiocatore.riga(Traduttore.tr_testo("fino a 3 giocatori: il programma automatico allena prima loro"), TemaPixel.MUTE))
		_:
			pezzi = SchedaGiocatore.attributi(sv, p, _scheda.bind(sv, i))
	for nodo in pezzi:
		col.add_child(nodo)


## PWA: il gestore di data-pri (02-allenamenti.js): fino a tre priorita'.
func _priorita(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	if Js.vero(p.get("pri")):
		p["pri"] = 0
	elif sv.squad.filter(func(q: Dictionary) -> bool: return Js.vero(q.get("pri"))).size() >= 3:
		chiudi_finestra()
		CarrieraApp.messaggio = "Le priorità di allenamento sono già 3: togline una prima di aggiungerne un’altra."
		_mostra()
		return
	else:
		p["pri"] = 1
	CarrieraApp.salva()
	_scheda(sv, i)


## PWA: la riga del soprannome (nkIn) e il gestore di data-nkok. Nella finestra si scrive in alto: la tastiera del telefono copre la meta' bassa.
func _soprannome(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	var col: VBoxContainer = finestra("Soprannome", str(p.get("label", p["name"])), 420.0)
	var campo: LineEdit = LineEdit.new()
	campo.name = "campo_soprannome"
	campo.max_length = AzioniGiocatore.NICK_MAX
	campo.text = str(p.get("nick", ""))
	campo.placeholder_text = str(p.get("sur")) if Js.vero(p.get("sur")) else str(p["name"])
	campo.custom_minimum_size = Vector2(0, 44)
	col.add_child(campo)
	var conferma_nome: Callable = func(_t: String = "") -> void:
		AzioniGiocatore.set_nick(sv, p, campo.text)
		var n: String = Notizie.pname(p)
		CarrieraApp.messaggio = ("Da adesso %s è «%s» in campo." % [n, p["nick"]]) if Js.vero(p.get("nick")) else ("%s torna a chiamarsi per cognome." % n)
		CarrieraApp.salva()
		chiudi_finestra()
		_mostra()
	campo.text_submitted.connect(conferma_nome)
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var annulla: Button = TemaPixel.pulsante("Annulla", "sec")
	annulla.pressed.connect(_scheda.bind(sv, i))
	r.add_child(annulla)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.name = "ok_soprannome"
	ok.pressed.connect(func() -> void: conferma_nome.call())
	r.add_child(ok)
	col.add_child(r)


## Le colonne della tabella (PWA: .rt): Giocatore, OVR, POT, Cond, Linee e il pulsante della scheda.
const COLONNE: Array = [["OVR", 38.0], ["POT", 56.0], ["Cond", 52.0], ["Linee", 96.0], ["", 34.0]]


func _intestazione_tabella() -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var g: Label = TemaPixel.etichetta("Giocatore", 15, TemaPixel.MUTE)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(g)
	for c in COLONNE:
		var l: Label = _cella(c[0], c[1], TemaPixel.MUTE)
		r.add_child(l)
	return r


func _riga(sv: StatoCarriera, i: int) -> Control:
	var p: Dictionary = sv.squad[i]
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	r.add_child(Ritratti.controllo(p, 30, sv.team))
	r.add_child(SegniGiocatore.umore(Tifosi.mood_key(sv, p)))
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", -3)
	r.add_child(nomi)
	var inj: int = int(p.get("inj", 0))
	var nome: Label = TemaPixel.etichetta(str(p.get("label", p["name"])) + (" «%s»" % p["nick"] if Js.vero(p.get("nick")) else ""), 17, TemaPixel.INK)
	var sotto: String = "%d anni · %s" % [int(p["age"]), Overall.POS_NAME[Overall.pos_of(p)]]
	if inj > 0:
		sotto += " · %s %d %s" % ["indisponibile" if Js.vero(p.get("abs")) else "infortunato", inj, "partite" if inj > 1 else "partita"]
	for l in [nome, TemaPixel.etichetta(sotto, 14, TemaPixel.BAD if inj > 0 else TemaPixel.MUTE)]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nomi.add_child(l)
	var voto: CenterContainer = CenterContainer.new()
	voto.custom_minimum_size = Vector2(COLONNE[0][1], 0)
	voto.add_child(CartaGiocatore.bollo_ovr(Overall.ovr(p), 10))
	r.add_child(voto)
	var pot: Array = Progressione.pot_range(p)
	r.add_child(_cella(str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])], COLONNE[1][1], TemaPixel.INK))
	var cond: SegniGiocatore = SegniGiocatore.barra(float(p.get("cond", 100)), COLONNE[2][1], 8.0)
	r.add_child(cond)
	for k in [["lineO", "ATT"], ["lineD", "DIF"]]:
		var dentro: bool = (sv.d[k[0]] as Array).has(p["full"])
		var b: Button = TemaPixel.pulsante(k[1], "acceso" if dentro else "sec")
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2((COLONNE[3][1] - 6.0) / 2.0, 0)
		b.pressed.connect(func() -> void: _linea(sv, k[0], p, dentro))
		r.add_child(b)
	var apri: Button = TemaPixel.pulsante("▾", "sec")
	apri.name = "apri%d" % i
	apri.custom_minimum_size = Vector2(COLONNE[4][1], 0)
	apri.pressed.connect(_scheda.bind(sv, i))
	r.add_child(apri)
	return r


func _cella(t: String, larghezza: float, c: Color) -> Label:
	var l: Label = TemaPixel.etichetta(t, 16, c)
	l.custom_minimum_size = Vector2(larghezza, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Mette o toglie un giocatore da una linea (sette posti): se e' piena non si aggiunge, se e' la settima non si toglie finche' non ne scegli un altro.
func _linea(sv: StatoCarriera, chiave: String, p: Dictionary, dentro: bool) -> void:
	var l: Array = sv.d[chiave]
	if dentro:
		l.erase(p["full"])
	elif l.size() >= 7:
		CarrieraApp.messaggio = "La linea ha già 7 giocatori: togline uno prima."
	else:
		l.append(p["full"])
	CarrieraApp.salva()
	_mostra()


func _azione(sv: StatoCarriera, i: int, id: int) -> void:
	var p: Dictionary = sv.squad[i]
	match id:
		0:
			CarrieraApp.messaggio = AzioniGiocatore.rest_player(sv, p)
		1:
			CarrieraApp.messaggio = AzioniGiocatore.talk_player(sv, CarrieraApp.ctx, p)
		2:
			var valore: int = Economia.sell_value(sv, p)
			if sv.squad.size() <= RosaLinee.SQ_MIN:
				CarrieraApp.messaggio = "Servono almeno %d giocatori in rosa." % RosaLinee.SQ_MIN
			else:
				conferma("Vendere %s?" % str(p.get("label", p["name"])), "Incassi %d crediti e il giocatore lascia la squadra." % valore, "Vendi", true, func() -> void:
					if VitaGiocatori.sell_player(sv, i):
						CarrieraApp.messaggio = "Ceduto %s per %d crediti." % [str(p.get("label", p["name"])), valore]
						CarrieraApp.salva()
					_mostra())
				return
	CarrieraApp.salva()
	_mostra()
