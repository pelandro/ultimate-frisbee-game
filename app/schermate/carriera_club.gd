class_name SchermataCarrieraClub
extends GuscioCarriera
## Il club (PWA: schermata «club», renderClub in 50-schermate/04-club.js e 13-staff.js e 23-conti-club.js): quattro schede. Societa' (stadio, sponsor e obiettivo, sfida della dirigenza, conti delle ultime partite,
## avviso del rosso, obiettivi dei giocatori, bilancio previsionale), Strutture (Centro sportivo, Vivaio, Tribune), Staff (preparatore, fisioterapista, analista con i candidati) e Bacheca (trofei, albo d'oro,
## stagioni, traguardi, record e Hall of Fame: `BachecaCarriera`). Provvisoria (tappa M6): mancano gli stemmi e i volti.

static var scheda: String = "man"   # man, str, stf, hon
static var sotto: String = "hon"   # nella Bacheca: hon (stagioni), ach (traguardi), rec (record)
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Club", "res://app/schermate/carriera_home.tscn")
	_mostra()
	fumetto.call_deferred("club")


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	corpo.add_child(TemaPixel.etichetta("Crediti: %d%s" % [sv.cash, "  ·  " + _nota if _nota != "" else ""], 18, TemaPixel.ACCENT))
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for t in [["man", "Società"], ["str", "Strutture"], ["stf", "Staff"], ["hon", "Bacheca"]]:
		var b: Button = TemaPixel.pulsante(t[1], "acceso" if scheda == t[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			scheda = t[0]
			_mostra())
		tabs.add_child(b)
	corpo.add_child(tabs)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	match scheda:
		"man":
			_societa(col, sv)
		"str":
			col.add_child(TemaPixel.etichetta("Strutture", 22, TemaPixel.INK))
			for k in Economia.FAC:
				col.add_child(_struttura(sv, k))
			var man: int = Economia.fac_upkeep(sv)
			if man > 0:
				col.add_child(TemaPixel.etichetta("Manutenzione %d %s a partita." % [man, "credito" if man == 1 else "crediti"], 15, TemaPixel.MUTE))
			_bilancio(col, sv)
		"stf":
			col.add_child(TemaPixel.etichetta("Staff tecnico", 22, TemaPixel.INK))
			for k in Staff.STAFF_ORDINE:
				col.add_child(_ruolo(sv, k))
		"hon":
			var sub: HBoxContainer = HBoxContainer.new()
			sub.add_theme_constant_override("separation", 6)
			for t in [["hon", "Stagioni"], ["ach", "Traguardi"], ["rec", "Record"]]:
				var b2: Button = TemaPixel.pulsante(t[1], "acceso" if sotto == t[0] else "sec")
				b2.pressed.connect(func() -> void:
					sotto = t[0]
					_mostra())
				sub.add_child(b2)
			col.add_child(sub)
			match sotto:
				"hon":
					col.add_child(BachecaCarriera.trofei(sv))
					col.add_child(BachecaCarriera.albo(sv))
					col.add_child(BachecaCarriera.stagioni(sv))
				"ach":
					col.add_child(BachecaCarriera.traguardi(sv))
				_:
					col.add_child(BachecaCarriera.record(sv))


func _struttura(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var lv: int = sv.fac_lv(k)
	t.add_child(TemaPixel.etichetta("%s · livello %d/%d" % [Economia.FAC[k][0], lv, Economia.FAC_MAX], 19, TemaPixel.INK))
	var d: Label = TemaPixel.etichetta(str(Economia.FAC[k][1]), 15, TemaPixel.MUTE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(d)
	var costo: int = Economia.fac_cost(sv, k)
	var b: Button = TemaPixel.pulsante("Migliora · %d" % costo if costo > 0 else "Al massimo", "go" if costo > 0 else "sec")
	b.disabled = costo == 0 or sv.cash < costo
	b.pressed.connect(func() -> void:
		if Economia.buy_fac(sv, k):
			_nota = "%s al livello %d." % [Economia.FAC[k][0], sv.fac_lv(k)]
			CarrieraApp.salva()
		_mostra())
	r.add_child(b)
	return p


func _ruolo(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var s: Variant = Staff.person(sv, k)
	t.add_child(TemaPixel.etichetta(str(Staff.STAFF[k]["n"]), 19, TemaPixel.INK))
	if s != null and sv.staff_lv(k) >= 1:
		var tr: String = ", " + str(Staff.STAFF_TR[s["tr"]]["n"]).to_lower() if str(s.get("tr", "")) != "" else ""
		t.add_child(TemaPixel.etichetta("%s · livello %d · %d anni%s · stipendio %d a stagione" % [s["n"], sv.staff_lv(k), int(s["a"]), tr, Staff.annual(sv, k)], 15, TemaPixel.MUTE))
	else:
		var d: Label = TemaPixel.etichetta("Vacante · " + str(Staff.STAFF[k]["d"]), 15, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_child(d)
	var b: Button = TemaPixel.pulsante("Cambia" if s != null else "Assumi", "sec" if s != null else "go")
	b.pressed.connect(func() -> void: _candidati(sv, k))
	r.add_child(b)
	return p


func _candidati(sv: StatoCarriera, k: String) -> void:
	var col: VBoxContainer = finestra("%s: candidati" % Staff.STAFF[k]["n"], "Uno per livello: più è alto, più rende e più costa (stipendio a stagione e firma).", 640.0)
	var lista: Array = Staff.cands(sv, k)
	for i in lista.size():
		var c: Dictionary = lista[i]
		var costo: int = Staff.hire_cost(sv, k, int(c["lv"]))
		var tr: String = " · " + str(Staff.STAFF_TR[c["tr"]]["n"]) if str(c.get("tr", "")) != "" else ""
		var b: Button = TemaPixel.pulsante("%s · livello %d · %d anni%s\n firma %d, stipendio %d a stagione" % [c["n"], int(c["lv"]), int(c["a"]), tr, costo, Staff.annual(sv, k, int(c["lv"]))], "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = sv.cash < costo
		b.pressed.connect(func() -> void:
			_nota = Staff.hire(sv, k, i)
			CarrieraApp.salva()
			chiudi_finestra()
			_mostra())
		col.add_child(b)
	var r: HBoxContainer = HBoxContainer.new()
	var nuovi: Button = TemaPixel.pulsante("Altri candidati · %d" % Staff.STAFF_RENEW, "sec")
	nuovi.disabled = sv.cash < Staff.STAFF_RENEW
	nuovi.pressed.connect(func() -> void:
		Staff.renew(sv, k)
		CarrieraApp.salva()
		_candidati(sv, k))
	r.add_child(nuovi)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(chiudi_finestra)
	r.add_child(chiudi)
	col.add_child(r)


func _testo(col: VBoxContainer, t: String, colore: Color = TemaPixel.INK, dim: int = 16) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	return l


## La scheda «Societa'»: stadio, sponsor e obiettivo, sfida della dirigenza, conti delle partite, avviso del rosso e obiettivi dei giocatori.
func _societa(col: VBoxContainer, sv: StatoCarriera) -> void:
	var ctx: ContestoCarriera = CarrieraApp.ctx
	col.add_child(TemaPixel.etichetta("Società", 22, TemaPixel.INK))
	_testo(col, "Stadio: %d posti · viaggio in trasferta: %d crediti. In casa incassi i biglietti (tifosi, posta in gioco e forma decidono quanti ne riempi); lo sponsor paga durante il campionato; la lega premia ogni vittoria." % [EconomiaPartita.stad_cap(sv, ctx), EconomiaPartita.travel_cost(sv, ctx)], TemaPixel.MUTE, 15)
	# sponsor e obiettivo (PWA: sponsorCardHTML)
	col.add_child(TemaPixel.etichetta("Sponsor e obiettivo", 20, TemaPixel.ACCENT))
	var sp: Variant = sv.d.get("sp")
	var ob: Variant = sv.d.get("obj")
	if sp is Dictionary and sp.get("k"):
		_testo(col, "%s · bonus: %d %s a partita di campionato" % [Sponsor.sp_txt(sv), int(sp["fix"]), "credito" if int(sp["fix"]) == 1 else "crediti"])
		if ob is Dictionary:
			_testo(col, "Obiettivo del contratto: %s (%d crediti)%s" % [ob["txt"], int(ob["reward"]), (" · Titolo (%d crediti)" % int(ob["titleReward"])) if Js.vero(ob.get("titleReward")) else ""])
	else:
		_testo(col, "Sponsor da scegliere.")
		if sp is Dictionary and sp.get("off") is Array and sv.d.get("evt") == null:
			var b: Button = TemaPixel.pulsante("Scegli lo sponsor", "go")
			b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn"))
			col.add_child(b)
	var chal: Variant = sv.d.get("chal")
	if chal is Dictionary:
		col.add_child(TemaPixel.etichetta("Sfida della dirigenza", 20, TemaPixel.ACCENT))
		_testo(col, Dinamica.chal_txt(sv))
		_testo(col, ("Riuscita: premio incassato." if Js.vero(chal.get("won")) else "Non riuscita in questa stagione.") if Js.vero(chal.get("done")) else "Facoltativa: %d crediti e reputazione se riesce, niente se non riesce." % int(chal.get("reward", 0)), TemaPixel.MUTE, 14)
	# conti delle partite (PWA: ledgerHTML)
	col.add_child(TemaPixel.etichetta("Conti delle partite", 20, TemaPixel.ACCENT))
	var fin: Array = (sv.d.get("fin", []) as Array).slice(0, 8)
	if fin.is_empty():
		_testo(col, "Dopo la prima partita qui compaiono i conti di ogni giornata.", TemaPixel.MUTE, 15)
	else:
		var tot: int = 0
		var vt: Dictionary = {"H": "casa", "A": "trasf.", "N": "neutro"}
		for x in fin:
			tot += int(x["n"])
			var r: HBoxContainer = HBoxContainer.new()
			var l: Label = TemaPixel.etichetta("%s · %s (%s)" % [Traduttore.sigla("V" if Js.vero(x.get("w")) else "S"), x["o"], vt.get(x.get("v"), "")], 15, TemaPixel.INK)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(l)
			r.add_child(TemaPixel.etichetta("%+d" % int(x["n"]), 15, TemaPixel.GOOD if int(x["n"]) >= 0 else TemaPixel.BAD))
			col.add_child(r)
		var rt: HBoxContainer = HBoxContainer.new()
		var lt: Label = TemaPixel.etichetta("Ultime %d" % fin.size(), 15, TemaPixel.MUTE)
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.add_child(lt)
		rt.add_child(TemaPixel.etichetta("%+d" % tot, 16, TemaPixel.GOOD if tot >= 0 else TemaPixel.BAD))
		col.add_child(rt)
	# avviso del rosso (PWA: redNoteHTML)
	if sv.cash < 0:
		var n: int = int((sv.d.get("red", {}) as Dictionary).get("n", 0)) if sv.d.get("red") is Dictionary else 0
		var resta: int = maxi(0, EconomiaPartita.red_limit(sv) - n)
		var tempo: String = "La dirigenza può intervenire alla prossima verifica." if resta == 0 else ("Resta una partita prima dell’esonero." if resta == 1 else "Restano %d partite prima dell’esonero." % resta)
		_testo(col, "Saldo in rosso di %d crediti. %s Per rientrare puoi cedere dalla rosa o incassare con le prossime partite." % [absi(sv.cash), tempo], TemaPixel.BAD)
		var rosa: Button = TemaPixel.pulsante("Apri la rosa", "sec")
		rosa.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_rosa.tscn"))
		col.add_child(rosa)
	# obiettivi dei giocatori (PWA: goalsHTML)
	col.add_child(TemaPixel.etichetta("Obiettivi dei giocatori", 20, TemaPixel.ACCENT))
	var con_obiettivo: Array = sv.squad.filter(func(p: Dictionary) -> bool: return p.get("goal") is Dictionary and int(p["goal"].get("s", -1)) == sv.season)
	if con_obiettivo.is_empty():
		_testo(col, "Nessun obiettivo in questa stagione.", TemaPixel.MUTE, 15)
	for p in con_obiettivo:
		var g: Dictionary = p["goal"]
		var ok_: bool = ProgressioneClub.goal_ok(p)
		var stato: String = ("OK" if ok_ else "NO") if Js.vero(g.get("done")) else "%d/%d" % [int(Js.arrotonda(ProgressioneClub.goal_cur(p, g["id"]))), int(g["tgt"])]
		_testo(col, "%s  %s: %s%s" % [stato, Notizie.pname(p), ProgressioneClub.goal_txt(g), (" · deluso %d %s" % [int(p["sad"]), "volta" if int(p["sad"]) == 1 else "volte"]) if int(p.get("sad", 0)) > 0 else ""], (TemaPixel.GOOD if ok_ else TemaPixel.BAD) if Js.vero(g.get("done")) else TemaPixel.INK, 15)


## PWA: budgetHTML(). Che cosa succede ai conti da qui alla fine del campionato.
func _bilancio(col: VBoxContainer, sv: StatoCarriera) -> void:
	col.add_child(TemaPixel.etichetta("Bilancio previsionale", 20, TemaPixel.ACCENT))
	var f: Dictionary = Bilancio.budget_forecast(sv, CarrieraApp.ctx)
	if int(f["left"]) == 0:
		_testo(col, "Si calcola durante il campionato." if sv.event == "eu" else ("Stagione regolare conclusa: restano i Play-in e i Nationals." if (Mondo.is_us(sv) and not Js.vero(sv.d.get("done"))) else ("Gironi conclusi: restano le fasi finali." if (Mondo.is_ln(sv) and not Js.vero(sv.d.get("done"))) else "Campionato concluso: i conti ripartono con la nuova stagione.")), TemaPixel.MUTE, 15)
		return
	_testo(col, "Da qui alla fine del campionato: %d %s, con circa il %d%% di vittorie attese." % [int(f["left"]), "partita" if int(f["left"]) == 1 else "partite", int(Js.arrotonda(float(f["winP"]) * 100.0))], TemaPixel.MUTE, 15)
	var righe: Array = [["Saldo", float(f["now"])], ["Biglietti attesi", float(f["gate"])], ["Affitti dell’impianto", float(f["rent"])] if float(f["rent"]) != 0.0 else null, ["Sponsor", float(f["spon"])], ["Premi vittoria attesi", float(f["wb"])], ["Trasferte", -float(f["trv"])],
			["Stipendi giocatori", -float(f["wage"])], ["Manutenzione", -float(f["up"])] if float(f["up"]) != 0.0 else null, ["Stipendi staff", -float(f["stf"])], ["Saldo all’ultima giornata", float(f["end"])], ["Premio di classifica (da %d°)" % int(f["rank"]), float(f["prize"])],
			["Bonus dello sponsor" + ("" if float(f["obj"]) != 0.0 else " (oggi mancato)"), float(f["obj"])], ["Dopo i premi", float(f["after"])]]
	for x in righe:
		if x == null:
			continue
		var r: HBoxContainer = HBoxContainer.new()
		var l: Label = TemaPixel.etichetta(str(x[0]), 15, TemaPixel.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		r.add_child(TemaPixel.etichetta("%d" % int(Js.arrotonda(x[1])), 15, TemaPixel.GOOD if float(x[1]) >= 0 else TemaPixel.BAD))
		col.add_child(r)
	if float(f["end"]) < 0:
		_testo(col, "Attenzione: a questo ritmo finisci in rosso prima dei premi (niente acquisti e morale in calo). È una stima: cambia con i risultati, gli acquisti e le strutture.", TemaPixel.BAD, 14)
