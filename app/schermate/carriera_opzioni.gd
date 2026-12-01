class_name SchermataCarrieraOpzioni
extends GuscioCarriera
## Le opzioni della carriera (PWA: #opts, 08-avvisi-opzioni-pausa-fine.html e renderOpts in 05-avvisi-opzioni-guida-pausa.js): solo cio' che riguarda questa carriera.
## La difficolta' si vede ma non si cambia, la durata delle partite si cambia, si va alle Impostazioni del gioco o agli slot e si ricomincia.
## «Ripristina la copia precedente» torna al salvataggio di prima; Esporta e Importa nell'app non ci sono ancora (serve decidere come passare il file).


var _esito: String = ""


func _ready() -> void:
	sezione = ""   # nessuna sezione accesa: anche «Partita» nella colonna riporta indietro
	costruisci("Opzioni della carriera")
	if not CarrieraApp.attiva():
		corpo.add_child(TemaPixel.etichetta("Nessuna carriera aperta.", 20, TemaPixel.MUTE))
		return
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.name = "fatto"
	fatto.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn"))
	_testata.add_child(fatto)
	_mostra()


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var chi: HFlowContainer = HFlowContainer.new()
	chi.add_theme_constant_override("h_separation", 8)
	for pezzo in [sv.team, str(Campionato.SERIES_NAME.get(sv.sr, "")), "stagione %d" % sv.season]:
		chi.add_child(TemaPixel.etichetta(pezzo, 16, TemaPixel.MUTE))
	col.add_child(chi)

	# difficolta': scelta all'inizio della carriera, non si cambia piu'
	var diff: String = str(sv.d.get("diff")) if Js.vero(sv.d.get("diff")) else "easy"
	var b_diff: VBoxContainer = _blocco(col, "Difficoltà")
	var r_diff: HFlowContainer = _riga_scelte(b_diff)
	for k in Forza.CAR_DIFF_ORDINE:
		var b: Button = TemaPixel.pulsante(str(Forza.CAR_DIFF[k]["name"]), "acceso" if k == diff else "sec")
		b.name = "diff_%s" % k
		b.disabled = true
		r_diff.add_child(b)
	_nota(b_diff, str(Forza.CAR_DIFF[diff]["txt"]))
	_nota(b_diff, "Si sceglie all’inizio della carriera e non si può cambiare.")

	# durata delle partite: vale dalla prossima
	var lungo: int = Forza.car_len(sv)
	var b_len: VBoxContainer = _blocco(col, "Durata delle partite")
	var r_len: HFlowContainer = _riga_scelte(b_len)
	var testo_len: String = ""
	for o in Durata.LEN_OPTS:
		var n: int = o["n"]
		if n == lungo:
			testo_len = str(o["txt"])
		var b: Button = TemaPixel.pulsante("%s · %d" % [o["name"], n], "acceso" if n == lungo else "sec")
		b.name = "durata_%d" % n
		b.pressed.connect(func() -> void:
			CarrieraApp.sv.d["len"] = Durata.len_ok(n)
			CarrieraApp.salva()
			_mostra())
		r_len.add_child(b)
	_nota(b_len, testo_len)
	_nota(b_len, "Vale dalla prossima partita, anche per quelle simulate e per le altre squadre; l’esperienza di una partita resta la stessa.")

	var b_imp: VBoxContainer = _blocco(col, "Impostazioni del gioco")
	_nota(b_imp, "audio, meteo, difesa, suggerimenti, comandi e schermo valgono per tutte le modalità")
	var imp: Button = TemaPixel.pulsante("Apri le impostazioni", "sec")
	imp.name = "impostazioni"
	imp.pressed.connect(func() -> void:
		SchermataImpostazioni.ritorno = scene_file_path
		get_tree().change_scene_to_file("res://app/schermate/impostazioni.tscn"))
	_riga_scelte(b_imp).add_child(imp)

	var b_salva: VBoxContainer = _blocco(col, "Salvataggi")
	_nota(b_salva, "la carriera si salva da sola")
	var slot: Button = TemaPixel.pulsante("Scegli lo slot", "sec")
	slot.name = "slot"
	slot.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_slot.tscn"))
	var scelte: HFlowContainer = _riga_scelte(b_salva)
	scelte.add_child(slot)
	var copia: Button = TemaPixel.pulsante("Ripristina la copia precedente", "sec")
	copia.name = "ripristina"
	copia.pressed.connect(_ripristina)
	scelte.add_child(copia)
	if _esito != "":
		_nota(b_salva, _esito)

	var b_nuova: VBoxContainer = _blocco(col, "Ricominciare")
	var nuova: Button = TemaPixel.pulsante("Nuova carriera", "pericolo")
	nuova.name = "nuova_carriera"
	nuova.pressed.connect(_ricomincia)
	_riga_scelte(b_nuova).add_child(nuova)


func _ripristina() -> void:
	conferma("Ripristina la copia precedente", "Conferma: torna al salvataggio precedente", "Ripristina", true, func() -> void:
		var errore: String = CarrieraApp.ripristina_copia()
		_esito = errore if errore != "" else "Copia precedente ripristinata."
		_mostra())


## PWA: il gestore di «hNew». La carriera vecchia resta finche' non si comincia e si salva quella nuova.
func _ricomincia() -> void:
	conferma("Sostituire la carriera?", "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void:
		get_tree().change_scene_to_file("res://app/schermate/carriera_squadra.tscn"))


func _blocco(dove: VBoxContainer, titolo: String) -> VBoxContainer:
	var pan: PanelContainer = TemaPixel.pannello()
	dove.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	v.add_child(TemaPixel.intestazione(titolo))
	return v


func _riga_scelte(dove: VBoxContainer) -> HFlowContainer:
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 6)
	r.add_theme_constant_override("v_separation", 6)
	dove.add_child(r)
	return r


func _nota(dove: VBoxContainer, testo: String) -> void:
	var l: Label = TemaPixel.etichetta(testo, 15, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(l)
