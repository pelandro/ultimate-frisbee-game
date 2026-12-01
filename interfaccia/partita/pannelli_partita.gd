class_name PannelliPartita
extends Control
## I pannelli della partita: pausa, intervallo, timeout, schemi, cambi (anche quelli obbligati dopo un infortunio) e fine partita. PWA: 06-pannelli-partita.html,
## 08-avvisi-opzioni-pausa-fine.html, openSchemes e showOver (20-ui/08-schemi-fine-partita.js), pausa e timeout (50-schermate/05-...-pausa.js), renderLineupBox.
## Provvisori nell'aspetto (tappa M6: tema, componenti e testi tradotti); la logica e i comandi sono quelli della PWA. Niente stato della partita si scrive da qui:
## ogni scelta e' un comando della sessione (SessioneMotore.comando), cosi' finisce anche nella registrazione degli input.

signal esci_dalla_partita
signal guida_chiesta      # la Guida sopra il campo
signal segnala_chiesto    # «Segnala un problema» dalla pausa
signal sospendi_chiesto   # carriera: «Sospendi e continua piu' tardi»

const ARMA_ABBANDONO: String = "Conferma: il risultato non viene registrato"

var ses: SessioneMotore
var _aperto: Control = null
var _da_timeout: bool = false
var _forzato: bool = false
var _arma: bool = false
## L'esito di «Segnala un problema»: vale per una sola pausa.
var _esito_segnala: Label = null
var _testo_segnala: String = ""
## Solo in carriera: il pulsante «Sospendi» (la partita si salva e si riprende piu' tardi).
var puo_sospendere: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _g() -> StatoPartita:
	return ses.sim.g


func aperto() -> bool:
	return _aperto != null


## Un pannello a tutto schermo: velo scuro e un riquadro al centro con il contenuto. Restituisce il contenitore verticale del riquadro.
func _apri(titolo: String, sottotitolo: String = "", largo: float = 520.0) -> VBoxContainer:
	_chiudi()
	var radice: Control = Control.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP   # il velo ferma i tocchi: il campo sotto non li vede
	radice.add_child(TemaPixel.velo())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var pann: PanelContainer = TemaPixel.pannello()
	pann.custom_minimum_size = Vector2(largo, 0)
	centro.add_child(pann)
	var scorri: ScrollContainer = ScrollContainer.new()   # un riquadro lungo (fine partita di carriera) scorre invece di uscire dallo schermo
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.custom_minimum_size = Vector2(largo, 0)
	pann.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	_limita_altezza.call_deferred(scorri, col)
	col.add_child(TemaPixel.etichetta(titolo, 28, TemaPixel.INK))
	if sottotitolo != "":
		col.add_child(TemaPixel.etichetta(sottotitolo, 18, TemaPixel.MUTE))
	add_child(radice)
	_aperto = radice
	return col


## PWA: #half e #tout. A tutto schermo, senza riquadro: il titolo giallo grande, una riga bianca e i pulsanti al centro.
func _apri_grande(titolo: String, sottotitolo: String) -> VBoxContainer:
	_chiudi()
	var radice: Control = Control.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	radice.add_child(TemaPixel.velo())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	centro.add_child(col)
	var alto: float = get_viewport_rect().size.y
	var t: Label = TemaPixel.titolo(titolo, int(clampf(alto * 0.11, 22.0, 52.0)))
	t.add_theme_constant_override("shadow_offset_x", 5)
	t.add_theme_constant_override("shadow_offset_y", 5)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var s: Label = TemaPixel.etichetta(sottotitolo, int(clampf(alto * 0.07, 18.0, 28.0)), Color.WHITE)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = minf(560.0, get_viewport_rect().size.x * 0.92)
	col.add_child(s)
	add_child(radice)
	_aperto = radice
	return col


