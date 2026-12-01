class_name SchermataImpostazioni
extends Control
## Le impostazioni (PWA: schermata «settings», 02-menu-impostazioni.html): per ora le scelte che gia' cambiano la partita, cioe' musica, effetti, scene laterali, meteo e difesa. Provvisoria:
## la tappa M6 porta tutte le schede (Partita, Comandi, Schermo e audio, Avanzate) al tema e ai componenti definitivi.

const DIFESA: Array = ["Automatica", "Manuale", "Saltata"]

var _imp: Node


## Dove porta «Indietro»: chi apre le impostazioni da un'altra schermata lo scrive qui.
static var ritorno: String = "res://app/main.tscn"

func _ready() -> void:
	_imp = get_node_or_null("/root/Impostazioni")
	add_child(SfondoSchermata.new())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)
	add_child(m)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	m.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void:
		var dove: String = ritorno
		ritorno = "res://app/main.tscn"
		get_tree().change_scene_to_file(dove))
	testa.add_child(indietro)
	var t: Label = TemaPixel.titolo("Impostazioni")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	col.add_child(testa)
	var scorri: ScrollContainer = ScrollContainer.new()   # le impostazioni sono tante: sugli schermi bassi si scorrono
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	var interno: VBoxContainer = VBoxContainer.new()
	interno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	interno.add_theme_constant_override("separation", 8)
	scorri.add_child(interno)
	col = interno
	if _imp == null:
		col.add_child(TemaPixel.etichetta("Le impostazioni non sono disponibili in questa esecuzione.", 20, TemaPixel.BAD))
		return
	col.add_child(TemaPixel.etichetta("Schermo e audio", 22, TemaPixel.MUTE))
	_interruttore(col, "musica", "Musica", "La musica del menu e della partita.")
	_interruttore(col, "effetti", "Effetti e pubblico", "I suoni del gioco, il pubblico che tifa e il tifo dello stadio.")
	_colonna(col)
	col.add_child(TemaPixel.etichetta("Partita", 22, TemaPixel.MUTE))
	_interruttore(col, "stacchi", "Salti, tuffi e replay", "Le scene laterali a tempo nei duelli in aria e nei tuffi.")
	_interruttore(col, "meteo", "Meteo", "Vento, pioggia e neve.")
	_interruttore(col, "suggerimenti", "Suggerimenti", "I Primi passi e i fumetti della carriera. Riaccesi, si rivedono da capo.")
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var e: Label = TemaPixel.etichetta("Difesa", 22, TemaPixel.INK)
	e.custom_minimum_size = Vector2(230 if Traduttore.lingua == "it" else 180, 0)
	r.add_child(e)
	var bs: Array = []
	for i in DIFESA.size():
		var b: Button = TemaPixel.pulsante(DIFESA[i], "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_imp.imposta("difesa", i)
			_colora_difesa(bs))
		r.add_child(b)
		bs.append(b)
	col.add_child(r)
	_colora_difesa(bs)
	_lingua(col)
	col.add_child(TemaPixel.etichetta("Privacy", 22, TemaPixel.MUTE))
	_interruttore(col, "statistiche", "Statistiche anonime", "Invia in forma anonima quante partite si giocano e con quali impostazioni: nessun nome, account o dato personale.")
	var nota: Label = TemaPixel.etichetta("Le altre impostazioni (comandi, dimensione dei pulsanti) arrivano con la tappa M6.", 16, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota)


## PWA: sRl. Da che lato sta la colonna della carriera.
func _colonna(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Colonna della carriera", 22, TemaPixel.INK))
	var spiega: Label = TemaPixel.etichetta("Scegli il lato del menu. In automatico si adatta al ritaglio dello schermo.", 15, TemaPixel.MUTE)
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(spiega)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var bs: Array = []
	var colora: Callable = func() -> void:
		for x in bs:
			TemaPixel.stile_pulsante(x[0], "acceso" if x[1] == int(_imp.ottieni("colonna")) else "sec")
	for scelta in [[0, "Automatica"], [1, "A destra"], [2, "A sinistra"]]:
		var b: Button = TemaPixel.pulsante(scelta[1], "sec")
		b.name = "colonna_%d" % scelta[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var valore: int = scelta[0]
		b.pressed.connect(func() -> void:
			_imp.imposta("colonna", valore)
			colora.call())
		r.add_child(b)
		bs.append([b, valore])
	colora.call()
	dove.add_child(r)


## PWA: lgSeg(). I nomi delle lingue sono sempre nella loro lingua, mai tradotti.
func _lingua(dove: VBoxContainer) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var e: Label = TemaPixel.etichetta("Lingua", 22, TemaPixel.INK)
	e.custom_minimum_size = Vector2(150, 0)   # quattro lingue: l'etichetta lascia piu' posto che nelle altre righe
	r.add_child(e)
	var bs: Array = []
	var colora: Callable = func() -> void:
		for i in bs.size():
			TemaPixel.stile_pulsante(bs[i], "acceso" if Traduttore.LINGUE[i][0] == str(_imp.ottieni("lingua")) else "sec")
	for l in Traduttore.LINGUE:
		var b: Button = TemaPixel.pulsante(l[1], "sec")
		b.name = "lingua_%s" % l[0]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var codice: String = l[0]
		b.pressed.connect(func() -> void:
			_imp.imposta("lingua", codice)
			_imp.imposta("lingua_chiedi", false)
			ServizioLingua.applica(codice)
			colora.call())
		r.add_child(b)
		bs.append(b)
	colora.call()
	dove.add_child(r)


func _colora_difesa(bs: Array) -> void:
	for i in bs.size():
		TemaPixel.stile_pulsante(bs[i], "acceso" if i == int(_imp.ottieni("difesa")) else "sec")


## Un interruttore: una riga col titolo, la spiegazione e un pulsante «Acceso/Spento» (PWA: .swr con role=switch).
func _interruttore(dove: VBoxContainer, chiave: String, titolo: String, spiegazione: String) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(TemaPixel.etichetta(titolo, 22, TemaPixel.INK))
	var spiega: Label = TemaPixel.etichetta(spiegazione, 15, TemaPixel.MUTE)
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(spiega)
	r.add_child(v)
	var b: Button = TemaPixel.pulsante("", "sec")
	b.custom_minimum_size = Vector2(120, 0)
	var aggiorna: Callable = func() -> void:
		var on: bool = bool(_imp.ottieni(chiave))
		b.text = "Acceso" if on else "Spento"
		TemaPixel.stile_pulsante(b, "acceso" if on else "sec")
	b.pressed.connect(func() -> void:
		if chiave == "statistiche":
			StatisticheAnonime.istanza.imposta(not bool(_imp.ottieni(chiave)))   # spegnendo si cancella anche quello che non e' ancora partito
		else:
			_imp.imposta(chiave, not bool(_imp.ottieni(chiave)))
			if chiave == "suggerimenti" and bool(_imp.ottieni(chiave)):
				PrimiPassi.azzera()
				if CarrieraApp.attiva() and CarrieraApp.sv.d.get("tips") is Dictionary:   # PWA: SV.tips={}: i fumetti si rivedono
					CarrieraApp.sv.d["tips"] = {}
					CarrieraApp.salva()
		aggiorna.call())
	aggiorna.call()
	r.add_child(b)
	dove.add_child(r)
