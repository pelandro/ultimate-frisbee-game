extends Control
## La schermata del titolo (PWA: #title, 02-menu-impostazioni.html): il nome del gioco col disco a pixel e le scelte. Provvisoria (tappa M6 le porta ai componenti definitivi):
## funzionano «Partita veloce» (squadre italiane) e «Impostazioni»; Carriera, Ultimate Team e Torneo dicono «In arrivo». «Diagnostica» apre le prove di prestazioni e di costo
## usate sul telefono. Con i parametri --banco, --banco-motore, --misura-stadio, --misura-partita e --partita si salta il menu (prove da riga di comando).

## Il disco del titolo: rettangoli [x, y, larghezza, altezza, colore] su una griglia di 240 x 120 (ttlDisc della PWA).
const DISCO: Array = [
	[48, 96, 144, 24, "#00000066"],
	[48, 0, 144, 24, "#10131f"], [0, 24, 24, 24, "#10131f"], [24, 24, 24, 24, "#eef3fa"], [48, 24, 24, 24, "#ffffff"], [72, 24, 96, 24, "#5f93e6"], [168, 24, 48, 24, "#eef3fa"], [216, 24, 24, 24, "#10131f"],
	[0, 48, 24, 24, "#10131f"], [24, 48, 24, 24, "#9cadc6"], [48, 48, 144, 24, "#cfdbeb"], [192, 48, 24, 24, "#9cadc6"], [216, 48, 24, 24, "#10131f"],
	[24, 72, 192, 24, "#10131f"],
]


## L'insegna: PIXEL, ULTIMATE e il disco, disegnati con i font a pixel.
class Insegna:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(330, 250)

	func _ombra(testo: String, pos: Vector2, dim: int, colore: Color) -> void:
		var f: FontFile = TemaPixel.font(TemaPixel.FONT_NUMERI)
		draw_string(f, pos + Vector2(4, 4), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, Color.BLACK)
		draw_string(f, pos, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, colore)

	func _draw() -> void:   # si disegna sempre su una tavola di 330x250 e si scala: sugli schermi stretti l'insegna e' piu' piccola
		var k0: float = minf(size.x / 330.0, size.y / 250.0)
		draw_set_transform(Vector2((size.x - 330.0 * k0) / 2.0, 0.0), 0.0, Vector2(k0, k0))
		draw_rect(Rect2(0, 0, 330, 250), Color("#2f4463cc"))
		draw_rect(Rect2(0, 0, 330, 250), Color("#8fb3ee"), false, 3.0)
		draw_rect(Rect2(-3, -3, 336, 256), TemaPixel.ACCENT, false, 3.0)
		_ombra("PIXEL", Vector2(22, 70), 48, Color.WHITE)
		_ombra("ULTIMATE", Vector2(22, 128), 32, TemaPixel.ACCENT)
		var k: float = 0.5
		var o: Vector2 = Vector2((330.0 - 240.0 * k) / 2.0, 150)
		for r in DISCO:
			draw_rect(Rect2(o.x + r[0] * k, o.y + r[1] * k, r[2] * k, r[3] * k), Color(str(r[4])))

var _versione: Label


func _ready() -> void:
	# prove da riga di comando: si salta il menu
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.has("--banco"):
		_apri_banco.call_deferred()
		return
	if a.has("--banco-motore"):
		_apri_banco_motore.call_deferred()
		return
	if a.has("--misura-stadio"):
		PartitaApp.livello_stadio = 5
		_apri_misura.call_deferred()
		return
	if a.has("--misura-partita"):
		_apri_misura.call_deferred()
		return
	if a.has("--partita"):
		_apri_partita.call_deferred()
		return
	ReteApp.collega()
	_costruisci()
	StatisticheAnonime.istanza.apertura()
	_primo_avvio()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")


## PWA: lgFirstStart(then). Chi apre il gioco per la prima volta sceglie la lingua; poi, gia' nella lingua scelta, l'avviso delle statistiche.
## «Prima volta»: non c'era ancora il file delle impostazioni e nessuna carriera salvata; chi gioca gia' non vede la finestra.
func _primo_avvio() -> void:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	if imp != null and bool(imp.get("primo_avvio")) and ArchivioCarriera.elenco().all(func(i: Dictionary) -> bool: return i.is_empty()):
		imp.set("primo_avvio", false)
		imp.call("imposta", "lingua_chiedi", true)
	if imp != null and bool(imp.call("ottieni", "lingua_chiedi")):
		_scegli_lingua(imp)
	elif StatisticheAnonime.istanza.avviso_da_mostrare():
		_avviso_statistiche()


