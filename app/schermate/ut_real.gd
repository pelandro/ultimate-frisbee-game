class_name SchermataUtReal
extends GuscioSchermata
## Real player e Superpoteri (PWA: schermata «utReal», renderUtReal, 04-ut-online.js): il nome (si sceglie una volta sola), i punti e la divisione, la stagione del mese, «Inizia partita» (cerca un avversario con punti
## vicini, scarica la sua squadra e la fa giocare all'IA), la squadra, gli eroi (Superpoteri), l'equipaggiamento, la classifica, il Negozio, gli obiettivi e i traguardi di punti.
## Senza connessione il resto del gioco funziona come sempre; i risultati restano in coda e partono al ritorno della rete.

static var _ultimo_riallineamento: int = 0
var _versione_ricerca: int = 0
var _nome: LineEdit
var _sinistra: VBoxContainer


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	if not (UtApp.ut["packs"] as Array).is_empty():   # i pacchetti arrivati (traguardi, Negozio) si aprono subito
		UtPacchetto.indietro = "res://app/schermate/ut_real.tscn"
		Navigazione.apri.call_deferred("res://app/schermate/ut_pacchetto.tscn")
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
		info = "%s · %s · ★ %d · Vittorie %d · Sconfitte %d" % [p["name"], ClassificaUt.uto_div_name(int(ClassificaUt.uto_div(int(p["p"]))["n"])), int(p["p"]), int(p["w"]), int(p["l"])]
		if ha:
			info += " · Forza: %d" % UltimateTeam.power(ut)
		if not (ut["col"] as Array).is_empty():
			info += " · %s %d · ◆ %d" % [TraduzioneGioco.MONETA, int(ut["coins"]), int(ut["eq"]["gemme"])]
	else:
		info = "Scegli il tuo nome per cominciare: lo vedranno gli altri giocatori. Si sceglie una volta sola."
	_etichetta(info, 16, TemaPixel.INK)
	if not p.is_empty() and onl.stagioni_attive() and str(p["s"]) != "":
		var sg: int = int(p["sg"])
		var resta: int = onl_giorni_alla_fine()
		_etichetta("Stagione: %s · finisce %s · partite della stagione: %d%s · record: ★ %d" % [ClassificaUt.uto_season_name(p["s"]), "oggi" if resta <= 1 else "tra %d giorni" % resta, sg,
				(" (ne servono %d per la classifica)" % ClassificaUt.UTO_SEASON_G) if sg < ClassificaUt.UTO_SEASON_G else "", maxi(int(p["b"]), int(p["p"]))], 15, Color("#c9d6ea"))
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
	var colonne: HFlowContainer = HFlowContainer.new()   # PWA: .urcols, i pulsanti a sinistra e i traguardi a destra
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("h_separation", 14)
	scorri.add_child(colonne)
	_sinistra = VBoxContainer.new()
	_sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sinistra.custom_minimum_size.x = 300
	_sinistra.add_theme_constant_override("separation", 5)
	colonne.add_child(_sinistra)
	var gioca: SchedaScelta = _tasto("gioca", "disco", "Inizia partita", "Serve internet" if rete_ko else ((("Gioca con la squadra di Sfide online: prima completala lì (7 titolari)" if onl.hm else "Prima completa la tua squadra (7 titolari)") if not ha else "Contro un giocatore con punti simili ai tuoi")), true)
	gioca.disabled = spento or p.is_empty() or not ha or onl.busy or rete_ko
	gioca.pressed.connect(_inizia)
	var ha_carte: bool = not (ut["col"] as Array).is_empty()
	if ha_carte:
		_vai("squadra", "roster", "La tua squadra", "%d giocatori · titolari %d/7" % [(ut["col"] as Array).size(), (ut["sel"] as Array).size()], "res://app/schermate/ut_squadra.tscn")
		if onl.hm:
			_vai("eroi", "fulmine", "Eroi", "Collezione e abilità", "res://app/schermate/ut_eroi.tscn")
		var n_acc: int = _accessori(ut)
		_vai("equipaggiamento", "maglia", "Equipaggiamento", ("%d accessori" % n_acc) if n_acc > 0 else "Accessori", "res://app/schermate/ut_equipaggiamento.tscn")
	var cl: SchedaScelta = _vai("classifica", "coppa", "Classifica", "I migliori giocatori online", "res://app/schermate/ut_classifica.tscn")
	cl.disabled = spento or rete_ko
	if not p.is_empty() and not onl.hm and not spento:
		_obiettivi()
	var destra: VBoxContainer = VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.custom_minimum_size.x = 300
	destra.add_theme_constant_override("separation", 5)
	colonne.add_child(destra)
	_traguardi(destra)
	if ha_carte:
		_negozio_e_premi(destra)
	var testo: String = "Nessuna connessione: %s ha bisogno di internet. Il resto del gioco funziona anche offline." % onl.modo() if (rete_ko and onl.msg == "") else (onl.msg if onl.msg != "" else ("Risultato in attesa di sincronizzazione." if (not p.is_empty() and p["dirty"]) else ""))
	if testo != "":
		_destra_testo(destra, testo, TemaPixel.ACCENT)


