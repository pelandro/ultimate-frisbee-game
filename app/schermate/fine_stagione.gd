class_name SchedaFineStagione
extends RefCounted
## La scheda di fine stagione in cima alla Lega, una sola per tutti i campionati. PWA: endSeasonHTML(o) (50-schermate/25-fine-stagione.js).
## Com'e' andata (titolo e pastiglie), il grande tasto per ripartire (o per l'EUCF), poi i premi e la squadra ideale dietro un pulsante.


## `schermata` apre la finestra dei premi; `ridisegna` si chiama dopo che e' partita la stagione nuova o l'EUCF.
static func crea(schermata: GuscioCarriera, sv: StatoCarriera, ridisegna: Callable) -> PanelContainer:
	var nx: Dictionary = sv.d["next"]
	var storia: Array = sv.d.get("hist", [])
	var hx: Variant = storia[0] if not storia.is_empty() else null
	var europa: bool = Eucf.eu_before_new_season(sv)
	var p: PanelContainer = PanelContainer.new()
	p.name = "fine_stagione"
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#2a2410") if Js.vero(nx.get("tit")) else RiquadriCasa.FONDO, TemaPixel.ACCENT if Js.vero(nx.get("tit")) else Color.BLACK, 3, Vector2(12, 8))
	stile.border_color = TemaPixel.ACCENT
	p.add_theme_stylebox_override("panel", stile)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	p.add_child(riga)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.6
	riga.add_child(col)
	col.add_child(_testo("Stagione %d conclusa · %s" % [sv.season, Campionato.SERIES_NAME.get(sv.sr, "")], 15, RiquadriCasa.PICCOLA))
	col.add_child(_testo(str(nx.get("short", "")).replace(" Per la prossima stagione si sblocca il Campionato europeo.", ""), 22, TemaPixel.ACCENT))
	var pastiglie: HFlowContainer = HFlowContainer.new()
	pastiglie.add_theme_constant_override("h_separation", 6)
	pastiglie.add_theme_constant_override("v_separation", 6)
	col.add_child(pastiglie)
	if Js.vero(nx.get("rank")):
		pastiglie.add_child(_pastiglia("Classifica", "%d°" % int(nx["rank"]), TemaPixel.INK))
	if Js.vero(nx.get("qual")):
		pastiglie.add_child(_pastiglia("Qualificazione", "EUCF", TemaPixel.GOOD))
	if nx.get("prize") != null:
		pastiglie.add_child(_pastiglia("Premio", "+%d crediti" % int(nx["prize"]), TemaPixel.INK))
		if sv.d.get("obj") is Dictionary:
			var preso: bool = Js.vero(nx.get("objOk"))
			pastiglie.add_child(_pastiglia("Sponsor", ("+%d crediti" % int(nx.get("objPay", sv.d["obj"]["reward"]))) if preso else "nessun bonus", TemaPixel.GOOD if preso else Color("#ff9a8a")))
	pastiglie.add_child(_pastiglia("Saldo attuale", "%d crediti" % int(Js.arrotonda(float(sv.cash))), TemaPixel.INK))
	if hx is Dictionary and Js.vero(hx.get("mvp")):
		pastiglie.add_child(_pastiglia("MVP", "%s (%s)" % [hx["mvp"], hx.get("mvpS", "")], TemaPixel.INK))
	var destra: VBoxContainer = VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.alignment = BoxContainer.ALIGNMENT_CENTER
	riga.add_child(destra)
	var avanti: Button = TemaPixel.pulsante(("Vai all’EUCF" if Eucf.eu_active(sv) else "Gioca l’EUCF") if europa else "Inizia la nuova stagione", "go")
	avanti.name = "avanti"
	avanti.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	avanti.add_theme_font_size_override("font_size", 20)
	avanti.pressed.connect(func() -> void:
		if europa:
			Eucf.open_season_europe(sv, CarrieraApp.ctx)
		elif GiroStagione.new_season(sv, CarrieraApp.ctx):
			CarrieraApp.messaggio = "Comincia la stagione %d." % sv.season
		CarrieraApp.salva()
		ridisegna.call())
	destra.add_child(avanti)
	destra.add_child(_testo("Concludi l’EUCF per iniziare il prossimo campionato." if europa else "Tutti invecchiano di un anno. La rosa torna in piena forma; le giornate senza partita diventano allenamenti e in Posta trovi i maggiori progressi dell’estate.", 14, RiquadriCasa.PICCOLA))
	if hx is Dictionary and not (hx.get("aw", []) as Array).is_empty():
		var premi: Button = TemaPixel.pulsante("Premi e squadra ideale", "sec")
		premi.add_theme_font_size_override("font_size", 17)
		premi.pressed.connect(_premi.bind(schermata, sv, hx))
		destra.add_child(premi)
	return p


static func _premi(schermata: GuscioCarriera, sv: StatoCarriera, hx: Dictionary) -> void:
	var f: VBoxContainer = schermata.finestra("Premi della stagione · %s" % Campionato.SERIES_NAME.get(sv.sr, ""), "", 640.0)
	for a in hx["aw"]:
		f.add_child(BachecaCarriera.riga_premio(a))
	var migliori: Array = hx.get("best7", [])
	if not migliori.is_empty():
		f.add_child(_testo("Squadra ideale: " + ", ".join(migliori.map(func(q: Dictionary) -> String: return "%s (%s)" % [q["name"], q["pos"]])), 15, TemaPixel.INK))
	var ok: Button = TemaPixel.pulsante("Chiudi", "go")
	ok.pressed.connect(schermata.chiudi_finestra)
	f.add_child(ok)


static func _testo(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _pastiglia(chiave: String, valore: String, colore: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1d293c"), Color.BLACK, 2, Vector2(8, 2)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var k: Label = TemaPixel.etichetta(chiave, 13, RiquadriCasa.PICCOLA)
	k.uppercase = true
	v.add_child(k)
	var cifra: Label = TemaPixel.etichetta(valore, 17, colore)
	cifra.autowrap_mode = TextServer.AUTOWRAP_OFF   # nella riga che va a capo un testo «a capo» si ridurrebbe a una lettera per riga
	v.add_child(cifra)
	return p
