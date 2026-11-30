class_name SchermataCarrieraHome
extends GuscioCarriera
## La schermata principale della carriera (PWA: «home» e «event», renderHome/renderEvent): la prossima partita, la classifica e i conti. Provvisoria (tappa M6): per ora si gioca la partita
## e, a stagione chiusa, si apre la nuova; rosa, mercato, club, allenamenti e posta arrivano con le schermate seguenti di M8.

var _stampa: Variant = null   # la conferenza stampa che aspetta, dopo una partita giocata


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("%s" % CarrieraApp.sv.team, "res://app/main.tscn")
	aiuto()
	_stampa = CarrieraApp.stampa
	CarrieraApp.stampa = null
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var testata: HBoxContainer = HBoxContainer.new()
	var riga_info: Label = TemaPixel.etichetta("%s · stagione %d · crediti %d" % [Campionato.SERIES_NAME.get(sv.sr, ""), sv.season, sv.cash], 18, TemaPixel.MUTE)
	riga_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testata.add_child(riga_info)
	var consigliami: Button = TemaPixel.pulsante("Consiglio", "sec")
	consigliami.add_theme_font_size_override("font_size", 15)
	consigliami.pressed.connect(consiglio)
	testata.add_child(consigliami)
	var da_fare: Array = Cruscotto.da_fare(sv)
	var settimana: Button = TemaPixel.pulsante("Questa settimana · %d" % da_fare.size() if not da_fare.is_empty() else "Questa settimana", "sec")
	settimana.name = "settimana"
	settimana.add_theme_font_size_override("font_size", 15)
	if da_fare.any(func(x: Array) -> bool: return x[0] == "bad"):
		settimana.add_theme_color_override("font_color", TemaPixel.BAD)
	elif da_fare.any(func(x: Array) -> bool: return x[0] == "warn"):
		settimana.add_theme_color_override("font_color", TemaPixel.ACCENT)
	settimana.pressed.connect(_settimana.bind(sv))
	testata.add_child(settimana)
	if sv.d.get("coach") is Dictionary:   # PWA: il volto dell'allenatore in alto a destra: si tocca per cambiare nome o volto (hCoach)
		var coach: Button = TemaPixel.pulsante(Allenatore.titolo(sv), "sec")
		coach.add_theme_font_size_override("font_size", 15)
		coach.pressed.connect(func() -> void:
			SchermataCarrieraAllenatore.apri_modifica(sv)
			get_tree().change_scene_to_file("res://app/schermate/carriera_allenatore.tscn"))
		testata.add_child(coach)
	corpo.add_child(testata)
	if CarrieraApp.messaggio != "":
		var m: Label = TemaPixel.etichetta(CarrieraApp.messaggio, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(m)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 12)
	corpo.add_child(riga)
	riga.add_child(_colonna_partita(sv))
	riga.add_child(_classifica(sv))
	corpo.add_child(_navigazione())
	_decisioni.call_deferred()