## L'altezza del riquadro e' quella del contenuto, ma mai piu' dello schermo (meno un margine).
func _limita_altezza(scorri: ScrollContainer, col: Control) -> void:
	if is_instance_valid(scorri) and is_instance_valid(col):
		scorri.custom_minimum_size.y = minf(col.get_combined_minimum_size().y, get_viewport_rect().size.y - 40.0)


func _chiudi() -> void:
	if _aperto != null:
		_aperto.queue_free()
		_aperto = null
	_arma = false


func _riga(col: Container, bottoni: Array) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	for b in bottoni:
		r.add_child(b)
	col.add_child(r)
	return r


func _punteggio() -> String:
	var g: StatoPartita = _g()
	return "%s %d – %d %s" % [str(g.my_name) if Js.vero(g.my_name) else "Blu", int(g.score[0]), int(g.score[1]), str(g.opp_name) if Js.vero(g.opp_name) else "Rossi"]


# ---------------------------------------------------------------- pausa

## PWA: openPause. La partita si ferma davvero (comando «pausa»); da qui si riprende, si regola la difesa o si abbandona.
func apri_pausa() -> void:
	if not ses.comando("pausa"):
		return
	_testo_segnala = ""
	_ricostruisci_pausa()


func _ricostruisci_pausa() -> void:
	var g: StatoPartita = _g()
	var col: VBoxContainer = _apri("Pausa", "%s · meta %d" % [_punteggio(), int(g.point_no)], minf(660.0, get_viewport_rect().size.x - 28.0))
	var testa: Label = col.get_child(0)
	testa.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	testa.add_theme_font_size_override("font_size", 18)
	testa.add_theme_color_override("font_color", TemaPixel.ACCENT)
	testa.uppercase = true
	PausaPartita.costruisci(self, col)


# i comandi della pausa, chiamati dai suoi pulsanti (PausaPartita)

func riprendi_da_pausa() -> void:
	ses.comando("riprendi")
	_chiudi()


func sospendi_da_pausa() -> void:
	_chiudi()
	sospendi_chiesto.emit()


func ridisegna_pausa() -> void:
	_ricostruisci_pausa()


func abbandono_armato() -> bool:
	return _arma


## Abbandonare chiede un secondo tocco.
func abbandona(b: Button) -> void:
	if not _arma:
		_arma = true
		b.text = ARMA_ABBANDONO
		return
	ses.comando("riprendi")
	_chiudi()
	esci_dalla_partita.emit()


## PWA: paSegT. La riga con l'esito di «Segnala un problema».
func riga_segnalazione(dove: Container) -> void:
	_esito_segnala = TemaPixel.etichetta(_testo_segnala, 16, TemaPixel.MUTE)
	_esito_segnala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_esito_segnala.visible = _testo_segnala != ""
	dove.add_child(_esito_segnala)


