class_name SchermataCarrieraAllenamento
extends GuscioCarriera
## Gli allenamenti della carriera (PWA: schermata «train», renderTrain in 50-schermate/02-allenamenti.js): una seduta per tutta la squadra e fino a tre lavori individuali per giornata,
## con anteprima di crescita, condizione e rischio prima di avviare, intensita' e programma automatico. Provvisoria (tappa M6).

const SOTTO: Dictionary = {"tec": "Lancio, Buco, Sparo, Presa", "atl": "Velocità, Scatto, Agilità, Salto, Resistenza", "dif": "Difesa, Tuffo", "tat": "Visione; di squadra anche affiatamento", "rec": "Ridà condizione, nessuna crescita"}

var _modo: String = "squadra"
var _scelta: String = ""
var _selezionati: Array = []
var _esiti: Array = []
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "train"
	costruisci("Allena")
	aiuto("Allenamenti")
	var sv: StatoCarriera = CarrieraApp.sv
	_modo = "squadra" if (AllenamentiCarriera.train_open(sv) and not sv.d.get("tTeam", false)) or _restanti(sv) == 0 else "individuali"
	_mostra()
	fumetto.call_deferred("train")


func _restanti(sv: StatoCarriera) -> int:
	return 3 - sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))).size()


func _opzione(id: String) -> Dictionary:
	for c in AllenamentiCarriera.TR_OPTS:
		if c["id"] == id:
			return c
	return {}


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var ctx: ContestoCarriera = CarrieraApp.ctx
	var aperto: bool = AllenamentiCarriera.train_open(sv)
	var left: int = _restanti(sv)
	var testa: HFlowContainer = HFlowContainer.new()   # accanto alla colonna, con le parole lunghe va a capo
	testa.add_theme_constant_override("h_separation", 6)
	var tt: Button = TemaPixel.pulsante("Squadra · %s" % ("bloccata" if not aperto else ("fatta" if sv.d.get("tTeam", false) else "da fare")), "acceso" if _modo == "squadra" else "sec")
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.pressed.connect(func() -> void:
		_modo = "squadra"
		_scelta = ""
		_selezionati.clear()
		_mostra())
	testa.add_child(tt)
	var ti: Button = TemaPixel.pulsante("Individuali · %d/3" % (3 - left), "acceso" if _modo == "individuali" else "sec")
	ti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ti.pressed.connect(func() -> void:
		_modo = "individuali"
		_scelta = ""
		_mostra())
	testa.add_child(ti)
	for k in AllenamentiCarriera.TR_INT.size():
		var bi: Button = TemaPixel.pulsante(str(AllenamentiCarriera.TR_INT[k]["n"]), "acceso" if int(sv.d.get("tInt", 1)) == k else "sec")
		bi.pressed.connect(func() -> void:
			sv.d["tInt"] = k
			CarrieraApp.salva()
			_mostra())
		testa.add_child(bi)
	corpo.add_child(testa)
	if not aperto:
		corpo.add_child(TemaPixel.etichetta("Bloccati in questa difficoltà: la prossima sessione è tra %d %s." % [AllenamentiCarriera.train_wait(sv), "partite" if AllenamentiCarriera.train_wait(sv) > 1 else "partita"], 17, TemaPixel.MUTE))
	if _nota != "":
		var n: Label = TemaPixel.etichetta(_nota, 16, TemaPixel.ACCENT)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(n)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	corpo.add_child(riga)
	if _modo == "individuali":
		riga.add_child(_elenco(sv, aperto, left))
	riga.add_child(_indirizzi(sv, ctx, aperto, left))
	if not _esiti.is_empty():
		corpo.add_child(_riepilogo())
	var prog: Dictionary = AllenamentiCarriera.prog_of(sv)
	var pb: Button = TemaPixel.pulsante("Programma automatico: %s" % ("acceso" if prog["on"] else "spento"), "acceso" if prog["on"] else "sec")
	pb.pressed.connect(func() -> void:
		prog["on"] = not prog["on"]
		_esiti.clear()
		if prog["on"]:
			_nota = AllenamentiCarriera.auto_train(sv, ctx)
		CarrieraApp.salva()
		_mostra())
	corpo.add_child(pb)


