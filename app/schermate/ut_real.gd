class_name SchermataUtReal
extends GuscioSchermata
## Real player e Superpoteri (PWA: schermata «utReal», renderUtReal, 04-ut-online.js): il nome (si sceglie una volta sola), i punti e la divisione, la stagione del mese, «Inizia partita» (cerca un avversario con punti
## vicini, scarica la sua squadra e la fa giocare all'IA), la squadra, gli eroi (Superpoteri), l'equipaggiamento, la classifica, il Negozio, gli obiettivi e i traguardi di punti. Provvisoria (tappa M6).
## Senza connessione il resto del gioco funziona come sempre; i risultati restano in coda e partono al ritorno della rete.

static var _ultimo_riallineamento: int = 0
var _versione_ricerca: int = 0
var _nome: LineEdit
var _corpo_scroll: VBoxContainer


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	if not (UtApp.ut["packs"] as Array).is_empty():   # i pacchetti arrivati (traguardi, Negozio) si aprono subito
		UtPacchetto.indietro = "res://app/schermate/ut_real.tscn"
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/ut_pacchetto.tscn")
		return
	var onl: UtOnline = UtApp.online
	costruisci(onl.modo(), "res://app/schermate/ut_modalita.tscn")
	onl.regola_partita_lasciata()
	_mostra()
	_riallinea()


func _exit_tree() -> void:
	_versione_ricerca += 1   # una ricerca in corso si annulla (PWA: uoCancelSearch)
	if UtApp.online != null:
		UtApp.online.busy = false


## PWA: uoSeasonKick e il rinvio del risultato in coda: entrando, senza aspettare la prossima partita; poi la schermata si ridisegna.
func _riallinea() -> void:
	var onl: UtOnline = UtApp.online
	if onl.p.is_empty() or onl.senza_rete() or not onl.configurato():
		return
	var ora: int = onl.ora()
	if onl.p["dirty"] and not onl.busy and ora - onl.tried > 15000:
		await onl.invia_in_sospeso()
	elif onl.stagioni_attive() and not onl.p["fresh"] and not onl.p["dirty"] and not onl.busy and ora - _ultimo_riallineamento >= 30000:
		_ultimo_riallineamento = ora
		await onl.riallinea_stagione()
	else:
		return
	if is_inside_tree():
		_mostra()