## Una voce dei conti della giornata: etichetta a sinistra, importo con segno (verde se entra, rosso se esce).
func _riga_conto(nome: String, importo: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	var m: Label = TemaPixel.etichetta(nome, 18, TemaPixel.MUTE)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(m)
	r.add_child(TemaPixel.etichetta("%+d" % importo, 18, TemaPixel.GOOD if importo >= 0 else TemaPixel.BAD))
	return r


func _stat(nome: String, a: String, b: String) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	var x: Label = TemaPixel.etichetta(a, 20, TemaPixel.GOOD)
	x.custom_minimum_size = Vector2(70, 0)
	var y: Label = TemaPixel.etichetta(b, 20, TemaPixel.BAD)
	y.custom_minimum_size = Vector2(70, 0)
	y.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var m: Label = TemaPixel.etichetta(nome, 20, TemaPixel.MUTE)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(x)
	r.add_child(m)
	r.add_child(y)
	return r


## PWA: sgSay. Il messaggio sotto il pulsante, se la pausa e' aperta; falso altrimenti.
func di_segnalazione(testo: String) -> bool:
	if _aperto == null or not is_instance_valid(_esito_segnala) or not _aperto.is_ancestor_of(_esito_segnala):
		return false
	_testo_segnala = testo
	_esito_segnala.text = testo
	_esito_segnala.visible = true
	return true


# ---------------------------------------------------------------- intervallo

## HOOKS.half: la partita e' a meta' (G.mode = «half»); il campo e' fermo da solo.
func apri_intervallo() -> void:
	var col: VBoxContainer = _apri_grande("Intervallo", _punteggio())
	var sch: Button = TemaPixel.pulsante("Schemi", "sec")
	sch.pressed.connect(func() -> void: apri_schemi(false))
	var camb: Button = TemaPixel.pulsante("Cambi", "sec")
	camb.pressed.connect(func() -> void: apri_cambi(false))
	var cont: Button = TemaPixel.pulsante("Continua partita", "go")
	cont.pressed.connect(func() -> void:
		if _g().mode == "half" and not _forzato:
			_chiudi()
			ses.comando("secondo_tempo"))
	_riga(col, [sch, camb, cont]).alignment = BoxContainer.ALIGNMENT_CENTER


# ---------------------------------------------------------------- timeout

## PWA: il pulsante Timeout (bTO): il campo si ferma, l'energia sale, lo stall riparte da zero; si puo' cambiare lo schema d'attacco.
func apri_timeout() -> void:
	if not ses.comando("timeout"):
		return
	var col: VBoxContainer = _apri_grande("Timeout", "Energia +%d · stall a zero · uno a partita" % int(Timeout.TMO_REST))
	var sch: Button = TemaPixel.pulsante("Cambia schema", "sec")
	sch.pressed.connect(func() -> void: apri_schemi(true))
	var go: Button = TemaPixel.pulsante("Riprendi", "go")
	go.pressed.connect(func() -> void:
		ses.comando("fine_timeout")
		_chiudi())
	_riga(col, [sch, go]).alignment = BoxContainer.ALIGNMENT_CENTER


# ---------------------------------------------------------------- schemi

## PWA: openSchemes(first, fromHome). A inizio meta si sceglie solo lo schema che serve: se difendi (tiri tu il pull) quello difensivo, se attacchi quello d'attacco.
func apri_schemi(da_timeout: bool) -> void:
	var g: StatoPartita = _g()
	_da_timeout = da_timeout
	if not da_timeout:
		ses.comando("apri_finestra")
	var ruolo: String = "both"
	if da_timeout:
		ruolo = "att"   # il timeout cambia solo lo schema d'attacco
	elif g.in_match and g.mode == "ready":
		ruolo = "def" if int(g.pull_team) == 0 else "att"
	var sotto: String = "Timeout: il nuovo schema d'attacco vale da subito." if da_timeout else ("In questa meta difendi: scegli lo schema difensivo." if ruolo == "def" else ("In questa meta attacchi: scegli lo schema d'attacco." if ruolo == "att" else "Restano quelli scelti finché non li cambi."))
	var col: VBoxContainer = _apri("Schemi", "%s\n%s" % [_punteggio(), sotto], 760.0)
	var tab: Dictionary = Dati.tabella("grafica")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lista: VBoxContainer = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	col.add_child(scroll)
	var bottoni: Dictionary = {}
	for lato in ["att", "def"]:
		if ruolo != "both" and ruolo != lato:
			continue
		lista.add_child(TemaPixel.etichetta("Attacco" if lato == "att" else "Difesa", 22, TemaPixel.ACCENT))
		for o in tab["schemi_att" if lato == "att" else "schemi_def"]:
			var b: Button = TemaPixel.pulsante("%s — %s" % [o["name"], o["desc"]], "acceso" if g.sch[lato] == o["id"] else "sec")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.clip_text = false
			b.custom_minimum_size = Vector2(700, 0)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 17)
			bottoni[b] = [lato, o["id"]]
			b.pressed.connect(func() -> void:
				ses.comando("schema", [lato, o["id"]])
				for k in bottoni:
					if bottoni[k][0] == lato:
						TemaPixel.stile_pulsante(k, "acceso" if bottoni[k][1] == o["id"] else "sec")
						k.add_theme_font_size_override("font_size", 17))
			lista.add_child(b)
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.pressed.connect(func() -> void:
		if _da_timeout:
			ses.comando("fine_timeout")
		else:
			ses.comando("chiudi_finestra")
		_chiudi())
	_riga(col, [fatto])


