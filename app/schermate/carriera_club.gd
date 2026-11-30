class_name SchermataCarrieraClub
extends GuscioCarriera
## Il club (PWA: schermata «club», renderClub in 50-schermate/04-club.js e 13-staff.js e 23-conti-club.js): quattro schede. Societa' (stadio, sponsor e obiettivo, sfida della dirigenza, conti delle ultime partite,
## avviso del rosso, obiettivi dei giocatori, bilancio previsionale), Strutture (Centro sportivo, Vivaio, Tribune), Staff (preparatore, fisioterapista, analista con i candidati) e Bacheca (trofei, albo d'oro,
## stagioni, traguardi, record e Hall of Fame: `BachecaCarriera`). Provvisoria (tappa M6): mancano i volti.

static var scheda: String = "man"   # man, str, stf, hon
static var sotto: String = "hon"   # nella Bacheca: hon (stagioni), ach (traguardi), rec (record)
static var spiegazioni: Dictionary = {}   # PWA: clInfo. Quali tasti «i» sono aperti
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Club", "res://app/schermate/carriera_home.tscn")
	aiuto("Strutture")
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
			_titolo_con_info(col, "Staff tecnico", "stf", ["Il contratto resta attivo finché lo rescindi o cambi persona. Paghi gli stipendi durante il campionato."])
			for k in Staff.STAFF_ORDINE:
				col.add_child(_ruolo(sv, k))
			col.add_child(_riga("Stipendi dello staff", "%d crediti a stagione" % Staff.season_wage(sv)))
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


## Un titolo di sezione col tasto «i»: le spiegazioni lunghe stanno dietro, per non riempire la schermata (PWA: inf).
func _titolo_con_info(col: VBoxContainer, titolo: String, chiave: String, testi: Array) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.add_child(TemaPixel.etichetta(titolo, 22, TemaPixel.INK))
	var i: Button = TemaPixel.pulsante("i", "acceso" if spiegazioni.has(chiave) else "sec")
	i.name = "info_" + chiave
	i.custom_minimum_size = Vector2(44, 0)
	i.pressed.connect(func() -> void:
		if not spiegazioni.erase(chiave):
			spiegazioni[chiave] = true
		_mostra())
	r.add_child(i)
	col.add_child(r)
	if spiegazioni.has(chiave):
		for t in testi:
			_testo(col, str(t), TemaPixel.MUTE, 14)


## PWA: la card «Societa'» di renderClub: il saldo e le barre di tifosi, reputazione, morale (con l'umore dello spogliatoio) e affiatamento.
func _stato_club(col: VBoxContainer, sv: StatoCarriera) -> void:
	var ctx: ContestoCarriera = CarrieraApp.ctx
	var manutenzione: int = Economia.fac_upkeep(sv)
	_titolo_con_info(col, "Società", "soc", [
			"Entrate",
			"In casa incassi i biglietti: lo stadio ha %d posti e i tifosi, la posta in gioco e la forma decidono quanti ne riempi." % EconomiaPartita.stad_cap(sv, ctx),
			"In trasferta niente biglietti e %d di viaggio; in campo neutro (tornei, finali) i biglietti si dividono a metà." % EconomiaPartita.travel_cost(sv, ctx),
			"Lo sponsor paga durante il campionato. La lega premia ogni vittoria, di più nelle partite importanti.",
			"Uscite",
			"Gli stipendi costano %d a partita%s." % [Economia.wage_bill(sv), ", la manutenzione delle strutture %d" % manutenzione if manutenzione > 0 else ""],
			"La reputazione decide chi accetta di venire; morale e affiatamento spostano un poco la forma dei tuoi in partita."])
	_testo(col, "Saldo: %d" % sv.cash, TemaPixel.BAD if sv.cash < 0 else TemaPixel.ACCENT, 18)
	var tifosi: float = Tifosi.fans_of(sv)
	col.add_child(_valore("Tifosi", tifosi, Color("#ff9a3a"), "%d%%" % int(Js.arrotonda(tifosi))))
	col.add_child(_valore("Reputazione", float(sv.rep), Color("#ffd23f"), "%d" % int(Js.arrotonda(float(sv.rep)))))
	col.add_child(_valore("Morale", float(sv.mor), Color("#4fe58f"), str(Tifosi.MOOD_TXT[Tifosi.team_mood_key(sv)])))
	col.add_child(_valore("Affiatamento", float(sv.chem), Color("#5ac8ff"), "%d" % int(Js.arrotonda(float(sv.chem)))))