## I pulsanti verso le altre schermate della carriera.
func _navigazione() -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	for v in [["Rosa", "res://app/schermate/carriera_rosa.tscn"], ["Allenamento", "res://app/schermate/carriera_allenamento.tscn"], ["Mercato", "res://app/schermate/carriera_mercato.tscn"], ["Club", "res://app/schermate/carriera_club.tscn"], ["Campionato", "res://app/schermate/carriera_campionato.tscn"], ["Posta · %d" % Posta.posta_unread(CarrieraApp.sv), "res://app/schermate/carriera_posta.tscn"]]:
		var b: Button = TemaPixel.pulsante(v[0], "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(v[1]))
		r.add_child(b)
		TemaPixel.stringi_se_tradotto(b)
	return r


## PWA: renderTodo. «Questa settimana»: cio' che serve adesso, ogni riga porta alla schermata giusta; in fondo notizie e archivio degli avvisi.
func _settimana(sv: StatoCarriera) -> void:
	var righe: Array = Cruscotto.da_fare(sv)
	var col: VBoxContainer = finestra("Questa settimana", "" if not righe.is_empty() else ("Tutto in ordine: puoi giocare." if GiroStagione.next_match(sv) != null else "Niente da sistemare per ora."), 560.0)
	righe.append(["ok", "Notizie e archivio degli avvisi", "news"])
	for x in righe:
		var b: Button = TemaPixel.pulsante(str(x[1]), "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", {"bad": TemaPixel.BAD, "warn": TemaPixel.ACCENT, "ok": TemaPixel.INK}[x[0]])
		b.pressed.connect(_vai.bind(sv, str(x[2])))
		col.add_child(b)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(chiudi_finestra)
	col.add_child(chiudi)


func _vai(sv: StatoCarriera, dove: String) -> void:
	chiudi_finestra()
	if dove == "sponsor":
		_sponsor(sv, sv.d["sp"])
		return
	if dove == "news":
		SchermataCarrieraPosta.apri_su = "notizie"
	var scena: String = {"club": "club", "roster": "rosa", "train": "allenamento", "market": "mercato", "alerts": "posta", "news": "posta"}[dove]
	get_tree().change_scene_to_file("res://app/schermate/carriera_%s.tscn" % scena)


## Quello che aspetta una risposta prima di andare avanti: l'esonero, la scelta dello sponsor (a inizio stagione) o un imprevisto (PWA: renderHome, openEvt, openFired).
func _decisioni() -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	var stampa: Variant = _stampa   # PWA: pressNext vale solo per questo arrivo: se un'altra finestra e' aperta, la conferenza si perde
	_stampa = null
	if fumetto("home", _decisioni):   # prima il fumetto della schermata, poi le scelte
		return
	if sv.d.get("fired") is Dictionary:
		_esonero(sv)
		return
	var sp: Variant = sv.d.get("sp")
	if sp is Dictionary and sp.get("off") is Array:
		_sponsor(sv, sp)
	elif sv.d.get("evt") is Dictionary:
		_imprevisto(sv)
	elif stampa is Dictionary:
		conferenza(stampa, _mostra)


func _esonero(sv: StatoCarriera) -> void:
	var f: Dictionary = sv.d["fired"]
	var offerte: Array = f.get("offers", [])
	var testo: String = "I conti sono rimasti in rosso troppo a lungo e la dirigenza ha perso la pazienza. " + ("La carriera continua, ma da un club meno forte: scegli quale. Storico, trofei e traguardi restano tuoi; la reputazione scende." if not offerte.is_empty() else "La carriera finisce qui; lo slot resta salvato.")
	var col: VBoxContainer = finestra("%s ti ha esonerato" % f["team"], testo, 640.0)
	for club in offerte:   # PWA: openFired/firedAccept: si riparte da un altro club, in qualunque lega
		var bo: Button = TemaPixel.pulsante("%s · %s · forza %d" % [club, LegaIncrociata.club_league_txt(club), int(Js.arrotonda(EconomiaPartita.q_pow_of(club)))], "sec")
		bo.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bo.add_theme_font_size_override("font_size", 17)
		bo.pressed.connect(func() -> void:
			var r: Dictionary = EconomiaPartita.fired_accept(sv, CarrieraApp.ctx, club)
			if r["sv"] != sv:
				CarrieraApp.sostituisci(r["sv"])
				CarrieraApp.messaggio = str(r["msg"])
				chiudi_finestra()
				_mostra())
		bo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(StemmaClub.accanto(str(club), 22, bo))
	var b: Button = TemaPixel.pulsante("Torna al titolo", "go" if offerte.is_empty() else "sec")
	b.pressed.connect(func() -> void:
		CarrieraApp.chiudi()
		get_tree().change_scene_to_file("res://app/main.tscn"))
	col.add_child(b)


## PWA: spOffer/spChoose. Tre contratti: finche' non scegli vale quello equilibrato.
func _sponsor(sv: StatoCarriera, sp: Dictionary) -> void:
	var col: VBoxContainer = finestra("Il tuo sponsor", "Scegli il contratto della stagione: ogni partita porta i crediti fissi, a fine stagione il bonus se raggiungi l'obiettivo.", 640.0)
	for i in (sp["off"] as Array).size():
		var o: Dictionary = sp["off"][i]
		var kind: Dictionary = Sponsor.SP_KIND[o["k"]]
		var b: Button = TemaPixel.pulsante("%s · %s\n%d crediti a partita, %s" % [o["name"], kind["n"], int(o["fix"]), Sponsor.sp_bonus_txt(o["obj"])], "go" if o["k"] == "bal" else "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			Sponsor.sp_choose(sv, i)
			CarrieraApp.salva()
			chiudi_finestra()
			_mostra())
		col.add_child(b)
		var d: Label = TemaPixel.etichetta(str(Sponsor.SP_DESCR[o["k"]]), 15, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d)


## PWA: openEvt/evtAnswer. Un imprevisto: le scelte, poi l'esito.
func _imprevisto(sv: StatoCarriera) -> void:
	var e: Dictionary = sv.d["evt"]
	var t: Array = Dinamica.evt_testo(sv, e["id"], e["a"])
	var col: VBoxContainer = finestra(str(t[0]), str(t[1]), 560.0)
	var ops: Array = Dinamica.evt_opzioni(sv, e["id"], e["a"])
	for i in ops.size():
		var b: Button = TemaPixel.pulsante(str(ops[i]["t"]), "go" if i == 0 else "sec")
		b.disabled = not ops[i]["ok"]
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			var res: String = Dinamica.evt_answer(sv, CarrieraApp.ctx, i)
			if res == "":
				return
			CarrieraApp.salva()
			var col2: VBoxContainer = finestra(str(t[0]), res, 560.0)
			var ok: Button = TemaPixel.pulsante("Ok", "go")
			ok.pressed.connect(func() -> void:
				chiudi_finestra()
				_mostra())
			col2.add_child(ok))
		col.add_child(b)