# ---------------------------------------------------------------- cambi

## PWA: il pulsante Cambi (bSub) e il pannello obbligato dopo un infortunio (HOOKS.injury). Tocca un giocatore in campo e uno in panchina: si scambiano.
func apri_cambi(forzato: bool, infortunati: Array = []) -> void:
	_forzato = forzato
	if not forzato:
		ses.comando("apri_finestra")
	_ricostruisci_cambi(infortunati)


func _ricostruisci_cambi(infortunati: Array = []) -> void:
	var s: MatchSim = ses.sim
	var g: StatoPartita = s.g
	var sub: String = "Infortunio: scegli chi entra in campo." if _forzato else ("Linea %s: i cambi che fai valgono anche per le prossime mete di questa linea." % ("d'attacco" if str(g.line_k) == "o" else "di difesa") if g.lines != null else "")
	var col: VBoxContainer = _apri("Infortunio" if _forzato else "Cambi", sub, 720.0)
	var in_campo: Array = []
	for q in s.t[0]:
		in_campo.append(q.id)
	var scelto: Variant = ses.comandi.swap_sel
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	scroll.add_child(lista)
	col.add_child(scroll)
	for gruppo in [["In campo", true], ["Panchina", false]]:
		lista.add_child(TemaPixel.etichetta(gruppo[0], 20, TemaPixel.ACCENT))
		var griglia: GridContainer = GridContainer.new()
		griglia.columns = 2
		griglia.add_theme_constant_override("h_separation", 6)
		griglia.add_theme_constant_override("v_separation", 4)
		lista.add_child(griglia)
		for q in s.sq:
			if in_campo.has(q.id) != gruppo[1]:
				continue
			var inj: bool = q.inj > 0.0
			var testo: String = "%s · %s · %d%s" % [q.name, "handler" if q.role == "H" else "cutter", int(Js.arrotonda(s.rose.ovr_x(q))), (" · infortunato (%d)" % int(q.inj)) if inj else ""]
			var stile: String = "acceso" if scelto != null and int(scelto) == q.id else "sec"
			var b: Button = TemaPixel.pulsante(testo, "pericolo" if (inj and not gruppo[1]) else stile)
			b.custom_minimum_size = Vector2(330, 0)
			b.add_theme_font_size_override("font_size", 17)
			b.disabled = inj and not gruppo[1]
			var id: int = q.id
			b.pressed.connect(func() -> void:
				ses.comando("cambio", [id])
				_ricostruisci_cambi(infortunati))
			griglia.add_child(b)
	var azioni: Array = []
	var blocco: Variant = s.rose.block_ids(ses.comandi.block_def())
	if blocco != null:
		var tutti: Button = TemaPixel.pulsante("Cambia tutti e 7", "sec")
		tutti.pressed.connect(func() -> void:
			ses.comando("cambia_tutti")
			_ricostruisci_cambi(infortunati))
		azioni.append(tutti)
	var ha_inf: bool = false
	for q in s.t[0]:
		if q.inj > 0.0:
			ha_inf = true
	if ha_inf:
		var auto: Button = TemaPixel.pulsante("Cambio automatico", "sec")
		auto.pressed.connect(func() -> void:
			ses.comando("cambio_automatico")
			_ricostruisci_cambi(infortunati))
		azioni.append(auto)
	# cambio obbligato: finche' c'e' un infortunato in campo e in panchina c'e' qualcuno che puo' entrare (mustSub)
	var deve: bool = false
	if _forzato and ha_inf:
		for q in s.sq:
			if not (q.inj > 0.0) and not in_campo.has(q.id):
				deve = true
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.disabled = deve
	fatto.pressed.connect(func() -> void:
		if deve:
			return
		_forzato = false
		ses.comando("chiudi_finestra")
		if g.mode == "half":
			apri_intervallo()
		else:
			_chiudi())
	azioni.append(fatto)
	_riga(col, azioni)