func _mostra() -> void:
	svuota()
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	var spento: bool = not onl.configurato()
	var ha: bool = not (ut["col"] as Array).is_empty() and (ut["sel"] as Array).size() == 7
	var rete_ko: bool = onl.senza_rete()
	var p: Dictionary = onl.p
	var info: String
	if spento:
		info = "%s non è disponibile in questa versione del gioco." % onl.modo()
	elif not p.is_empty():
		info = "%s · %s · Punti: %d · Vittorie %d · Sconfitte %d" % [p["name"], ClassificaUt.uto_div_name(int(ClassificaUt.uto_div(int(p["p"]))["n"])), int(p["p"]), int(p["w"]), int(p["l"])]
		if ha:
			info += " · Forza: %d" % UltimateTeam.power(ut)
		if not (ut["col"] as Array).is_empty():
			info += " · Gettoni: %d" % int(ut["coins"])
	else:
		info = "Scegli il tuo nome per cominciare: lo vedranno gli altri giocatori. Si sceglie una volta sola."
	_etichetta(info, 17, TemaPixel.INK)
	if not p.is_empty() and onl.stagioni_attive() and str(p["s"]) != "":
		var sg: int = int(p["sg"])
		var resta: int = onl_giorni_alla_fine()
		_etichetta("Stagione: %s · finisce %s · partite della stagione: %d%s · record: %d punti" % [ClassificaUt.uto_season_name(p["s"]), "oggi" if resta <= 1 else "tra %d giorni" % resta, sg,
				(" (ne servono %d per la classifica)" % ClassificaUt.UTO_SEASON_G) if sg < ClassificaUt.UTO_SEASON_G else "", maxi(int(p["b"]), int(p["p"]))], 15, TemaPixel.MUTE)
	if p.is_empty() and not spento:
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		_nome = LineEdit.new()
		_nome.max_length = 16
		_nome.placeholder_text = "Il tuo nome (2-16 lettere)"
		_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_nome.custom_minimum_size = Vector2(0, 44)
		_nome.editable = not onl.busy
		riga.add_child(_nome)
		var ok_b: Button = TemaPixel.pulsante("Conferma", "go")
		ok_b.disabled = onl.busy
		ok_b.pressed.connect(_conferma_nome)
		riga.add_child(ok_b)
		corpo.add_child(riga)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_corpo_scroll = VBoxContainer.new()
	_corpo_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo_scroll.add_theme_constant_override("separation", 6)
	scorri.add_child(_corpo_scroll)
	var gioca: Button = TemaPixel.pulsante("Inizia partita\n%s" % ("Serve internet" if rete_ko else ((("Gioca con la squadra di Sfide online: prima completala lì (7 titolari)" if onl.hm else "Prima completa la tua squadra (7 titolari)") if not ha else "Contro un giocatore con punti simili ai tuoi"))), "go")
	gioca.alignment = HORIZONTAL_ALIGNMENT_LEFT
	gioca.disabled = spento or p.is_empty() or not ha or onl.busy or rete_ko
	gioca.pressed.connect(_inizia)
	_corpo_scroll.add_child(gioca)
	var righe: HFlowContainer = HFlowContainer.new()
	righe.add_theme_constant_override("h_separation", 6)
	righe.add_theme_constant_override("v_separation", 6)
	_corpo_scroll.add_child(righe)
	if not (ut["col"] as Array).is_empty():
		righe.add_child(_vai("La tua squadra\n%d giocatori · titolari %d/7" % [(ut["col"] as Array).size(), (ut["sel"] as Array).size()], "res://app/schermate/ut_squadra.tscn"))
		if onl.hm:
			righe.add_child(_vai("Eroi\n%s" % EroiUt.ut_hero_sub(ut), "res://app/schermate/ut_eroi.tscn"))
		righe.add_child(_vai("Equipaggiamento\n%d accessori" % _accessori(ut), "res://app/schermate/ut_equipaggiamento.tscn"))
		righe.add_child(_vai("Negozio", "res://app/schermate/ut_negozio.tscn"))
	var cl: Button = _vai("Classifica\nI migliori giocatori", "res://app/schermate/ut_classifica.tscn")
	cl.disabled = spento or rete_ko
	righe.add_child(cl)
	if not p.is_empty() and not onl.hm and not spento:
		_obiettivi()
	if not (ut["col"] as Array).is_empty():
		var g: Label = TemaPixel.etichetta("Vittoria %d gettoni (fino a +%d se l’avversario ha più punti), sconfitta %d." % [ClassificaUt.UTO_COIN_W, int(ClassificaUt.UTO_UPSET[0][1]), ClassificaUt.UTO_COIN_L], 15, TemaPixel.MUTE)
		g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_corpo_scroll.add_child(g)
	_traguardi()
	var testo: String = "Nessuna connessione: %s ha bisogno di internet. Il resto del gioco funziona anche offline." % onl.modo() if (rete_ko and onl.msg == "") else (onl.msg if onl.msg != "" else ("Risultato in attesa di sincronizzazione." if (not p.is_empty() and p["dirty"]) else ""))
	if testo != "":
		_etichetta(testo, 16, TemaPixel.ACCENT)


func _etichetta(t: String, dim: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(l)
	return l


## Giorni alla fine del mese (ora italiana, come nella PWA: «finisce tra N giorni»).
func onl_giorni_alla_fine() -> int:
	var d: PackedStringArray = ClassificaUt.uto_day(UtApp.online.ora()).split("-")
	var y: int = int(d[0])
	var m: int = int(d[1])
	var giorni_mese: int = [31, 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
	return maxi(1, giorni_mese - int(d[2]) + 1)


func _accessori(ut: Dictionary) -> int:
	var n: int = 0
	for k in (ut["eq"]["own"] as Dictionary):
		for r in 3:
			if EquipaggiamentoUt.eq_has(ut["eq"], k, r):
				n += 1
	return n


func _vai(testo: String, scena: String) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "sec")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 15)
	b.custom_minimum_size = Vector2(250, 0)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file(scena))
	return b


