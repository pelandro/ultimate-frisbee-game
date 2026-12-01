class_name SchermataUtClassifica
extends GuscioSchermata
## La classifica online (PWA: schermata «utBoard», renderUtBoard). Sfide online: la classifica del mese (o quella finale del mese scorso): prima chi ha almeno 10 partite, col badge che riceverebbe a fine mese,
## poi gli altri senza posizione. Superpoteri, o un database senza le stagioni: la classifica dei punti di sempre.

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
	agg.add_theme_font_size_override("font_size", 17)
	_testata.add_child(agg)
	_schede = HBoxContainer.new()
	_schede.add_theme_constant_override("separation", 6)
	corpo.add_child(_schede)
	_nota = TemaPixel.etichetta("", 16, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(_nota)
	if UtAmministrazione.new(UtApp.online).visibile():   # PWA: uoAdminCheck
		var adm: Button = TemaPixel.pulsante("Amministratore", "sec")
		adm.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/ut_admin.tscn"))
		adm.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		corpo.add_child(adm)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 0)
	scorri.add_child(_lista)
	_carica()


func _exit_tree() -> void:
	_versione += 1


## PWA: ubRow. Posizione (col badge per chi lo riceverebbe), nome, vittorie e forza, punti.
func _riga(r: Dictionary, pos: int, testo: String) -> void:
	var io: bool = not UtApp.online.p.is_empty() and r["id"] == UtApp.online.p["id"]
	var fondo: PanelContainer = PanelContainer.new()
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color(1.0, 214 / 255.0, 64 / 255.0, 0.16) if io else Color(0, 0, 0, 0), Color(1, 1, 1, 0.12), 0, Vector2(8, 5))
	stile.border_width_bottom = 2
	fondo.add_theme_stylebox_override("panel", stile)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	fondo.add_child(h)
	var posto: HBoxContainer = HBoxContainer.new()
	posto.add_theme_constant_override("separation", 2)
	posto.custom_minimum_size = Vector2(48, 28)
	h.add_child(posto)
	var badge: int = ClassificaUt.uto_season_badge(pos) if pos > 0 else 0
	if badge > 0:
		var img: TextureRect = TextureRect.new()
		img.texture = ImageTexture.create_from_image(DisegnoBadge.immagine("UT%d" % badge, "", false))
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.custom_minimum_size = Vector2(26, 26)
		posto.add_child(img)
	posto.add_child(TemaPixel.etichetta(str(pos) if pos > 0 else "–", 18, TemaPixel.ACCENT))
	var n: Label = TemaPixel.etichetta(str(r["n"]), 18, TemaPixel.INK)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.clip_text = true
	h.add_child(n)
	h.add_child(TemaPixel.etichetta(testo, 15, TemaPixel.MUTE))
	h.add_child(TemaPixel.etichetta(str(r["p"]), 19, TemaPixel.ACCENT))
	if pos == 0:
		fondo.modulate.a = 0.7
	_lista.add_child(fondo)


## Le due schede delle stagioni, affiancate.
func _disegna_schede(visibili: bool) -> void:
	for c in _schede.get_children():
		_schede.remove_child(c)
		c.queue_free()
	if not visibili:
		return
	for s in [["cur", "Questa stagione"], ["prev", "Stagione scorsa"]]:
		var b: Button = TemaPixel.pulsante(s[1], "acceso" if scheda == s[0] else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(250, 36)
		b.pressed.connect(func() -> void:
			scheda = s[0]
			_carica())
		_schede.add_child(b)


## PWA: renderUtBoard().
func _carica() -> void:
	var onl: UtOnline = UtApp.online
	_versione += 1
	var v: int = _versione
	for c in _lista.get_children():
		c.queue_free()
	_lista.add_child(TemaPixel.etichetta("Carico la classifica…", 15, TemaPixel.MUTE))
	_disegna_schede(onl.stagioni_attive())
	var r: Dictionary = await onl.classifica(scheda)
	if v != _versione:
		return
	for c in _lista.get_children():
		c.queue_free()
	if not r["ok"]:
		_nota.text = ""
		_lista.add_child(TemaPixel.etichetta(Firebase.messaggio_errore(r["e"], onl.modo()), 15, TemaPixel.ACCENT))
		return
	_disegna_schede(r["tipo"] == "stagione")   # se il database non ha le stagioni le schede spariscono
	if r["tipo"] == "stagione":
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
