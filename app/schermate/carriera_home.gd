class_name SchermataCarrieraHome
extends GuscioSchermata
## La schermata principale della carriera (PWA: «home» e «event», renderHome/renderEvent): la prossima partita, la classifica e i conti. Provvisoria (tappa M6): per ora si gioca la partita
## e, a stagione chiusa, si apre la nuova; rosa, mercato, club, allenamenti e posta arrivano con le schermate seguenti di M8.

func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("%s" % CarrieraApp.sv.team, "res://app/main.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	corpo.add_child(TemaPixel.etichetta("%s · stagione %d · crediti %d" % [Campionato.SERIES_NAME.get(sv.sr, ""), sv.season, sv.cash], 18, TemaPixel.MUTE))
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
	return r


## Quello che aspetta una risposta prima di andare avanti: l'esonero, la scelta dello sponsor (a inizio stagione) o un imprevisto (PWA: renderHome, openEvt, openFired).
func _decisioni() -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	if sv.d.get("fired") is Dictionary:
		_esonero(sv)
		return
	var sp: Variant = sv.d.get("sp")
	if sp is Dictionary and sp.get("off") is Array:
		_sponsor(sv, sp)
	elif sv.d.get("evt") is Dictionary:
		_imprevisto(sv)


func _esonero(sv: StatoCarriera) -> void:
	var f: Dictionary = sv.d["fired"]
	var offerte: Array = f.get("offers", [])
	var col: VBoxContainer = finestra("Esonerato", "%s ti ha esonerato (stagione %d, giornata %d): i conti sono rimasti in rosso troppo a lungo. %s" % [f["team"], int(f["s"]), int(f["r"]) + 1, "Puoi ripartire da uno di questi club, piu' modesti." if not offerte.is_empty() else "La carriera finisce qui; lo slot resta salvato."], 640.0)
	for club in offerte:   # PWA: openFired/firedAccept: si riparte da un altro club, in qualunque lega
		var bo: Button = TemaPixel.pulsante("%s · %s" % [club, LegaIncrociata.club_league_txt(club)], "sec")
		bo.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bo.add_theme_font_size_override("font_size", 17)
		bo.pressed.connect(func() -> void:
			var r: Dictionary = EconomiaPartita.fired_accept(sv, CarrieraApp.ctx, club)
			if r["sv"] != sv:
				CarrieraApp.sostituisci(r["sv"])
				CarrieraApp.messaggio = str(r["msg"])
				chiudi_finestra()
				_mostra())
		col.add_child(bo)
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


func _colonna_partita(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(330, 0)
	col.add_theme_constant_override("separation", 8)
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		var europa: bool = Eucf.eu_before_new_season(sv)   # campionato chiuso e qualificati: si gioca l'EUCF prima della stagione nuova
		var a_camp: bool = sv.event == "eu" and not bool(sv.d.get("done", false))
		col.add_child(TemaPixel.etichetta("Qualificati per l'EUCF" if europa else ("Coppa conclusa" if a_camp else "Stagione conclusa"), 24, TemaPixel.ACCENT))
		var avanti: Button = TemaPixel.pulsante("Gioca l'EUCF" if europa else ("Torna al campionato" if a_camp else "Nuova stagione"), "go")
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
	col.add_child(TemaPixel.etichetta("contro %s" % m["name"], 26, TemaPixel.INK))
	col.add_child(TemaPixel.etichetta("forza: tu %d · loro %d" % [int(Js.arrotonda(Forza.squad_power(sv))), int(Js.arrotonda(EconomiaPartita.opp_pow_of(sv, m["name"])))], 17, TemaPixel.MUTE))
	var pubblico: String = PartitaCarriera.crowd_txt(sv, CarrieraApp.ctx, m)
	if pubblico != "":
		col.add_child(TemaPixel.etichetta(pubblico, 16, TemaPixel.MUTE))
	var gioca: Button = TemaPixel.pulsante("Gioca", "go")
	gioca.pressed.connect(func() -> void:
		PartitaApp.carriera_attiva = true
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
		_mostra())
	col.add_child(ok)


func _classifica(sv: StatoCarriera) -> Control:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g: GridContainer = GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	scorri.add_child(g)
	for t in ["", "Squadra", "V", "P", "Pt"]:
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
		g.add_child(nome)
		g.add_child(TemaPixel.etichetta(str(int(t["w"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["l"])), 16, c))
		g.add_child(TemaPixel.etichetta(str(int(t["pts"])), 16, c))
	return scorri