## PWA: renderObj. Gli obiettivi di oggi e della settimana.
func _obiettivi() -> void:
	var st: Dictionary = UtApp.online.obiettivi_aggiornati()
	for per in [["d", "Obiettivi di oggi"], ["w", "Della settimana"]]:
		_corpo_scroll.add_child(TemaPixel.etichetta(per[1], 17, TemaPixel.ACCENT))
		for o in ClassificaUt.UTO_OBJ:
			if o[1] != per[0]:
				continue
			var v: int = mini(int(o[3]), int(st["c"].get(o[0], 0)))
			var fatto: bool = Js.vero(st["r"].get(o[0]))
			var r: HBoxContainer = HBoxContainer.new()
			var t: Label = TemaPixel.etichetta(str(o[5]), 15, TemaPixel.GOOD if fatto else TemaPixel.INK)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(t)
			r.add_child(TemaPixel.etichetta("✓" if fatto else "%d/%d" % [v, int(o[3])], 15, TemaPixel.GOOD if fatto else TemaPixel.MUTE))
			r.add_child(TemaPixel.etichetta("  +%d" % int(o[4]), 15, TemaPixel.ACCENT))
			_corpo_scroll.add_child(r)


## PWA: renderMiles. I traguardi di punti, dal piu' alto in cima; il segno «Tu» sta tra l'ultimo raggiunto e il prossimo.
func _traguardi() -> void:
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	var pt: int = int(onl.p["p"]) if not onl.p.is_empty() else ClassificaUt.UTO_START
	var presi: int = int(ut.get("ms", 0))
	var N: int = ClassificaUt.UTO_MILE_PK.size()
	var prossimo: int = presi + 1
	_corpo_scroll.add_child(TemaPixel.etichetta("Traguardi", 18, TemaPixel.ACCENT))
	var io: bool = false
	for i in range(N, 0, -1):
		var punti: int = ClassificaUt.uto_mile_pts(i)
		if not io and pt >= punti:
			io = true
			_corpo_scroll.add_child(TemaPixel.etichetta("Tu: %d punti" % pt, 16, TemaPixel.GOOD))
		var disco: DiscoUt
		var testo: String
		if onl.hm:
			var hp: int = EroiUt.ut_hero_mile(i)
			disco = DiscoUt.new(CarteUt.ut_pk_q(hp), str(CarteUt.ut_pack_size(hp, false)), "S")
			testo = "%s · %d eroi" % [EroiUt.ut_hero_pack_name(hp), CarteUt.ut_pack_size(hp, false)]
		else:
			var pk: int = ClassificaUt.uto_mile_pack(i)
			var q: int = CarteUt.ut_pk_q(pk)
			disco = DiscoUt.new(q, str(CarteUt.ut_pack_size(pk, false)), "")
			testo = "%s · %d giocatori + %d accessori%s" % ["Super pacchetto" if q == 6 else PacchettiUt.UT_PQN[q], CarteUt.ut_pack_size(pk, false), CarteUt.ut_pack_size(ClassificaUt.uto_mile_eq(i), false), " · potenziamenti" if i == 1 else ""]
		disco.custom_minimum_size = Vector2(54, 34)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		r.add_child(disco)
		var colonna: VBoxContainer = VBoxContainer.new()
		colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colonna.add_child(TemaPixel.etichetta("%d punti" % punti, 16, TemaPixel.GOOD if i <= presi else (TemaPixel.ACCENT if i == prossimo else TemaPixel.INK)))
		var det: Label = TemaPixel.etichetta(testo, 13, TemaPixel.MUTE)
		det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		colonna.add_child(det)
		r.add_child(colonna)
		r.add_child(TemaPixel.etichetta("✓ ottenuto" if i <= presi else ("mancano %d" % maxi(0, punti - pt) if i == prossimo else ""), 14, TemaPixel.MUTE))
		_corpo_scroll.add_child(r)
	if not io:
		_corpo_scroll.add_child(TemaPixel.etichetta("Tu: %d punti" % pt, 16, TemaPixel.GOOD))
	if presi >= N:
		_corpo_scroll.add_child(TemaPixel.etichetta("Poi un %s ogni %d punti: il prossimo a %d." % [EroiUt.ut_hero_pack_name(EroiUt.ut_hero_mile(presi + 1)) if onl.hm else "Super pacchetto", ClassificaUt.UTO_MILE, ClassificaUt.uto_mile_pts(presi + 1)], 14, TemaPixel.MUTE))