func _scegli_lingua(imp: Node) -> void:
	var velo: ColorRect = ColorRect.new()
	velo.name = "scelta_lingua"
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(c)
	var pan: PanelContainer = TemaPixel.pannello()
	pan.custom_minimum_size = Vector2(360, 0)
	c.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pan.add_child(v)
	var t: Label = TemaPixel.etichetta("Lingua · Language · Langue · Sprache", 18, TemaPixel.ACCENT)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(t)
	for i in Traduttore.LINGUE.size():
		var b: Button = TemaPixel.pulsante(Traduttore.LINGUE[i][1], "sec" if i != 0 else "go")
		b.name = "lingua_%s" % Traduttore.LINGUE[i][0]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var codice: String = Traduttore.LINGUE[i][0]
		b.pressed.connect(func() -> void:
			imp.call("imposta", "lingua", codice)
			imp.call("imposta", "lingua_chiedi", false)
			ServizioLingua.applica(codice)
			velo.queue_free()
			if StatisticheAnonime.istanza.avviso_da_mostrare():
				_avviso_statistiche())
		v.add_child(b)


## L'avviso della prima volta sulle statistiche anonime (PWA: uosStart): «Va bene» o «Non inviare». Si spengono anche da Impostazioni.
func _avviso_statistiche() -> void:
	var velo: ColorRect = ColorRect.new()
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(c)
	var pan: PanelContainer = TemaPixel.pannello()
	pan.custom_minimum_size = Vector2(520, 0)
	c.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	v.add_child(TemaPixel.etichetta("Statistiche anonime", 26, TemaPixel.ACCENT))
	var t: Label = TemaPixel.etichetta("Per migliorare il gioco, invia in forma anonima quante partite si giocano e con quali impostazioni (per esempio la difesa). Non contiene nome, account o altri dati personali. Puoi spegnerlo quando vuoi da Impostazioni.", 17, TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var no: Button = TemaPixel.pulsante("Non inviare", "sec")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void:
		StatisticheAnonime.istanza.imposta(false)
		velo.queue_free())
	r.add_child(no)
	var si: Button = TemaPixel.pulsante("Va bene", "go")
	si.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	si.pressed.connect(func() -> void: velo.queue_free())
	r.add_child(si)
	v.add_child(r)


