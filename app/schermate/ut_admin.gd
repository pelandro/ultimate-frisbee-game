class_name SchermataUtAdmin
extends GuscioSchermata
## L'amministratore (PWA: finestra «uAdm», 04-ut-online.js): il codice (una volta per dispositivo), i numeri d'uso e «Nuova stagione». Il codice non e' mai nel gioco: lo scrive chi gestisce il database a mano
## nella console di Firebase. Provvisoria (tappa M6). I premi (Sostenitore, Prima settimana) arrivano con i Riconoscimenti.

var _adm: UtAmministrazione
var _msg: String = ""
var _stat: Dictionary = {}
var _codice: LineEdit


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	_adm = UtAmministrazione.new(UtApp.online)
	costruisci("Amministratore", "res://app/schermate/ut_classifica.tscn")
	_mostra()
	if _adm.codice() != "":
		_carica_numeri()


func _mostra() -> void:
	svuota()
	if _adm.codice() == "":
		var info: Label = TemaPixel.etichetta("Inserisci il codice amministratore (una volta per dispositivo).", 17, TemaPixel.INK)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(info)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		_codice = LineEdit.new()
		_codice.secret = true
		_codice.placeholder_text = "Codice"
		_codice.custom_minimum_size = Vector2(0, 44)
		_codice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(_codice)
		var b: Button = TemaPixel.pulsante("Entra", "go")
		b.pressed.connect(_entra)
		r.add_child(b)
		corpo.add_child(r)
	else:
		var scorri: ScrollContainer = ScrollContainer.new()
		scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		corpo.add_child(scorri)
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		scorri.add_child(col)
		_numeri(col)
		var cur: String = UtApp.online.stagione_corrente()
		var chiudi: Button = TemaPixel.pulsante("Nuova stagione", "pericolo")
		chiudi.pressed.connect(func() -> void: conferma("Chiudere la stagione?", "Si chiude «%s» per tutti: la classifica finale resta in «Stagione scorsa», i primi %d con almeno %d partite ricevono il badge e ognuno, al prossimo accesso, riparte con %d punti in meno (mai sotto i %d). Il primo del mese si torna comunque alla stagione del mese." % [ClassificaUt.uto_season_name(cur), ClassificaUt.UTO_SEASON_TOP, ClassificaUt.UTO_SEASON_G, ClassificaUt.UTO_SEASON_DROP, ClassificaUt.UTO_START], "Nuova stagione", true, _chiudi_stagione))
		col.add_child(chiudi)
		var esci: Button = TemaPixel.pulsante("Esci dall'amministrazione", "sec")
		esci.pressed.connect(func() -> void:
			_adm.imposta_codice("")
			_msg = ""
			_mostra())
		col.add_child(esci)
	if _msg != "":
		var m: Label = TemaPixel.etichetta(_msg, 16, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(m)


func _numeri(col: VBoxContainer) -> void:
	if _stat.is_empty():
		col.add_child(TemaPixel.etichetta("Carico i numeri…", 16, TemaPixel.MUTE))
		return
	if not _stat["ok"]:
		col.add_child(TemaPixel.etichetta(Firebase.messaggio_errore(_stat["e"], "Sfide online"), 16, TemaPixel.ACCENT))
		return
	var t: Label = TemaPixel.etichetta("Giocatori con un profilo online: %d · attivi nelle ultime 24 ore: %d · in questo momento (ultimi 15 minuti): %d" % [int(_stat["totale"]), int(_stat["giorno"]), int(_stat["ora"])], 16, TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	col.add_child(TemaPixel.etichetta("Partite degli ultimi 7 giorni (giocate / simulate)", 17, TemaPixel.ACCENT))
	var tot_g: int = 0
	var tot_s: int = 0
	for m in UtAmministrazione.MODALITA:
		var v: Array = _stat["per_modalita"][m[0]]
		tot_g += int(v[0])
		tot_s += int(v[1])
		col.add_child(TemaPixel.etichetta("%s: %d / %d" % [m[1], int(v[0]), int(v[1])], 15, TemaPixel.INK))
	col.add_child(TemaPixel.etichetta("Tutte: %d / %d" % [tot_g, tot_s], 15, TemaPixel.GOOD))
	var d: Array = _stat["difesa"]
	var dt: int = int(d[0]) + int(d[1]) + int(d[2])
	col.add_child(TemaPixel.etichetta("Difesa: automatica %s · manuale %s · saltata %s" % [_perc(d[0], dt), _perc(d[1], dt), _perc(d[2], dt)], 15, TemaPixel.MUTE))
	col.add_child(TemaPixel.etichetta("Dispositivi per giorno (hanno giocato / aperture)", 17, TemaPixel.ACCENT))
	var giorni: Array = (_stat["dispositivi"] as Dictionary).keys()
	giorni.sort_custom(func(a: String, b: String) -> bool: return a > b)
	for g in giorni:
		col.add_child(TemaPixel.etichetta("%s: %d / %d" % [String(g).substr(5), int(_stat["dispositivi"][g][0]), int(_stat["dispositivi"][g][1])], 15, TemaPixel.INK))


func _perc(a: int, tot: int) -> String:
	return ("%d%%" % int(Js.arrotonda(float(a) / float(tot) * 100.0))) if tot > 0 else "–"


func _carica_numeri() -> void:
	_stat = await _adm.statistiche()
	if is_inside_tree():
		_mostra()


func _entra() -> void:
	var c: String = _codice.text.strip_edges() if _codice != null else ""
	if c == "":
		return
	_msg = "Controllo…"
	_mostra()
	var r: Dictionary = await _adm.entra(c)
	if r["ok"]:
		_msg = ""
		_mostra()
		_carica_numeri()
	else:
		_msg = "Codice non valido (o regole non ancora pubblicate)." if r["rifiutato"] else Firebase.messaggio_errore(r["e"], "Sfide online")
		_mostra()


func _chiudi_stagione() -> void:
	var r: Dictionary = await _adm.chiudi_stagione()
	if r["ok"]:
		_msg = "Fatto: è iniziata «%s»." % ClassificaUt.uto_season_name(r["nuova"])
	else:
		_msg = "Non autorizzato: controlla il codice (esci e rientra)." if r["rifiutato"] else Firebase.messaggio_errore(r["e"], "Sfide online")
	if is_inside_tree():
		_mostra()