## PWA: endSeasonHTML(o) (50-schermate/25-fine-stagione.js). Com'e' andata la stagione: il titolo, poi le pastiglie (classifica, qualificazione, premio, sponsor, saldo, MVP) e i premi con la squadra ideale dietro un pulsante.
func _scheda_fine_stagione(col: VBoxContainer, sv: StatoCarriera, nx: Dictionary, europa: bool) -> void:
	var hx: Variant = (sv.d.get("hist", []) as Array)[0] if not (sv.d.get("hist", []) as Array).is_empty() else null
	col.add_child(TemaPixel.etichetta("Stagione %d conclusa · %s" % [sv.season, Campionato.SERIES_NAME.get(sv.sr, "")], 16, TemaPixel.MUTE))
	var titolo: Label = TemaPixel.etichetta(str(nx.get("short", "")).replace(" Per la prossima stagione si sblocca il Campionato europeo.", ""), 22, TemaPixel.ACCENT if Js.vero(nx.get("tit")) else TemaPixel.INK)
	titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(titolo)
	var pillole: Array = []
	if Js.vero(nx.get("rank")):
		pillole.append(["Classifica", "%d°" % int(nx["rank"]), TemaPixel.INK])
	if Js.vero(nx.get("qual")):
		pillole.append(["Qualificazione", "EUCF", TemaPixel.GOOD])
	if nx.get("prize") != null:
		pillole.append(["Premio", "+%d crediti" % int(nx["prize"]), TemaPixel.INK])
		if sv.d.get("obj") is Dictionary:
			pillole.append(["Sponsor", ("+%d crediti" % int(nx.get("objPay", sv.d["obj"]["reward"]))) if Js.vero(nx.get("objOk")) else "nessun bonus", TemaPixel.GOOD if Js.vero(nx.get("objOk")) else TemaPixel.BAD])
	pillole.append(["Saldo attuale", "%d crediti" % int(Js.arrotonda(float(sv.cash))), TemaPixel.INK])
	if hx is Dictionary and Js.vero(hx.get("mvp")):
		pillole.append(["MVP", "%s (%s)" % [hx["mvp"], hx.get("mvpS", "")], TemaPixel.INK])
	for x in pillole:
		var r: HBoxContainer = HBoxContainer.new()
		var k: Label = TemaPixel.etichetta(str(x[0]), 15, TemaPixel.MUTE)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(k)
		r.add_child(TemaPixel.etichetta(str(x[1]), 16, x[2]))
		col.add_child(r)
	if hx is Dictionary and not (hx.get("aw", []) as Array).is_empty():
		var premi: Button = TemaPixel.pulsante("Premi e squadra ideale", "sec")
		premi.pressed.connect(func() -> void:
			var f: VBoxContainer = finestra("Premi della stagione · %s" % Campionato.SERIES_NAME.get(sv.sr, ""), "", 640.0)
			for a in hx["aw"]:
				f.add_child(BachecaCarriera.riga_premio(a))
			var b7: Array = hx.get("best7", [])
			if not b7.is_empty():
				var t: Label = TemaPixel.etichetta("Squadra ideale: " + ", ".join(b7.map(func(q: Dictionary) -> String: return "%s (%s)" % [q["name"], q["pos"]])), 15, TemaPixel.INK)
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				f.add_child(t)
			var ok: Button = TemaPixel.pulsante("Chiudi", "go")
			ok.pressed.connect(chiudi_finestra)
			f.add_child(ok))
		col.add_child(premi)
	if not europa:
		var n: Label = TemaPixel.etichetta("Tutti invecchiano di un anno. La rosa torna in piena forma; le giornate senza partita diventano allenamenti e in Posta trovi i maggiori progressi dell’estate.", 14, TemaPixel.MUTE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(n)
	else:
		col.add_child(TemaPixel.etichetta("Concludi l’EUCF per iniziare il prossimo campionato.", 14, TemaPixel.MUTE))


func _colonna_partita(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(330, 0)
	col.add_theme_constant_override("separation", 4)   # con la linea delle giornate deve starci anche sugli schermi bassi
	var m: Variant = GiroStagione.next_match(sv)
	col.add_child(LineaGiornate.crea(Cruscotto.linea(sv, CarrieraApp.ctx)))
	if m == null:
		var europa: bool = Eucf.eu_before_new_season(sv)   # campionato chiuso e qualificati: si gioca l'EUCF prima della stagione nuova
		var a_camp: bool = sv.event == "eu" and not bool(sv.d.get("done", false))
		var nx: Variant = sv.d.get("next")
		if nx is Dictionary and not a_camp:
			_scheda_fine_stagione(col, sv, nx, europa)
		else:
			col.add_child(TemaPixel.etichetta("Qualificati per l'EUCF" if europa else ("Coppa conclusa" if a_camp else "Stagione conclusa"), 24, TemaPixel.ACCENT))
		var avanti: Button = TemaPixel.pulsante("Gioca l'EUCF" if europa else ("Torna al campionato" if a_camp else "Inizia la nuova stagione"), "go")
		avanti.pressed.connect(func() -> void:
			if europa:
				Eucf.open_season_europe(sv, CarrieraApp.ctx)
			elif a_camp:
				sv.d["event"] = "camp"
			elif GiroStagione.new_season(sv, CarrieraApp.ctx):
				CarrieraApp.messaggio = "Comincia la stagione %d." % sv.season
			CarrieraApp.salva()
			_mostra())
		col.add_child(avanti)
		return col
	col.add_child(TemaPixel.etichetta(str(m["label"]), 20, TemaPixel.ACCENT))
	var avversaria: Label = TemaPixel.etichetta("contro %s" % m["name"], 26, TemaPixel.INK)
	avversaria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(StemmaClub.accanto(str(m["name"]), 34, avversaria))
	var sospesa: bool = Sospensione.valida(sv)
	if sospesa:
		var sc: Array = sv.d["susp"]["score"]
		col.add_child(TemaPixel.etichetta("Sospesa sul %d–%d contro %s" % [int(sc[0]), int(sc[1]), m["name"]], 17, TemaPixel.GOOD))
	col.add_child(TemaPixel.etichetta("forza: tu %d · loro %d" % [int(Js.arrotonda(Forza.squad_power(sv))), int(Js.arrotonda(EconomiaPartita.opp_pow_of(sv, m["name"])))], 17, TemaPixel.MUTE))
	var pubblico: String = PartitaCarriera.crowd_txt(sv, CarrieraApp.ctx, m)
	if pubblico != "":
		col.add_child(TemaPixel.etichetta(pubblico, 16, TemaPixel.MUTE))
	var gioca: Button = TemaPixel.pulsante("Riprendi la partita" if sospesa else "Gioca", "go")
	gioca.pressed.connect(func() -> void:
		PartitaApp.carriera_attiva = true
		PartitaApp.riprendi_carriera = sospesa
		PartitaApp.veloce = {}
		PartitaApp.allenamento_cfg = {}
		PartitaApp.torneo_attivo = false
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1
		CarrieraApp.messaggio = ""
		get_tree().change_scene_to_file("res://app/partita/partita.tscn"))
	col.add_child(gioca)
	var sim: Button = TemaPixel.pulsante("Simula", "sec")
	sim.pressed.connect(func() -> void: _simula(sv))
	col.add_child(sim)
	return col


## PWA: simCareerMatch + showSim. La partita si gioca da sola con la potenza di oggi; poi il risultato e i conti.
func _simula(sv: StatoCarriera) -> void:
	StatisticheAnonime.istanza.conta("carriera", true)
	var r: Dictionary = PartitaCarriera.simula(sv, CarrieraApp.ctx)
	if r.is_empty():
		return
	CarrieraApp.salva()
	var col: VBoxContainer = finestra("Vittoria!" if r["win"] else "Sconfitta", "%s %d – %d %s\n%s" % [sv.team, r["su"], r["so"], r["m"]["name"], r["msg"]], 560.0)
	if r["title"] is Dictionary:
		col.add_child(TemaPixel.etichetta(str(r["title"]["text"]), 24, TemaPixel.ACCENT))
	var mny: Variant = sv.d.get("lastMoney")
	if mny is Dictionary:
		for riga in EconomiaPartita.money_rows(sv, mny):
			var rr: HBoxContainer = HBoxContainer.new()
			var l: Label = TemaPixel.etichetta(str(riga[0]), 16, TemaPixel.MUTE)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rr.add_child(l)
			rr.add_child(TemaPixel.etichetta("%+d" % int(riga[1]), 16, TemaPixel.GOOD if int(riga[1]) >= 0 else TemaPixel.BAD))
			col.add_child(rr)
		col.add_child(TemaPixel.etichetta("Saldo %+d" % int(mny["net"]), 18, TemaPixel.GOOD if int(mny["net"]) >= 0 else TemaPixel.BAD))
	var ok: Button = TemaPixel.pulsante("Ok", "go")
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		if r["title"] is Dictionary:   # PWA: simAfter = openCupScene(title, after)
			festa(r["title"])
		else:
			_mostra())
	col.add_child(ok)


## La festa del titolo sopra la schermata principale; con «Continua» si torna qui.
func festa(titolo: Dictionary) -> SchermataCoppa:
	var coppa: SchermataCoppa = SchermataCoppa.new(FestaTitolo.prepara(CarrieraApp.sv, titolo))
	coppa.chiusa.connect(_mostra)
	add_child(coppa)
	return coppa


func _classifica(sv: StatoCarriera) -> Control:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g: GridContainer = GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	scorri.add_child(g)
	for t in ["", "Squadra", Traduttore.sigla("V"), "P" if Traduttore.lingua == "it" else Traduttore.sigla("S"), "Pt"]:
		g.add_child(TemaPixel.etichetta(t, 15, TemaPixel.MUTE))
	var nomi: Array = sv.d["mem"][sv.sr]
	var ord: Array = Calendario.ranking(sv.d["tab"], nomi)
	for i in ord.size():
		var n: String = ord[i]
		var t: Dictionary = sv.d["tab"][n]
		var c: Color = TemaPixel.ACCENT if n == sv.team else TemaPixel.INK
		g.add_child(TemaPixel.etichetta(str(i + 1), 16, c))
		var nome: Label = TemaPixel.etichetta(n, 16, c)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		g.add_child(StemmaClub.accanto(n, 15, nome))
		g.add_child(TemaPixel.etichetta(str(int(t["w"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["l"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["pts"])), 16, c))
	return scorri