func _negozio_e_premi(destra: VBoxContainer) -> void:
	var negozio: Button = TemaPixel.pulsante("Negozio", "sec")
	negozio.name = "negozio"
	negozio.add_theme_font_size_override("font_size", 17)
	negozio.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	negozio.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/ut_negozio.tscn"))
	destra.add_child(negozio)
	_destra_testo(destra, Traduttore.tr_testo("%s Vittoria +%d (bonus fino a +%d), sconfitta +%d") % [TraduzioneGioco.MONETA, ClassificaUt.UTO_COIN_W, int(ClassificaUt.UTO_UPSET[0][1]), ClassificaUt.UTO_COIN_L], TemaPixel.MUTE)
	_destra_testo(destra, Traduttore.tr_testo("◆ Vittoria +%d, sconfitta +%d") % [EquipaggiamentoUt.GEMME_VITTORIA, EquipaggiamentoUt.GEMME_SCONFITTA], TemaPixel.MUTE)


func _destra_testo(destra: VBoxContainer, testo: String, colore: Color) -> void:
	var l: Label = TemaPixel.etichetta(testo, 14, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	destra.add_child(l)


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


## I pulsanti grandi con il disegno (PWA: .hbtn).
func _tasto(nome: String, disegno: String, titolo: String, sotto: String, principale: bool) -> SchedaScelta:
	var t: SchedaScelta = RiquadriCasa.tasto(nome, disegno, titolo, sotto, principale, false, 46.0)
	_sinistra.add_child(t)
	return t


func _vai(nome: String, disegno: String, titolo: String, sotto: String, scena: String) -> SchedaScelta:
	var b: SchedaScelta = _tasto(nome, disegno, titolo, sotto, false)
	b.pressed.connect(func() -> void: Navigazione.apri(scena))
	return b


## PWA: renderObj. Gli obiettivi di oggi e della settimana.
func _obiettivi() -> void:
	var st: Dictionary = UtApp.online.obiettivi_aggiornati()
	for per in [["d", "Obiettivi di oggi"], ["w", "Della settimana"]]:
		_sinistra.add_child(_intestazione_pixel(per[1]))
		for o in ClassificaUt.UTO_OBJ:
			if o[1] != per[0]:
				continue
			var v: int = mini(int(o[3]), int(st["c"].get(o[0], 0)))
			var fatto: bool = Js.vero(st["r"].get(o[0]))
			var r: HBoxContainer = HBoxContainer.new()
			var t: Label = TemaPixel.etichetta(str(o[5]), 15, TemaPixel.GOOD if fatto else TemaPixel.INK)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(t)
			var barra: ProgressBar = ProgressBar.new()   # la barretta del progresso
			barra.show_percentage = false
			barra.custom_minimum_size = Vector2(64, 8)
			barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			barra.max_value = int(o[3])
			barra.value = int(o[3]) if fatto else v
			barra.add_theme_stylebox_override("background", TemaPixel.riquadro(Color(1, 1, 1, 0.14), Color.BLACK, 0, Vector2.ZERO))
			barra.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD, TemaPixel.GOOD, 0, Vector2.ZERO))
			r.add_child(barra)
			r.add_child(TemaPixel.etichetta("✓" if fatto else "%d/%d" % [v, int(o[3])], 15, TemaPixel.GOOD if fatto else TemaPixel.MUTE))
			r.add_child(TemaPixel.etichetta("  +%d" % int(o[4]), 15, TemaPixel.ACCENT))
			_sinistra.add_child(r)


