extends Collaudo
## I premi nell'app con un database finto: l'amministratore li assegna, il giocatore li riceve (divisa, badge, codice), li indossa o li toglie; senza rete o senza regole
## non cambia nulla. Mai il database vero.

const ORA: int = 1794312000000
const CARTELLA: String = "user://prova_premi_app/"


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _servizio(db: DbFinto, cartella: String) -> UtOnline:
	Salvataggi.elimina(cartella + UtOnline.KEY_REAL + ".json")
	Salvataggi.elimina(cartella + UtOnline.KEY_EROI + ".json")
	Salvataggi.elimina(cartella + UtAmministrazione.CHIAVE + ".json")
	var s: UtOnline = UtOnline.new()
	s.fb.trasporto = db
	s.fb.ora = func() -> int: return ORA
	s.cartella = cartella
	s.usa_profilo(false)
	return s


func _squadra() -> Dictionary:
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	var rng: Rng = Rng.new(31)
	for pk in [0, 1, 54]:
		for c in UltimateTeam.make_pack(ut, int(pk), rng):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	return ut


func _pulisci() -> void:
	Salvataggi.elimina(RegistroPremi.percorso)
	Salvataggi.elimina(RegistroRiconoscimenti.percorso)
	PremiApp.ultima_lettura = 0


func _pulsante(radice: Node, nome: String) -> Button:
	for b in radice.find_children(nome, "Button", true, false):
		if not b.is_queued_for_deletion():
			return b
	return null


func _scritto(radice: Node, testo: String) -> bool:
	return radice.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(testo) and not l.is_queued_for_deletion())


func _apri(percorso: String) -> Control:
	var s: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(s)
	await albero.process_frame
	await albero.process_frame
	return s


func _chiudi(s: Node) -> void:
	s.queue_free()
	await albero.process_frame


