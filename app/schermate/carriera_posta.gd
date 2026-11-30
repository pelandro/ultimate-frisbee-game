class_name SchermataCarrieraPosta
extends GuscioSchermata
## La Posta e le notizie della carriera (PWA: «alerts», 05-avvisi-opzioni-guida-pausa.js): quello che chiede una decisione (rinuncia al ritiro, offerte di altri club, giocatori scontenti) e gli avvisi
## della squadra, raggruppati per giornata, comprese le offerte di lavoro e gli scambi con le altre leghe. Provvisoria (tappa M6).

static var apri_su: String = ""   # la scheda da mostrare al prossimo arrivo ("notizie"): vale una volta sola

var _scheda: String = "posta"


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	ContestoTesti.dichiara(self, CarrieraApp.attiva() and Mondo.donne_ora(CarrieraApp.sv))
	costruisci("Posta", "res://app/schermate/carriera_home.tscn")
	if apri_su != "":
		_scheda = apri_su
		apri_su = ""
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 6)
	for s in [["posta", "Posta · %d" % Posta.posta_unread(sv)], ["notizie", "Notizie"]]:
		var b: Button = TemaPixel.pulsante(s[1], "acceso" if _scheda == s[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_scheda = s[0]
			_mostra())
		tab.add_child(b)
	corpo.add_child(tab)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	var lista: Array = (sv.d.get("alerts", []) as Array).filter(func(a: Dictionary) -> bool: return Posta.al_posta(a) == (_scheda == "posta"))
	if lista.is_empty():
		col.add_child(TemaPixel.etichetta("Niente di nuovo." if _scheda == "posta" else "Nessuna notizia.", 18, TemaPixel.MUTE))
	for g in Posta.al_groups(lista):
		col.add_child(_gruppo(sv, g))
	for a in lista:
		a["seen"] = 1   # aperta la Posta, i messaggi sono letti
	CarrieraApp.salva()


func _gruppo(sv: StatoCarriera, g: Array) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	var v: VBoxContainer = VBoxContainer.new()
	p.add_child(v)
	var a0: Dictionary = g[0]
	var nuovo: bool = not Js.vero(a0.get("seen"))
	var t: Label = TemaPixel.etichetta("%s%s" % [Posta.al_group_title(sv, g), "" if g.size() > 1 else ""], 17, TemaPixel.ACCENT if nuovo else TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(TemaPixel.etichetta("Stagione %d, giornata %d" % [int(a0["s"]), int(a0["r"])], 14, TemaPixel.MUTE))
	if g.size() == 1:
		var testo: Label = TemaPixel.etichetta(str(a0["txt"]), 15, TemaPixel.MUTE)
		testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(testo)
		if Js.vero(a0.get("res")):
			var r: Label = TemaPixel.etichetta(str(a0["res"]), 15, TemaPixel.GOOD)
			r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(r)
		if Posta.al_open(sv, a0):
			v.add_child(_decisione(sv, a0))
	return p


## PWA: i gestori dei pulsanti degli avvisi con una decisione (stay, offer, unhappy).
func _decisione(sv: StatoCarriera, a: Dictionary) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var i: int = RosaLinee.by_full(sv, str(a["full"])) if Js.vero(a.get("full")) else -1
	var azioni: Array = []
	match str(a["act"]):
		"stay":
			if i >= 0:
				azioni = [["Convinci a restare · %d" % VitaGiocatori.stay_cost(sv.squad[i]), "go", "stay"], ["Lascia andare", "sec", "no"]]
		"offer":
			azioni = [["Accetta", "go", "yes"], ["Rifiuta", "sec", "no"]]
		"unhappy":
			azioni = [["Promettigli spazio", "go", "prom"], ["Cedilo", "sec", "sell"]]
		"job":
			var j: Variant = sv.d.get("job")
			if j is Dictionary:
				azioni = [["Accetta: vai a %s" % j["club"], "go", "job_si"], ["Resta qui", "sec", "job_no"]]
		"trade":
			if sv.d.get("trade") is Dictionary:
				azioni = [["Accetta lo scambio", "go", "trade_si"], ["Rifiuta", "sec", "trade_no"]]
	for x in azioni:
		var b: Button = TemaPixel.pulsante(x[0], x[1])
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void: _rispondi(sv, a, i, x[2]))
		r.add_child(b)
	return r


func _rispondi(sv: StatoCarriera, a: Dictionary, i: int, d: String) -> void:
	var ctx: ContestoCarriera = CarrieraApp.ctx
	if d == "stay":
		var res: Dictionary = VitaGiocatori.ret_persuade(sv, ctx, sv.squad[i])
		a["res"] = res["txt"]
		if not res.get("again", false):
			a["done"] = 1
	elif d.begins_with("job_") or d.begins_with("trade_"):
		var r: Dictionary = LegaIncrociata.answer(sv, ctx, "job" if d.begins_with("job_") else "trade", d.ends_with("_si"))
		a["res"] = r["msg"]
		a["done"] = 1
		if r["sv"] != sv:   # cambio di lega: la carriera continua con il club nuovo
			CarrieraApp.sostituisci(r["sv"])
			get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
			return
	elif d == "yes" or d == "no":
		a["res"] = VitaGiocatori.offer_answer(sv, ctx, d == "yes")
		a["done"] = 1
	elif d == "prom" or d == "sell":
		a["res"] = VitaGiocatori.unhappy_answer(sv, sv.squad[i], d == "sell")
		a["done"] = 1
	else:
		a["res"] = "Va bene: ha deciso lui."
		a["done"] = 1
	CarrieraApp.salva()
	_mostra()