func _intestazione_pixel(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 10, TemaPixel.ACCENT, true)
	l.uppercase = true
	return l


## PWA: renderMiles. Il riquadro dei traguardi di punti, dal piu' alto in cima; il segno «Tu» sta tra l'ultimo raggiunto e il prossimo.
func _traguardi(dove: Container) -> void:
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	var pt: int = int(onl.p["p"]) if not onl.p.is_empty() else ClassificaUt.UTO_START
	var presi: int = int(ut.get("ms", 0))
	var N: int = ClassificaUt.UTO_MILE_PK.size()
	var prossimo: int = presi + 1
	var riquadro: PanelContainer = PanelContainer.new()   # PWA: .urm
	riquadro.name = "traguardi"
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), Color.WHITE, 3, Vector2(8, 5))
	stile.shadow_color = Color.BLACK
	stile.shadow_size = 1
	stile.shadow_offset = Vector2(4, 4)
	riquadro.add_theme_stylebox_override("panel", stile)
	riquadro.custom_minimum_size.x = 300
	riquadro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riquadro.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dove.add_child(riquadro)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 1)
	riquadro.add_child(lista)
	lista.add_child(_intestazione_pixel("Traguardi"))
	var io: bool = false
	for i in range(N, 0, -1):
		var punti: int = ClassificaUt.uto_mile_pts(i)
		if not io and pt >= punti:
			io = true
			lista.add_child(_segno_tu(pt))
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
		lista.add_child(_traguardo(disco, punti, testo, "done" if i <= presi else ("next" if i == prossimo else ""), maxi(0, punti - pt)))
	if not io:
		lista.add_child(_segno_tu(pt))
	if presi >= N:
		var poi: Label = TemaPixel.etichetta("Poi un %s ogni %d punti: il prossimo a %d." % [EroiUt.ut_hero_pack_name(EroiUt.ut_hero_mile(presi + 1)) if onl.hm else "Super pacchetto", ClassificaUt.UTO_MILE, ClassificaUt.uto_mile_pts(presi + 1)], 13, TemaPixel.MUTE)
		poi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lista.add_child(poi)


## PWA: .urmr. `stato`: "done" ottenuto, "next" il prossimo, "" lontano.
func _traguardo(disco: DiscoUt, punti: int, testo: String, stato: String, mancano: int) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(1.0, 214 / 255.0, 64 / 255.0, 0.12) if stato == "next" else Color(0, 0, 0, 0), TemaPixel.ACCENT if stato == "next" else Color(0, 0, 0, 0), 3, Vector2(6, 1)))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	disco.custom_minimum_size = Vector2(46, 29)
	disco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(disco)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	colonna.add_theme_constant_override("separation", -4)
	r.add_child(colonna)
	colonna.add_child(TemaPixel.etichetta("%d punti ★" % punti, 16, TemaPixel.INK))
	var det: Label = TemaPixel.etichetta(testo, 13, Color("#dde6f1"))
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_theme_constant_override("line_spacing", -4)
	colonna.add_child(det)
	if stato != "":
		var segno: Label = TemaPixel.etichetta("✓ ottenuto" if stato == "done" else "mancano %d" % mancano, 14, Color("#3ddc97") if stato == "done" else TemaPixel.ACCENT)
		segno.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.add_child(segno)
	else:
		p.modulate.a = 0.5
	return p


## PWA: .urmy, la riga «Tu» tra le due sbarrette.
func _segno_tu(pt: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var testo: Label = TemaPixel.etichetta("Tu: %d punti ★" % pt, 14, TemaPixel.ACCENT)
	testo.autowrap_mode = TextServer.AUTOWRAP_OFF
	for i in 2:
		var barra: ColorRect = ColorRect.new()
		barra.color = TemaPixel.ACCENT
		barra.custom_minimum_size = Vector2(14, 3)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i == 1:
			barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(barra)
		if i == 0:
			r.add_child(testo)
	return r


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
	if Navigazione.sta_aprendo(Navigazione.PARTITA):
		return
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
	UtApp.online.busy = false
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		UtApp.sfida = {"opp": o, "ros": ros}
		PartitaApp.ut_attivo = true
		PartitaApp.veloce = {}
		PartitaApp.allenamento_cfg = {}
		PartitaApp.torneo_attivo = false
		PartitaApp.carriera_attiva = false
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1)
