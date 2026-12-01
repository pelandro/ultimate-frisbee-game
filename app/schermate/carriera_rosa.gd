class_name SchermataCarrieraRosa
extends GuscioCarriera
## La rosa della carriera (PWA: schermata «roster», renderRoster): i giocatori con forza, condizione e infortuni, le due linee (attacco e difesa) da modificare, e le azioni sul singolo (riposo, colloquio,
## vendita con conferma). Due viste come nella web: «Carte» (si tocca una carta per la scheda) e «Tabella». Mancano i rinnovi.

## La vista scelta: «carte» o «tabella». Resta quella finche' l'app e' aperta (PWA: rView).
static var vista: String = "carte"

var _nota: Label
var _ordine: String = "ovr"


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "roster"
	costruisci("Squadra")
	aiuto("Rosa")
	_mostra()
	fumetto.call_deferred("roster")


func _ovr(p: Dictionary) -> float:
	return Overall.ovr_x(p)


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	RosaLinee.fix_lines(sv)
	var sup: Label = TemaPixel.etichetta(("Forza %d · attacco %d/7 · difesa %d/7 · tocca una carta per la scheda" if vista == "carte" else "Forza %d · attacco %d/7 · difesa %d/7 · tocca A o D per mettere o togliere un giocatore dalla linea") % [int(Js.arrotonda(Forza.squad_power(sv))), (sv.d["lineO"] as Array).size(), (sv.d["lineD"] as Array).size()], 16, TemaPixel.MUTE)
	sup.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(sup)
	_nota = TemaPixel.etichetta(CarrieraApp.messaggio, 16, TemaPixel.ACCENT)
	CarrieraApp.messaggio = ""
	corpo.add_child(_nota)
	var barra: HFlowContainer = HFlowContainer.new()   # accanto alla colonna, con le parole lunghe va a capo
	barra.add_theme_constant_override("h_separation", 6)
	for w in [["carte", "Carte"], ["tabella", "Tabella"]]:
		var bv: Button = TemaPixel.pulsante(w[1], "acceso" if vista == w[0] else "sec")
		bv.pressed.connect(func() -> void:
			vista = w[0]
			_mostra())
		barra.add_child(bv)
	var aut: Button = TemaPixel.pulsante("Linee consigliate", "sec")
	aut.pressed.connect(func() -> void:
		RosaLinee.auto_lines(sv)
		CarrieraApp.salva()
		_mostra())
	barra.add_child(aut)
	for o in [["ovr", "Per forza"], ["ruolo", "Per ruolo"], ["eta", "Per età"]]:
		var b: Button = TemaPixel.pulsante(o[1], "acceso" if _ordine == o[0] else "sec")
		b.pressed.connect(func() -> void:
			_ordine = o[0]
			_mostra())
		barra.add_child(b)
	corpo.add_child(barra)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 3)
	scorri.add_child(lista)
	var ordine: Array = range(sv.squad.size())
	ordine = Js.ordina_stabile(ordine, func(a: int, b: int) -> float:
		var pa: Dictionary = sv.squad[a]
		var pb: Dictionary = sv.squad[b]
		match _ordine:
			"ruolo":
				var d: float = (0.0 if pa["role"] == "H" else 1.0) - (0.0 if pb["role"] == "H" else 1.0)
				return d if d != 0.0 else _ovr(pb) - _ovr(pa)
			"eta":
				return float(pa["age"]) - float(pb["age"])
		return _ovr(pb) - _ovr(pa))
	if vista == "tabella":
		for i in ordine:
			lista.add_child(_riga(sv, i))
		return
	var griglia: HFlowContainer = HFlowContainer.new()
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 9)
	lista.add_child(griglia)
	for i in ordine:
		var c: CartaGiocatore = SchedaGiocatore.carta(sv, sv.squad[i])
		c.size_flags_horizontal = Control.SIZE_FILL
		c.name = "carta%d" % i
		c.pressed.connect(_scheda.bind(sv, i))
		griglia.add_child(c)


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


func _riga(sv: StatoCarriera, i: int) -> Control:
	var p: Dictionary = sv.squad[i]
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var inj: int = int(p.get("inj", 0))
	var colore: Color = TemaPixel.BAD if inj > 0 else TemaPixel.INK
	var nome: Label = TemaPixel.etichetta("%s%s" % [str(p.get("label", p["name"])), " (%d)" % inj if inj > 0 else ""], 17, colore)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	nome.custom_minimum_size = Vector2(150, 0)
	r.add_child(nome)
	r.add_child(_cella("H" if p["role"] == "H" else "C", 24, TemaPixel.MUTE))
	r.add_child(_cella("%d" % int(p["age"]), 30, TemaPixel.MUTE))
	r.add_child(_cella("%d" % int(Js.arrotonda(_ovr(p))), 34, TemaPixel.ACCENT))
	var cond: float = float(p.get("cond", 100))
	r.add_child(_cella("%d%%" % int(Js.arrotonda(cond)), 46, TemaPixel.GOOD if cond >= 70.0 else (TemaPixel.ACCENT if cond >= 40.0 else TemaPixel.BAD)))
	for k in [["lineO", "A"], ["lineD", "D"]]:
		var dentro: bool = (sv.d[k[0]] as Array).has(p["full"])
		var b: Button = TemaPixel.pulsante(k[1], "acceso" if dentro else "sec")
		b.custom_minimum_size = Vector2(38, 0)
		b.pressed.connect(func() -> void: _linea(sv, k[0], p, dentro))
		r.add_child(b)
	var az: MenuButton = MenuButton.new()
	az.text = "…"
	az.flat = false
	var pop: PopupMenu = az.get_popup()
	pop.add_item("Riposo", 0)
	pop.add_item("Colloquio", 1)
	pop.add_item("Vendi", 2)
	pop.id_pressed.connect(func(id: int) -> void: _azione(sv, i, id))
	TemaPixel.stile_pulsante(az, "sec")
	r.add_child(az)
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