## PWA: statBar(l,v,c,u). Nome, barra colorata e valore.
func _valore(nome: String, quanto: float, colore: Color, scritta: String) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	var l: Label = TemaPixel.etichetta(nome, 15, TemaPixel.INK)
	l.custom_minimum_size = Vector2(170, 0)
	r.add_child(l)
	var b: ProgressBar = ProgressBar.new()
	b.show_percentage = false
	b.value = Js.arrotonda(quanto)
	b.custom_minimum_size = Vector2(80, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pieno: StyleBoxFlat = StyleBoxFlat.new()
	pieno.bg_color = colore
	b.add_theme_stylebox_override("fill", pieno)
	r.add_child(b)
	var v: Label = TemaPixel.etichetta(scritta, 15, TemaPixel.INK)
	v.custom_minimum_size = Vector2(110, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(v)
	return r


func _struttura(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var lv: int = sv.fac_lv(k)
	var nome: HBoxContainer = HBoxContainer.new()
	nome.add_theme_constant_override("separation", 12)
	nome.add_child(TemaPixel.etichetta(str(Economia.FAC[k][0]), 19, TemaPixel.INK))
	nome.add_child(TemaPixel.etichetta("livello %d/%d" % [lv, Economia.FAC_MAX], 17, TemaPixel.MUTE))
	t.add_child(nome)
	_testo(t, str(Economia.FAC[k][1]) + ".", TemaPixel.MUTE, 15)
	if k == "stad":
		_testo(t, "%d posti" % EconomiaPartita.stad_cap(sv, CarrieraApp.ctx), TemaPixel.INK, 15)
	var costo: int = Economia.fac_cost(sv, k)
	var b: Button = TemaPixel.pulsante("Migliora · %d" % costo if costo > 0 else "Al massimo", "go" if costo > 0 else "sec")
	b.name = "migliora_" + str(k)
	b.disabled = costo == 0 or sv.cash < costo
	b.pressed.connect(func() -> void: _chiedi_miglioria(sv, k))
	r.add_child(b)
	return p


## PWA: la conferma di una struttura (data-fac): livello, costo, saldo dopo e che cosa cambia.
func _chiedi_miglioria(sv: StatoCarriera, k: String) -> void:
	var costo: int = Economia.fac_cost(sv, k)
	if costo <= 0 or sv.cash < costo:
		_mostra()
		return
	var lv: int = sv.fac_lv(k)
	var righe: Array = [_riga("Livello", "%d → %d" % [lv, lv + 1]), _riga("Costo", "%d crediti" % costo), _riga("Saldo dopo", str(sv.cash - costo), TemaPixel.BAD if sv.cash - costo < 30 else TemaPixel.INK)]
	if k == "stad":
		righe.append(_riga("Posti", "%d → %d" % [EconomiaPartita.stad_cap(sv, CarrieraApp.ctx), EconomiaPartita.stad_cap(sv, CarrieraApp.ctx, lv + 1)]))
	elif Economia.fac_upkeep(sv, str(k)) != Economia.fac_upkeep(sv):
		righe.append(_riga("Manutenzione a partita", "%d → %d" % [Economia.fac_upkeep(sv), Economia.fac_upkeep(sv, str(k))]))
	conferma("Migliorare %s?" % Economia.FAC[k][0], str(Economia.FAC[k][1]) + ".", "Migliora per %d" % costo, false, func() -> void:
		if Economia.buy_fac(sv, k):
			_nota = "%s al livello %d." % [Economia.FAC[k][0], sv.fac_lv(k)]
			CarrieraApp.salva()
		_mostra(), righe)


func _ruolo(sv: StatoCarriera, k: String) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var s: Variant = Staff.person(sv, k)
	var lv: int = sv.staff_lv(k)
	var occupato: bool = s != null and lv >= 1
	t.add_child(TemaPixel.etichetta(str(Staff.STAFF[k]["n"]), 19, TemaPixel.INK))
	if occupato:
		_testo(t, str(s["n"]), TemaPixel.INK, 16)
		_testo(t, "livello %d · %d anni" % [lv, int(s["a"])], TemaPixel.INK, 15)
		t.add_child(_riga(str(Staff.STAFF[k]["steps"][lv - 1]), "%d crediti a stagione" % Staff.annual(sv, k), TemaPixel.MUTE))
		if Staff.vecchio_stipendio(sv, k) != 0:
			_testo(t, "Il vecchio stipendio vale fino a fine stagione.", TemaPixel.MUTE, 14)
		var tr: String = str(s.get("tr", ""))
		if tr != "":
			t.add_child(_riga("Specialità", str(Staff.STAFF_TR[tr]["n"]), TemaPixel.ACCENT))
			_testo(t, str(Staff.STAFF_TR[tr]["d"]), TemaPixel.ACCENT, 14)
	else:
		_testo(t, "Posto vacante", TemaPixel.MUTE, 15)
		_testo(t, str(Staff.STAFF[k]["d"]), TemaPixel.MUTE, 15)
	var bottoni: VBoxContainer = VBoxContainer.new()
	bottoni.add_theme_constant_override("separation", 4)
	r.add_child(bottoni)
	var b: Button = TemaPixel.pulsante("Cambia" if occupato else "Assumi", "sec" if occupato else "go")
	b.pressed.connect(func() -> void: _candidati(sv, k))
	bottoni.add_child(b)
	if occupato:
		var via: Button = TemaPixel.pulsante("Rescindi", "sec")
		via.pressed.connect(func() -> void: _chiedi_rescissione(sv, k))
		bottoni.add_child(via)
	return p


## Una riga di tabella: la voce a sinistra, il valore a destra.
func _riga(voce: String, valore: String, colore: Color = TemaPixel.INK) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	var a: Label = TemaPixel.etichetta(voce, 15, colore)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(a)
	r.add_child(TemaPixel.etichetta(valore, 15, colore))
	return r


## Le righe di un preventivo (PWA: staffQuoteHTML).
func _preventivo(sv: StatoCarriera, k: String, level: int, cost: int) -> Array:
	return Bilancio.staff_quote(sv, CarrieraApp.ctx, k, level, cost).map(func(x: Array) -> HBoxContainer: return _riga(str(x[0]), "%d crediti" % int(x[1]), TemaPixel.BAD if int(x[1]) < 0 else TemaPixel.INK))


func _chiedi_rescissione(sv: StatoCarriera, k: String) -> void:
	var s: Variant = Staff.person(sv, k)
	if s == null:
		return
	conferma("Rescindere il contratto?", "%s lascia il club. Il ruolo di %s resta vacante." % [s["n"], str(Staff.STAFF[k]["n"]).to_lower()], "Rescindi", true, func() -> void:
		if Staff.leave(sv, k):
			CarrieraApp.salva()
		_mostra(), _preventivo(sv, k, 0, 0))


func _candidati(sv: StatoCarriera, k: String) -> void:
	var vecchio: Variant = Staff.person(sv, k)
	var col: VBoxContainer = finestra("Assumi: %s" % Staff.STAFF[k]["n"], "", 640.0)
	if vecchio != null and sv.staff_lv(k) >= 1:
		_testo(col, "Chi assumi prende il posto di %s." % vecchio["n"], TemaPixel.MUTE, 15)
	_testo(col, str(Staff.STAFF[k]["d"]), TemaPixel.MUTE, 15)
	_testo(col, "Saldo: %d." % sv.cash, TemaPixel.MUTE, 15)
	var lista: Array = Staff.cands(sv, k)
	var schede: HBoxContainer = HBoxContainer.new()
	schede.add_theme_constant_override("separation", 8)
	col.add_child(schede)
	for i in lista.size():
		schede.add_child(_candidato(sv, k, i, lista[i]))
	var r: HBoxContainer = HBoxContainer.new()
	var nuovi: Button = TemaPixel.pulsante("Altri candidati · %d" % Staff.STAFF_RENEW, "sec")
	nuovi.disabled = sv.cash < Staff.STAFF_RENEW
	nuovi.pressed.connect(func() -> void:
		Staff.renew(sv, k)
		CarrieraApp.salva()
		_candidati(sv, k))
	r.add_child(nuovi)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	r.add_child(chiudi)
	col.add_child(r)


## La scheda di un candidato (PWA: renderHire): nome, eta', livello e che cosa fa, specialita', stipendio e «Assumi · firma».
func _candidato(sv: StatoCarriera, k: String, i: int, c: Dictionary) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var lv: int = int(c["lv"])
	var costo: int = Staff.hire_cost(sv, k, lv)
	_testo(v, str(c["n"]), TemaPixel.INK, 16)
	_testo(v, "livello %d · %d anni" % [lv, int(c["a"])], TemaPixel.INK, 14)
	_testo(v, str(Staff.STAFF[k]["steps"][lv - 1]), TemaPixel.MUTE, 14)
	var tr: String = str(c.get("tr", ""))
	if tr != "":
		_testo(v, str(Staff.STAFF_TR[tr]["n"]), TemaPixel.ACCENT, 14)
		_testo(v, str(Staff.STAFF_TR[tr]["d"]), TemaPixel.ACCENT, 13)
	_testo(v, "%d crediti a stagione" % Staff.annual(sv, k, lv), TemaPixel.MUTE, 14)
	var spazio: Control = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spazio)
	var b: Button = TemaPixel.pulsante("Assumi · %d" % costo, "go")
	b.name = "assumi_%d" % i
	b.disabled = sv.cash < costo
	b.pressed.connect(func() -> void: _chiedi_assunzione(sv, k, i))
	v.add_child(b)
	return p


## PWA: la conferma di un'assunzione (hireList): che cosa fa il livello e quanto resta in cassa. «Annulla» torna ai candidati.
func _chiedi_assunzione(sv: StatoCarriera, k: String, i: int) -> void:
	var c: Dictionary = Staff.cands(sv, k)[i]
	var lv: int = int(c["lv"])
	var costo: int = Staff.hire_cost(sv, k, lv)
	var righe: Array = [_riga("Livello %d" % lv, str(Staff.STAFF[k]["steps"][lv - 1]), TemaPixel.ACCENT)]
	righe.append_array(_preventivo(sv, k, lv, costo))
	if sv.staff_lv(k) > 0:
		righe.append(TemaPixel.etichetta("Chi ricopre ora il ruolo lascia il posto.", 15, TemaPixel.MUTE))
	conferma("Assumere %s?" % c["n"], "", "Assumi per %d" % costo, false, func() -> void:
		_nota = Staff.hire(sv, k, i)
		CarrieraApp.salva()
		_mostra(), righe)


func _testo(col: VBoxContainer, t: String, colore: Color = TemaPixel.INK, dim: int = 16) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	return l


## La scheda «Societa'»: stadio, sponsor e obiettivo, sfida della dirigenza, conti delle partite, avviso del rosso e obiettivi dei giocatori.
func _societa(col: VBoxContainer, sv: StatoCarriera) -> void:
	_stato_club(col, sv)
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