func _costruisci() -> void:
	var sfondo: ColorRect = ColorRect.new()
	sfondo.color = Color("#2e4361")
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, Layout.margine(lato) + 10)
	add_child(m)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 28 if Traduttore.lingua == "it" else 16)
	m.add_child(riga)
	# a sinistra l'insegna, la versione e i crediti
	var sx: VBoxContainer = VBoxContainer.new()
	sx.alignment = BoxContainer.ALIGNMENT_CENTER
	sx.add_theme_constant_override("separation", 8)
	riga.add_child(sx)
	var insegna: Insegna = Insegna.new()
	if get_viewport_rect().size.x < 900.0 + float(Layout.margine("left") + Layout.margine("right")):
		insegna.custom_minimum_size = Vector2(220, 167)   # schermi stretti: l'insegna scala
	sx.add_child(insegna)
	_versione = TemaPixel.etichetta("Versione " + Build.descrizione(), 14, TemaPixel.MUTE)
	sx.add_child(_versione)
	sx.add_child(TemaPixel.etichetta("Il gioco è nato da un’idea di Turci e Spirit", 14, TemaPixel.MUTE))
	# a destra le scelte
	var dx: VBoxContainer = VBoxContainer.new()
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dx.alignment = BoxContainer.ALIGNMENT_CENTER
	dx.add_theme_constant_override("separation", 8)
	riga.add_child(dx)
	_voce(dx, "Carriera", "Scegli lo slot e la squadra", true, func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_slot.tscn"))
	_voce(dx, "Partita veloce", "Scegli le squadre e vai in campo", true, func() -> void: get_tree().change_scene_to_file("res://app/schermate/partita_veloce.tscn"))
	_voce(dx, "Ultimate Team", "Apri pacchetti e vinci il torneo", true, func() -> void: get_tree().change_scene_to_file("res://app/schermate/ut_modalita.tscn"))
	_voce(dx, "Torneo", "Crea il tuo torneo", true, func() -> void: get_tree().change_scene_to_file("res://app/schermate/torneo.tscn"))
	var basso: HBoxContainer = HBoxContainer.new()
	basso.add_theme_constant_override("separation", 8)
	var imp: Button = TemaPixel.pulsante("Impostazioni", "sec")
	imp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/impostazioni.tscn"))
	basso.add_child(imp)
	var alle: Button = TemaPixel.pulsante("Allenamento", "sec")
	alle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alle.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/allenamento.tscn"))
	basso.add_child(alle)
	var diag: Button = TemaPixel.pulsante("Diagnostica", "sec")
	diag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/diagnostica.tscn"))
	basso.add_child(diag)
	for b in basso.get_children():
		TemaPixel.stringi_se_tradotto(b)
	dx.add_child(basso)
	# per imparare: sotto l'insegna, dove c'e' posto anche sugli schermi bassi
	var imparare: HBoxContainer = HBoxContainer.new()
	imparare.add_theme_constant_override("separation", 8)
	for voce in [["Tutorial", "res://app/schermate/tutorial.tscn"], ["Guida", "res://app/schermate/guida.tscn"]]:
		var b: Button = TemaPixel.pulsante(voce[0], "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(voce[1]))
		imparare.add_child(b)
	sx.add_child(imparare)
	# i badge vinti, con un punto se ce n'e' uno nuovo (PWA: ricBtn)
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	var n: int = Riconoscimenti.quanti(registro)
	var ric: Button = TemaPixel.pulsante("Riconoscimenti" + (" %d" % n if n > 0 else "") + (" •" if Riconoscimenti.ha_novita(registro) or Premi.novita(PremiApp.stato(), registro) else ""), "sec")
	ric.name = "riconoscimenti"
	ric.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/riconoscimenti.tscn"))
	sx.add_child(ric)


## Una scelta del menu: titolo e riga di spiegazione; se non c'e' ancora, «In arrivo».
func _voce(dove: VBoxContainer, titolo: String, sotto: String, attiva: bool, azione: Callable) -> void:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 58)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not attiva
	var fondo: Color = TemaPixel.CHIP if attiva else TemaPixel.PANEL
	var bordo: Color = TemaPixel.LINE if attiva else TemaPixel.PANEL.lightened(0.1)
	b.add_theme_stylebox_override("normal", TemaPixel.riquadro(fondo, bordo, 2, Vector2(14, 6)))
	b.add_theme_stylebox_override("hover", TemaPixel.riquadro(fondo.lightened(0.08), TemaPixel.ACCENT, 2, Vector2(14, 6)))
	b.add_theme_stylebox_override("pressed", TemaPixel.riquadro(fondo.darkened(0.12), TemaPixel.ACCENT, 2, Vector2(14, 6)))
	b.add_theme_stylebox_override("disabled", TemaPixel.riquadro(fondo, bordo, 2, Vector2(14, 6)))
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Label = TemaPixel.etichetta(titolo, 24, TemaPixel.INK if attiva else TemaPixel.MUTE.darkened(0.25))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s: Label = TemaPixel.etichetta(sotto if attiva else "In arrivo", 15, TemaPixel.MUTE if attiva else TemaPixel.MUTE.darkened(0.35))
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	b.add_child(v)
	if attiva:
		b.pressed.connect(azione)
	dove.add_child(b)


func _apri_banco() -> void:
	get_tree().change_scene_to_file("res://app/diagnostica/banco_prestazioni.tscn")


func _apri_banco_motore() -> void:
	get_tree().change_scene_to_file("res://app/diagnostica/banco_motore.tscn")


func _apri_partita() -> void:
	PartitaApp.veloce = {}
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")


func _apri_misura() -> void:
	PartitaApp.veloce = {}
	PartitaApp.misura = true
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")