func _elenco(sv: StatoCarriera, aperto: bool, left: int) -> Control:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 3)
	scorri.add_child(lista)
	var ordine: Array = Js.ordina_stabile(range(sv.squad.size()), func(a: int, b: int) -> float: return Overall.ovr_x(sv.squad[b]) - Overall.ovr_x(sv.squad[a]))
	for i in ordine:
		var p: Dictionary = sv.squad[i]
		var bloccato: bool = Js.vero(p.get("tr")) or not aperto
		var dentro: bool = _selezionati.has(i)
		var b: Button = TemaPixel.pulsante("%s · %d anni · forza %d · cond %d%%%s" % [str(p.get("label", p["name"])), int(p["age"]), int(Js.arrotonda(Overall.ovr_x(p))), int(Js.arrotonda(float(p.get("cond", 100)))), " · infortunato" if int(p.get("inj", 0)) > 0 else ""], "acceso" if dentro else "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = bloccato
		b.pressed.connect(func() -> void:
			if dentro:
				_selezionati.erase(i)
			elif _selezionati.size() < left:
				_selezionati.append(i)
			_esiti.clear()
			_nota = ""
			_mostra())
		lista.add_child(b)
	return scorri


func _indirizzi(sv: StatoCarriera, ctx: ContestoCarriera, aperto: bool, left: int) -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	var singolo: bool = _modo == "individuali"
	var possibile: bool = aperto and (not singolo and not sv.d.get("tTeam", false) or singolo and left > 0 and not _selezionati.is_empty())
	for c in AllenamentiCarriera.TR_OPTS:
		var b: Button = TemaPixel.pulsante("%s · %s" % [c["name"], SOTTO[c["id"]]], "acceso" if _scelta == c["id"] else "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not possibile
		b.pressed.connect(func() -> void:
			_scelta = "" if _scelta == c["id"] else c["id"]
			_esiti.clear()
			_mostra())
		col.add_child(b)
	if _scelta != "" and possibile:
		var opt: Dictionary = _opzione(_scelta)
		var lista: Array = _selezionati.map(func(i: int) -> Dictionary: return sv.squad[i]) if singolo else sv.squad
		var f: Dictionary = AllenamentiCarriera.train_forecast(sv, ctx, lista, opt, singolo)
		var txt: String = "Recupero medio: +%d%% di condizione." % int(Js.arrotonda(f["cond"])) if opt["id"] == "rec" else "Crescita attesa: circa %.1f punti in tutto · condizione %d%% · rischio infortuni %d%%." % [f["pts"], int(Js.arrotonda(f["cond"])), int(Js.arrotonda(f["risk"] * 100.0))]
		var l: Label = TemaPixel.etichetta(txt, 15, TemaPixel.MUTE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
		var avvia: Button = TemaPixel.pulsante("Avvia", "go")
		avvia.pressed.connect(func() -> void: _avvia(sv, ctx, opt, singolo))
		col.add_child(avvia)
	return col


## PWA: i due gestori di «Avvia» (squadra e individuali): la seduta su ognuno, poi le linee si sistemano e si salva.
func _avvia(sv: StatoCarriera, ctx: ContestoCarriera, opt: Dictionary, singolo: bool) -> void:
	_esiti.clear()
	_nota = ""
	if singolo:
		for i in _selezionati:
			var p: Dictionary = sv.squad[i]
			if Js.vero(p.get("tr")) or (int(p.get("inj", 0)) > 0 and opt["id"] != "rec"):
				continue
			_esiti.append(AllenamentiCarriera.train_apply(sv, ctx, p, opt, true))
			p["tr"] = true
		if _esiti.is_empty():
			_nota = "Gli infortunati possono fare solo Recupero."
		_selezionati.clear()
	else:
		for p in sv.squad:
			if int(p.get("inj", 0)) == 0 or opt["id"] == "rec":
				_esiti.append(AllenamentiCarriera.train_apply(sv, ctx, p, opt, false))
		sv.d["tTeam"] = true
		if opt["id"] == "tat":
			sv.d["chem"] = clampf(sv.chem + 3.0, 0.0, 100.0)
			_nota = "Affiatamento +3."
		if opt["id"] == "rec":
			sv.d["mor"] = clampf(sv.mor + 2.0, 0.0, 100.0)
			_nota = "Morale +2."
	_scelta = ""
	RosaLinee.fix_lines(sv)
	CarrieraApp.salva()
	_mostra()


func _riepilogo() -> Control:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.custom_minimum_size = Vector2(0, 90)
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(col)
	var riposo: Array = _esiti.filter(func(r: Dictionary) -> bool: return r.has("rest") and r["c"]["id"] == "rec")
	for r in _esiti:
		var nome: String = str(r["p"].get("label", r["p"]["name"]))
		if int(r.get("gain", 0)) > 0 or not (r["changes"] as Array).is_empty():
			col.add_child(TemaPixel.etichetta("%s: %s" % [nome, ", ".join((r["changes"] as Array).map(func(x: Dictionary) -> String: return "%s %d→%d" % [Overall.LBL.get(x["k"], x["k"]), int(x["from"]), int(x["to"])]))], 15, TemaPixel.GOOD))
		if r.has("hurt"):
			col.add_child(TemaPixel.etichetta("%s si è infortunato in allenamento: %d partite di stop." % [nome, int(r["hurt"])], 15, TemaPixel.BAD))
	if not riposo.is_empty():
		col.add_child(TemaPixel.etichetta("Recupero: %d giocatori." % riposo.size(), 15, TemaPixel.MUTE))
	if col.get_child_count() == 0:
		col.add_child(TemaPixel.etichetta("Nessuna crescita questa volta: succede, l'allenamento è fatto di piccoli passi.", 15, TemaPixel.MUTE))
	return scorri