# ---------------------------------------------------------------- fine partita

## HOOKS.over (showOver): il risultato, il messaggio della modalita' e il confronto delle statistiche. La carriera, le crescite e i conti: tappe M7-M8.
func apri_fine() -> void:
	var g: StatoPartita = _g()
	var vinto: bool = g.score[0] > g.score[1]
	var titolo: String = "Vittoria!" if vinto else ("Sconfitta a tavolino" if g.forfeit == true else "Sconfitta")
	var col: VBoxContainer = _apri(titolo, _punteggio(), 520.0)
	var fin: Variant = g.finish
	if fin is Dictionary and fin.get("title") is Dictionary:
		col.add_child(TemaPixel.etichetta(str(fin["title"]["text"]), 26, TemaPixel.ACCENT))
	if fin is Dictionary and str(fin.get("msg", "")) != "":
		col.add_child(TemaPixel.etichetta(str(fin["msg"]), 18, TemaPixel.MUTE))
	var cont: Button = TemaPixel.pulsante("Continua", "go")
	cont.pressed.connect(func() -> void:
		_chiudi()
		esci_dalla_partita.emit())
	col.add_child(cont)
	if fin is Dictionary and fin.get("grow") is Array and not (fin["grow"] as Array).is_empty():
		col.add_child(TemaPixel.etichetta("Crescita in partita", 18, TemaPixel.ACCENT))
		var per_giocatore: Dictionary = {}
		for c in fin["grow"]:
			if not per_giocatore.has(c["name"]):
				per_giocatore[c["name"]] = []
			per_giocatore[c["name"]].append("%s %d→%d" % [Overall.LBL.get(c["k"], c["k"]), int(c["from"]), int(c["to"])])
		for nome in per_giocatore:
			col.add_child(TemaPixel.etichetta("%s: %s" % [nome, ", ".join(per_giocatore[nome])], 16, TemaPixel.MUTE))
	if fin is Dictionary and fin.get("hurt") is Array and not (fin["hurt"] as Array).is_empty():
		col.add_child(TemaPixel.etichetta("Infortuni: " + ", ".join((fin["hurt"] as Array).map(func(h: Dictionary) -> String: return "%s (%d %s di stop)" % [h["name"], h["inj"], "partite" if h["inj"] > 1 else "partita"])) + ".", 16, TemaPixel.BAD))
	if fin is Dictionary and fin.get("mny") is Dictionary and CarrieraApp.attiva():
		var mny: Dictionary = fin["mny"]
		col.add_child(TemaPixel.etichetta("Conti della giornata", 18, TemaPixel.ACCENT))
		for riga in EconomiaPartita.money_rows(CarrieraApp.sv, mny):
			col.add_child(_riga_conto(str(riga[0]), int(riga[1])))
		col.add_child(_riga_conto("Saldo", int(mny["net"])))
	if not g.st.is_empty():
		var pct: Callable = func(t: int) -> String: return "%d%%" % int(Js.arrotonda(g.st["cmp"][t] / g.st["thr"][t] * 100.0)) if g.st["thr"][t] != 0 else "–"
		for r in [["Lanci riusciti", pct.call(0), pct.call(1)], ["Turnover causati", str(int(g.st["to"][1])), str(int(g.st["to"][0]))], ["Salti vinti", str(int(g.st["jump"][0])), str(int(g.st["jump"][1]))],
				["Tuffi riusciti", str(int(g.st["dive"][0])), str(int(g.st["dive"][1]))], ["Handblock", str(int(g.st["hb"][0])), str(int(g.st["hb"][1]))], ["Prese mancate", str(int(g.st["drop"][0])), str(int(g.st["drop"][1]))]]:
			col.add_child(_stat(r[0], r[1], r[2]))