## PWA: il gestore di «urNameOk».
func _conferma_nome() -> void:
	var onl: UtOnline = UtApp.online
	if not onl.p.is_empty():
		_mostra()
		return
	var nm: String = ClassificaUt.uto_name(_nome.text if _nome != null else "")
	if nm.length() < 2:
		onl.msg = "Il nome deve avere almeno 2 lettere."
		_mostra()
		return
	if onl.busy or not onl.configurato():
		return
	onl.busy = true
	onl.msg = "Salvo il nome…"
	_mostra()
	var r: Dictionary = await onl.scegli_nome(nm, UtApp.ut)
	onl.busy = false
	if r["ok"]:
		onl.msg = "Nome salvato: %s." % nm
	elif onl.p.is_empty():
		onl.msg = Firebase.messaggio_errore(r, onl.modo())
	else:
		onl.msg = Firebase.messaggio_errore(r["e"], onl.modo()) if (UtApp.ut["sel"] as Array).size() == 7 else "Nome salvato. Completa la tua squadra per giocare."
	if is_inside_tree():
		_mostra()


## PWA: uoStart(). Cerca un avversario con i tuoi punti e comincia la partita.
func _inizia() -> void:
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	if onl.busy:
		return
	if onl.p.is_empty():
		onl.msg = "Scegli prima il tuo nome."
		_mostra()
		return
	if (ut["sel"] as Array).size() != 7:
		onl.msg = "Servono 7 titolari: completa la tua squadra."
		_mostra()
		return
	_versione_ricerca += 1
	var v: int = _versione_ricerca
	var corrente: Callable = func() -> bool: return v == _versione_ricerca and is_inside_tree()
	onl.busy = true
	onl.msg = "Cerco un avversario con i tuoi punti…"
	_mostra()
	var fine: Callable = func() -> void:
		if v == _versione_ricerca:
			onl.busy = false
			if is_inside_tree():
				_mostra()
	var r: Dictionary = await onl.sincronizza(ut)
	if not corrente.call():
		return
	if not r["ok"]:
		onl.msg = Firebase.messaggio_errore(r["e"], onl.modo())
		fine.call()
		return
	var f: Dictionary = await onl.trova_avversario(corrente, UtApp.rng())
	if not corrente.call():
		return
	if not f["ok"]:
		onl.msg = Firebase.messaggio_errore(f["e"], onl.modo())
		fine.call()
		return
	var o: Variant = f["opp"]
	if o == null and onl.hm:   # Superpoteri senza altri giocatori: una squadra del computer con i suoi eroi
		onl.msg = ""
		var ora: int = onl.ora()
		var bot: Dictionary = {"id": "cpu", "n": "Squadra del computer", "p": int(onl.p["p"]), "pw": UltimateTeam.power(ut), "w": 0, "l": 0, "g": 0}
		_lancia(bot, EroiUt.ut_hero_bot_roster(ut, int(onl.p["p"]), ClassificaUt.UTO_START, "uhbot|%d|%d" % [int(onl.p["p"]), ora], UtApp.rng()))
		return
	if o == null:
		onl.msg = "Non ci sono ancora altri giocatori: invita un amico a creare la sua squadra."
		fine.call()
		return
	var sq: Dictionary = await onl.scarica_squadra(o)
	if not corrente.call():
		return
	if not sq["ok"]:
		onl.msg = Firebase.messaggio_errore(sq["e"], onl.modo())
		fine.call()
		return
	if sq["ros"] == null:
		onl.msg = "La squadra di %s non è valida: riprova e ti abbino a un’altra." % o["n"]
		onl.p["last"] = o["id"]
		onl.salva_profilo()
		fine.call()
		return
	onl.p["last"] = o["id"]
	onl.msg = ""
	_lancia(o, sq["ros"])


## PWA: uoLaunch(o, ros). La partita comincia.
func _lancia(o: Dictionary, ros: Array) -> void:
	UtApp.sfida = {"opp": o, "ros": ros}
	UtApp.online.busy = false
	PartitaApp.ut_attivo = true
	PartitaApp.veloce = {}
	PartitaApp.allenamento_cfg = {}
	PartitaApp.torneo_attivo = false
	PartitaApp.carriera_attiva = false
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")