func test_assegnati_e_ricevuti() -> void:
	var prima: Array = [RegistroPremi.percorso, RegistroRiconoscimenti.percorso]
	RegistroPremi.percorso = CARTELLA + "premi.json"
	RegistroRiconoscimenti.percorso = CARTELLA + "riconoscimenti.json"
	_pulisci()
	var db: DbFinto = DbFinto.new()
	var capo: UtOnline = _servizio(db, CARTELLA + "capo/")
	await capo.scegli_nome("Capo", _squadra())
	var tifoso: UtOnline = _servizio(db, CARTELLA + "tifoso/")
	await tifoso.scegli_nome("Tifoso", _squadra())
	var adm: UtAmministrazione = UtAmministrazione.new(capo)
	await adm.entra("codice-di-prova")

	# l'amministratore
	db.rifiuta = ["ut"]
	var no: Dictionary = await adm.giocatori()
	ok("senza le regole nuove dice di pubblicarle", not no["ok"] and str(no["msg"]).begins_with("Premi non ancora attivi"), str(no))
	db.rifiuta = []
	var el: Dictionary = await adm.giocatori()
	var nomi: Array = (el.get("giocatori", []) as Array).map(func(p: Dictionary) -> String: return p["n"])
	ok("elenca chi ha un profilo, in ordine di nome", el["ok"] and nomi == ["Capo", "Tifoso"], str(nomi))
	ok("il profilo dell'amministratore si registra", db.radice["ut"]["admins"].get(capo.p["id"]) == true)
	var lui: Dictionary = el["giocatori"][1]
	var premi: Dictionary = el["premi"]
	var salvato: Dictionary = await adm.salva_premi([lui], premi, func(g: Dictionary) -> void: g["d"] = true)
	var nel_db: Dictionary = db.radice["ut"]["gifts"].get(lui["id"], {})
	ok("Sostenitore scrive divisa e premio, con l'ora del server", salvato["ok"] and nel_db.get("k") == true and nel_db.get("d") == true and nel_db.get("w") == false and nel_db.get("at") == {".sv": "timestamp"}, str(nel_db))
	ok("un premio dato a un altro non tocca questo dispositivo", not salvato.has("mio") and premi.has(lui["id"]))

	# il giocatore
	UtApp.online = tifoso
	db.rete = false
	ok("senza rete non cambia nulla", not (await PremiApp.sincronizza()) and PremiApp.stato().is_empty())
	db.rete = true
	PremiApp.ultima_lettura = 0
	ok("alla lettura arriva il premio", await PremiApp.sincronizza())
	var stato: Dictionary = PremiApp.stato()
	ok("la divisa si indossa subito ed e' nuova", Premi.indossa_divisa(stato) and Js.vero(stato["knw"]) and Stadio.KIT_ORO == PremiApp.divisa_campo())
	ok("il badge Sostenitore entra nel registro", RegistroRiconoscimenti.carica().has("SOST"))
	ok("e non si rilegge prima di 30 secondi", not (await PremiApp.sincronizza()))
	ok("la festa del titolo usa la divisa Oro Nero", FestaTitolo._divisa("Alfa")["shirt"] == "#282331")

	# le schermate del giocatore
	var titolo: Control = await _apri("res://app/main.tscn")
	ok("il titolo segnala la novita'", (titolo.find_child("riconoscimenti", true, false) as Button).text.ends_with(" •"))
	await _chiudi(titolo)
	var ric: SchermataRiconoscimenti = (await _apri("res://app/schermate/riconoscimenti.tscn")) as SchermataRiconoscimenti
	ric.apri_scheda("AL")
	await albero.process_frame
	ok("Altro mostra il codice da comunicare", _scritto(ric, "Il tuo codice " + Premi.codice(str(tifoso.p["id"]))))
	_pulsante(ric, "indossa_oro").pressed.emit()
	ok("la divisa si toglie", not Premi.indossa_divisa(PremiApp.stato()) and PremiApp.divisa_campo().is_empty() and _pulsante(ric, "indossa_oro").text == "Indossa")
	_pulsante(ric, "stadio_oro").pressed.emit()
	ok("lo Stadio d'Oro si spegne", not Premi.stadio_acceso(PremiApp.stato()) and _pulsante(ric, "stadio_oro").text == "Spento")
	await _chiudi(ric)
	ok("chiusa la schermata non e' piu' nuovo", not Premi.novita(PremiApp.stato(), RegistroRiconoscimenti.carica()))
	UtApp.chiudi()
	ArchivioUt.cartella = CARTELLA + "ut/"
	UtApp.ut = _squadra()
	var eq: Control = await _apri("res://app/schermate/ut_equipaggiamento.tscn")
	_pulsante(eq, "indossa_oro").pressed.emit()
	await albero.process_frame
	ok("la divisa si rimette dall'Equipaggiamento, anche sul manichino", Premi.indossa_divisa(PremiApp.stato()) and (eq.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is ManichinoUt and not n.is_queued_for_deletion())[0] as ManichinoUt).oro)
	var colore: Button = eq.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text == "rosso" and not b.is_queued_for_deletion())[0]
	colore.pressed.emit()
	ok("scegliendo un colore la Oro Nero si toglie", not Premi.indossa_divisa(PremiApp.stato()))
	await _chiudi(eq)

	# la schermata dell'amministratore: ricerca, un premio, tutti i trovati con conferma, il proprio profilo
	_pulisci()
	UtApp.online = capo
	var sc: SchermataUtAdmin = (await _apri("res://app/schermate/ut_admin.tscn")) as SchermataUtAdmin
	_pulsante(sc, "scheda_premi").pressed.emit()
	await albero.process_frame
	await albero.process_frame
	ok("la scheda dei premi elenca i giocatori e quanti hanno premi", _pulsante(sc, "filtro_tutti").text == "Tutti (2)" and _pulsante(sc, "filtro_premi").text == "Con premi (1)")
	ok("mai tutti insieme senza una ricerca", _pulsante(sc, "tutti_w") == null)
	var cerca: LineEdit = sc.find_child("cerca", true, false) as LineEdit
	cerca.text_changed.emit("capo, tifoso")
	await albero.process_frame
	_pulsante(sc, "tutti_w").pressed.emit()
	await albero.process_frame
	ok("a tutti i trovati chiede conferma", _scritto(sc, "Assegnare il premio?") and not db.radice["ut"]["gifts"].has(capo.p["id"]))
	var assegna: Button = sc.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Assegna")[0]
	assegna.pressed.emit()
	await albero.process_frame
	await albero.process_frame
	ok("confermato, lo ricevono tutti", db.radice["ut"]["gifts"][capo.p["id"]]["w"] == true and db.radice["ut"]["gifts"][lui["id"]]["w"] == true and _scritto(sc, "Salvato: lo riceveranno"))
	ok("compreso il proprio, subito", Js.vero(PremiApp.stato().get("w")) and RegistroRiconoscimenti.carica().has("PRIMA"))
	_pulsante(sc, "premio_w_0").pressed.emit()
	await albero.process_frame
	await albero.process_frame
	ok("togliendo l'ultimo premio la voce si cancella", not db.radice["ut"]["gifts"].has(capo.p["id"]) and not Js.vero(PremiApp.stato().get("w")))
	await _chiudi(sc)

	adm.imposta_codice("")
	UtApp.online = UtOnline.new()
	UtApp.chiudi()
	ArchivioUt.cartella = Salvataggi.CARTELLA
	PremiApp.ultima_lettura = 0
	_pulisci()
	RegistroPremi.percorso = prima[0]
	RegistroRiconoscimenti.percorso = prima[1]
