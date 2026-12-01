class_name SchermataCarrieraOpzioni
extends GuscioCarriera
## Le opzioni della carriera (PWA: #opts, 08-avvisi-opzioni-pausa-fine.html e renderOpts in 05-avvisi-opzioni-guida-pausa.js): solo cio' che riguarda questa carriera.
## La difficolta' si vede ma non si cambia, la durata delle partite si cambia, si va alle Impostazioni del gioco o agli slot e si ricomincia.
## «Ripristina la copia precedente» torna al salvataggio di prima; «Esporta su file» e «Importa da file» passano i salvataggi a un altro dispositivo (SalvataggioFile).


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
	chi.add_theme_constant_override("h_separation", 5)
	for pezzo in [sv.team, "·", str(Campionato.SERIES_NAME.get(sv.sr, "")), "·", "stagione %d" % sv.season]:
		chi.add_child(TemaPixel.etichetta(pezzo, 16, TemaPixel.MUTE))
	col.add_child(chi)

	# difficolta': scelta all'inizio della carriera, non si cambia piu'
	var diff: String = str(sv.d.get("diff")) if Js.vero(sv.d.get("diff")) else "easy"
	var b_diff: VBoxContainer = _blocco(col, "Difficoltà")
	var r_diff: HBoxContainer = _scelta_larga(b_diff)
	for k in Forza.CAR_DIFF_ORDINE:
		var b: Button = TemaPixel.pulsante(str(Forza.CAR_DIFF[k]["name"]), "acceso" if k == diff else "sec")
		b.name = "diff_%s" % k
		b.disabled = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		r_diff.add_child(b)
	_nota(b_diff, str(Forza.CAR_DIFF[diff]["txt"]))
	_nota(b_diff, "Si sceglie all’inizio della carriera e non si può cambiare.")

	# durata delle partite: vale dalla prossima
	var lungo: int = Forza.car_len(sv)
	var b_len: VBoxContainer = _blocco(col, "Durata delle partite")
	var r_len: HBoxContainer = _scelta_larga(b_len)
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
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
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
	_nota(b_salva, "la carriera si salva da sola; il file serve per cambiare dispositivo")
	var slot: Button = TemaPixel.pulsante("Scegli lo slot", "sec")
	slot.name = "slot"
	slot.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/carriera_slot.tscn"))
	var scelte: HFlowContainer = _riga_scelte(b_salva)
	scelte.add_child(slot)
	var esporta: Button = TemaPixel.pulsante("Esporta su file", "sec")
	esporta.name = "esporta"
	esporta.pressed.connect(_esporta)
	scelte.add_child(esporta)
	var importa: Button = TemaPixel.pulsante("Importa da file", "sec")
	importa.name = "importa"
	importa.pressed.connect(_importa)
	scelte.add_child(importa)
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


## PWA: exportSave.
func _esporta() -> void:
	var percorso: String = Condivisione.prepara(SalvataggioFile.NOME)
	var errore: String = "Esportazione non riuscita su questo dispositivo."
	if SalvataggioFile.esporta(percorso) == OK:
		var r: Dictionary = Condivisione.condividi(percorso, "Backup di Pixel Ultimate")
		if r["condiviso"]:
			errore = "Backup pronto: scegli dove mandarlo o conservarlo."
		elif r["errore"] == "":
			errore = "Su questo dispositivo la condivisione non è disponibile. File salvato in: %s" % r["percorso"]
	_esito = errore
	_mostra()


func _importa() -> void:
	if not Condivisione.scegli_file(_file_scelto):
		_esito = "Su questo dispositivo non si può scegliere un file."
		_mostra()


## PWA: previewSaveImport: cosa c'e' nel file, dove metterlo e la conferma.
func _file_scelto(percorso: String) -> void:
	var backup: Dictionary = SalvataggioFile.leggi(percorso)
	if not backup["ok"]:
		_esito = str(backup["errore"])
		_mostra()
		return
	var scelta: StatoCarriera = backup["slots"][backup["slot"]]
	var righe: Array = [_riga_testo("%s · stagione %d" % [scelta.team, scelta.season])]
	for n in backup["slots"]:
		var c: StatoCarriera = backup["slots"][n]
		righe.append(_riga_testo("Slot %d · %s · stagione %d" % [n, c.team, c.season]))
	righe.append(_riga_testo("Destinazione"))
	var destinazione: OptionButton = OptionButton.new()
	destinazione.name = "destinazione"
	var elenco: Array = ArchivioCarriera.elenco()
	for n in range(1, ArchivioCarriera.SLOT + 1):
		var info: Dictionary = elenco[n - 1]
		destinazione.add_item("Slot %d · %s" % [n, str(info.get("team", "vuoto"))], n)
	if backup["slots"].size() > 1:
		destinazione.add_item("Tutti gli slot presenti nel file", 0)
	destinazione.select(destinazione.get_item_index(CarrieraApp.slot))
	righe.append(destinazione)
	var altre: CheckBox = null
	var nomi: Array = SalvataggioFile.nomi_altre(backup)
	if not nomi.is_empty():
		altre = CheckBox.new()
		altre.name = "anche_altre"
		altre.text = "Ripristina anche le altre modalità"
		righe.append(altre)
		righe.append(_riga_testo(", ".join(nomi.map(func(n: String) -> String: return tr(n)))))
	conferma("Importare il salvataggio?", "Il file sostituisce la carriera negli slot selezionati.", "Importa", true, func() -> void:
		var dove: int = destinazione.get_selected_id()
		var errore: String = SalvataggioFile.importa(backup, dove, dove == 0, altre != null and altre.button_pressed)
		if errore == "":
			var sv: StatoCarriera = CarrieraApp.sv
			_esito = "Carriera importata: %s · stagione %d." % [sv.team, sv.season]
		else:
			_esito = errore
		_mostra(), righe)


func _riga_testo(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: il gestore di «hNew». La carriera vecchia resta finche' non si comincia e si salva quella nuova.
func _ricomincia() -> void:
	conferma("Sostituire la carriera?", "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void:
		get_tree().change_scene_to_file("res://app/schermate/carriera_squadra.tscn"))


## PWA: una sezione di #opts: la riga di separazione, il titolo giallo a pixel e sotto il contenuto.
func _blocco(dove: VBoxContainer, titolo: String) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	dove.add_child(v)
	var linea: ColorRect = ColorRect.new()
	linea.color = Color("#1c2a40")
	linea.custom_minimum_size = Vector2(0, 2)
	v.add_child(linea)
	var t: Label = TemaPixel.etichetta(titolo, 10, TemaPixel.ACCENT)
	t.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	t.uppercase = true
	v.add_child(t)
	return v


## Le scelte a tutta larghezza (difficolta' e durata).
func _scelta_larga(dove: VBoxContainer) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	dove.add_child(r)
	return r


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
