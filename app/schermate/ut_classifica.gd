class_name SchermataUtClassifica
extends GuscioSchermata
## La classifica online (PWA: schermata «utBoard», renderUtBoard). Sfide online: la classifica del mese (o quella finale del mese scorso): prima chi ha almeno 10 partite, col badge che riceverebbe a fine mese,
## poi gli altri senza posizione. Superpoteri, o un database senza le stagioni: la classifica dei punti di sempre. Provvisoria (tappa M6).

static var scheda: String = "cur"
var _lista: VBoxContainer
var _nota: Label
var _schede: HBoxContainer
var _versione: int = 0


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Classifica online", "res://app/schermate/ut_real.tscn")
	var agg: Button = TemaPixel.pulsante("Aggiorna", "sec")
	agg.pressed.connect(_carica)
	_testata.add_child(agg)
	if UtAmministrazione.new(UtApp.online).visibile():   # PWA: uoAdminCheck
		var adm: Button = TemaPixel.pulsante("Amministratore", "sec")
		adm.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/ut_admin.tscn"))
		_testata.add_child(adm)
	_schede = HBoxContainer.new()
	_schede.add_theme_constant_override("separation", 6)
	corpo.add_child(_schede)
	_nota = TemaPixel.etichetta("", 14, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(_nota)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 3)
	scorri.add_child(_lista)
	_carica()


func _exit_tree() -> void:
	_versione += 1


func _riga(r: Dictionary, pos: int, testo: String) -> void:
	var io: bool = not UtApp.online.p.is_empty() and r["id"] == UtApp.online.p["id"]
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var badge: int = ClassificaUt.uto_season_badge(pos) if pos > 0 else 0
	h.add_child(TemaPixel.etichetta(("%s%d" % ["" if badge == 0 else "★ ", pos]) if pos > 0 else "–", 16, TemaPixel.ACCENT if io else TemaPixel.MUTE))
	var n: Label = TemaPixel.etichetta(str(r["n"]), 16, TemaPixel.ACCENT if io else TemaPixel.INK)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.clip_text = true
	h.add_child(n)
	h.add_child(TemaPixel.etichetta(testo, 13, TemaPixel.MUTE))
	h.add_child(TemaPixel.etichetta(str(r["p"]), 17, TemaPixel.ACCENT if io else TemaPixel.INK))
	_lista.add_child(h)


## PWA: renderUtBoard().
func _carica() -> void:
	var onl: UtOnline = UtApp.online
	_versione += 1
	var v: int = _versione
	for c in _lista.get_children():
		c.queue_free()
	_lista.add_child(TemaPixel.etichetta("Carico la classifica…", 15, TemaPixel.MUTE))
	for c in _schede.get_children():
		c.queue_free()
	if onl.stagioni_attive():
		for s in [["cur", "Questa stagione"], ["prev", "Stagione scorsa"]]:
			var b: Button = TemaPixel.pulsante(s[1], "acceso" if scheda == s[0] else "sec")
			b.pressed.connect(func() -> void:
				scheda = s[0]
				_carica())
			_schede.add_child(b)
	var r: Dictionary = await onl.classifica(scheda)
	if v != _versione:
		return
	for c in _lista.get_children():
		c.queue_free()
	if not r["ok"]:
		_nota.text = ""
		_lista.add_child(TemaPixel.etichetta(Firebase.messaggio_errore(r["e"], onl.modo()), 15, TemaPixel.ACCENT))
		return
	if r["tipo"] == "stagione":
		for c in _schede.get_children():
			c.queue_free()   # (se le stagioni si fossero spente le schede non servono piu': le ridisegna la prossima volta)
		for s in [["cur", "Questa stagione"], ["prev", "Stagione scorsa"]]:
			var b2: Button = TemaPixel.pulsante(s[1], "acceso" if scheda == s[0] else "sec")
			b2.pressed.connect(func() -> void:
				scheda = s[0]
				_carica())
			_schede.add_child(b2)
		_nota.text = ("Classifica finale: %s." % ClassificaUt.uto_season_name(r["id"])) if scheda == "prev" and r["id"] != "" else ("%s: la classifica riparte ogni mese. Badge ai primi 10 con almeno %d partite." % [ClassificaUt.uto_season_name(r["id"]), ClassificaUt.UTO_SEASON_G])
		var fatti: Array = r["fatti"]
		var attesa: Array = r["attesa"]
		if fatti.is_empty() and attesa.is_empty():
			_lista.add_child(TemaPixel.etichetta("Nessuno ha giocato in quella stagione." if scheda == "prev" else "Nessuno ha ancora giocato in questa stagione: sii il primo!", 15, TemaPixel.MUTE))
			return
		for i in fatti.size():
			_riga(fatti[i], i + 1, "%dV %dS · forza %d" % [int(fatti[i]["w"]), int(fatti[i]["l"]), int(fatti[i]["pw"])])
		if not attesa.is_empty():
			_lista.add_child(TemaPixel.etichetta("Meno di %d partite" % ClassificaUt.UTO_SEASON_G, 15, TemaPixel.ACCENT))
			for a in attesa:
				_riga(a, 0, "%d partite · forza %d" % [int(a["g"]), int(a["pw"])])
	else:
		_nota.text = ""
		if (r["fatti"] as Array).is_empty():
			_lista.add_child(TemaPixel.etichetta("Nessun giocatore in classifica: sii il primo!", 15, TemaPixel.MUTE))
		for i in (r["fatti"] as Array).size():
			var x: Dictionary = r["fatti"][i]
			_riga(x, i + 1, "%dV %dS · forza %d" % [int(x["w"]), int(x["l"]), int(x["pw"])])
