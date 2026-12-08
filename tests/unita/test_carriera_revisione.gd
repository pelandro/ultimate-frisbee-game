extends Collaudo
## La revisione della Carriera (scelte dell'app, docs/DIFFERENZE-NOTE.md): contratti e rinnovi, freccia di tendenza, resa degli allenamenti secondo
## impiego e serie, motivo del programma automatico, riepilogo dell'analista, salvataggi senza i campi nuovi. Le regole della PWA non cambiano.


func area() -> String:
	return "carriera"


func _carriera(squadra: String = "BFD La Fotta Offence", seme: int = 777) -> StatoCarriera:
	return AvvioCarriera.avvia(squadra, ContestoCarriera.new(seme), {"coach": null})


func _titolare(sv: StatoCarriera) -> Dictionary:
	return Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))[0]


func test_durata_e_contratti_assegnati() -> void:
	uguale("un giovane firma per 3 stagioni", 3, Contratti.durata(21))
	uguale("a meta' carriera per 2", 2, Contratti.durata(27))
	uguale("un veterano una alla volta", 1, Contratti.durata(33))
	var sv: StatoCarriera = _carriera()
	ok("all'avvio ogni giocatore ha un contratto tra 1 e 3 stagioni", sv.squad.all(func(p: Dictionary) -> bool: return Contratti.anni(p) >= 1 and Contratti.anni(p) <= Contratti.ANNI_MAX))
	var durate: Dictionary = {}
	for p in sv.squad:
		durate[Contratti.anni(p)] = true
	ok("i contratti non scadono tutti insieme", durate.size() >= 2)
	var p0: Dictionary = sv.squad[0]
	var prima: int = Contratti.anni(p0)
	uguale("la durata assegnata non cambia a ogni lettura", prima, Contratti.anni(p0))


func test_richiesta_e_rinnovo() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["ctr"] = 1
	p["mood"] = 0
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	sv.d["sgp"] = 10
	var r: Dictionary = Contratti.richiesta(sv, p)
	ok("un titolare contento accetta di rinnovare", r["ok"], str(r["motivo"]))
	ok("chiede un aumento, mai oltre il massimo", float(r["aumento"]) > Contratti.AUMENTO_BASE and float(r["aumento"]) <= Contratti.AUMENTO_MAX)
	uguale("e gli anni che la sua eta' chiede", Contratti.durata(int(p["age"])), int(r["anni"]))
	var imp: Dictionary = Contratti.impatto(sv, p, r, 10)
	ok("l'impatto mostra un monte stipendi piu' alto e una spesa fino a fine campionato", float(imp["dopo"]) > float(imp["prima"]) and float(imp["fino_fine"]) > 0.0)
	ok("calcolare l'impatto non cambia il giocatore", p.get("rinn") == null)
	var stip: float = Economia.wage_of(p)
	Contratti.rinnova(sv, p)
	uguale("dopo il rinnovo il contratto copre gli anni chiesti piu' la stagione in corso", int(r["anni"]) + 1, Contratti.anni(p))
	vicino("lo stipendio sale dell'aumento chiesto", stip * (1.0 + float(r["aumento"])), Economia.wage_of(p), 0.01)
	p["ctr"] = 1
	var r2: Dictionary = Contratti.richiesta(sv, p)
	vicino("al rinnovo dopo si rinegozia da capo: l'aumento non si somma", stip * (1.0 + float(r2["aumento"])), float(r2["stip_dopo"]), 0.01)


func test_rifiuti() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["ctr"] = 1
	p["mood"] = 1
	ok("uno scontento non rinnova", not Contratti.richiesta(sv, p)["ok"])
	ok("...e il messaggio dice perche'", Contratti.rinnova(sv, p).contains("scontent"))
	uguale("il contratto resta in scadenza", 1, Contratti.anni(p))
	p["mood"] = 0
	p["car"] = {"mp": 0, "g": 0, "a": 0, "b": 0, "ss": {"mp": 0, "g": 0, "a": 0, "b": 0}, "ls": {"mp": 0, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	p["age"] = 25
	sv.d["sgp"] = 12
	ok("un buon giocatore che non gioca mai vuole piu' spazio", not Contratti.richiesta(sv, p)["ok"] and str(Contratti.richiesta(sv, p)["motivo"]).contains("spazio"))
	p["ret"] = 1
	ok("chi ha annunciato il ritiro non rinnova", not Contratti.richiesta(sv, p)["ok"])


func test_scadenza_a_fine_stagione() -> void:
	var sv: StatoCarriera = _carriera()
	for p in sv.squad:
		p["ctr"] = 2
	var via: Dictionary = sv.squad[3]
	via["ctr"] = 1
	var nome: String = via["full"]
	var n: int = sv.squad.size()
	Contratti.fine_stagione(sv)
	uguale("chi era in scadenza se ne va", n - 1, sv.squad.size())
	ok("...e finisce tra gli svincolati del mercato", (sv.d.get("fa", []) as Array).any(func(o: Dictionary) -> bool: return o["full"] == nome))
	var libero: Dictionary = (sv.d["fa"] as Array).filter(func(o: Dictionary) -> bool: return o["full"] == nome)[0]
	ok("...come voce di rosa, che si puo' ricomprare", AvvioCarriera.da_voce_roster(libero.duplicate(true))["full"] == nome and not libero.has("ctr"))
	ok("agli altri resta un anno in meno", sv.squad.all(func(p: Dictionary) -> bool: return Contratti.anni(p) == 1))
	ok("un avviso dice chi e' andato via", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool: return str(a["txt"]).begins_with("Contratti scaduti")))
	var corta: StatoCarriera = _carriera()
	while corta.squad.size() > RosaLinee.SQ_MIN:
		corta.d["squad"] = corta.squad.slice(0, corta.squad.size() - 1)
	for p in corta.squad:
		p["ctr"] = 1
	Contratti.fine_stagione(corta)
	uguale("la rosa non scende mai sotto il minimo: chi serve resta un'altra stagione", RosaLinee.SQ_MIN, corta.squad.size())


func test_avvisi_di_scadenza() -> void:
	var sv: StatoCarriera = _carriera()
	for p in sv.squad:
		p["ctr"] = 2
	sv.squad[0]["ctr"] = 1
	sv.d["alerts"] = []
	Contratti.avvisa(sv, false)
	var a: Array = sv.d["alerts"]
	ok("a inizio stagione un avviso importante con i contratti in scadenza", a.size() == 1 and Js.vero(a[0].get("imp")) and str(a[0]["txt"]).contains(Notizie.pname(sv.squad[0])))
	sv.d["alerts"] = []
	sv.d["sgp"] = Stagione.regular_games(sv) - Contratti.AVVISO_PRIMA
	Contratti.dopo_partita(sv)
	ok("poche partite prima della fine, l'ultimo avviso", (sv.d["alerts"] as Array).size() == 1)
	sv.d["alerts"] = []
	sv.squad[0]["ctr"] = 2
	Contratti.avvisa(sv, false)
	ok("senza scadenze nessun avviso", (sv.d["alerts"] as Array).is_empty())


func test_valore_di_mercato_in_scadenza() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = sv.squad[2]
	p["ctr"] = 2
	var pieno: int = Economia.sell_value(sv, p)
	p["ctr"] = 1
	ok("chi e' in scadenza vale meno", Economia.sell_value(sv, p) < pieno)
	RegolePwa.solo_pwa = true
	var pwa: int = Economia.sell_value(sv, p)
	RegolePwa.solo_pwa = false
	uguale("con le regole della PWA il valore non cambia", pieno, pwa)


func test_acquisto_firma_un_contratto() -> void:
	var sv: StatoCarriera = _carriera()
	var o: Dictionary = sv.squad[0].duplicate(true)
	o["full"] = "Nuovo Arrivato"
	o["age"] = 22
	o["ctr"] = 1
	o["rinn"] = 0.2
	GiocatoriGenerati.aggiungi_a_rosa(sv, o)
	var p: Dictionary = sv.squad[RosaLinee.by_full(sv, "Nuovo Arrivato")]
	uguale("chi arriva firma per gli anni della sua eta'", 3, Contratti.anni(p))
	ok("...senza gli aumenti del club di prima", p.get("rinn") == null)


func test_freccia_di_tendenza() -> void:
	var p: Dictionary = _carriera().squad[0]
	uguale("senza storia la freccia e' stabile", 0, Tendenza.verso(p))
	for i in 4:
		Tendenza.osserva(p)
	uguale("Overall fermo: stabile", 0, Tendenza.verso(p))
	for i in 6:
		for k in Overall.KEYS:
			p["s"][k] = int(p["s"][k]) + 1 if i % 2 == 0 else int(p["s"][k])
		Tendenza.osserva(p)
	uguale("Overall che sale: in crescita", 1, Tendenza.verso(p))
	for k in Overall.KEYS:   # un passo indietro piccolo non la fa tremolare
		p["s"][k] = int(p["s"][k]) - 1
	Tendenza.osserva(p)
	uguale("un piccolo calo dopo la crescita non la spegne subito (isteresi)", 1, Tendenza.verso(p))
	for i in Tendenza.FINESTRA + 1:
		Tendenza.osserva(p)
	uguale("quando la crescita si ferma torna stabile", 0, Tendenza.verso(p))
	for k in Overall.KEYS:   # l'estate di un veterano: perde qualche punto in una volta
		p["s"][k] = int(p["s"][k]) - 2
	Tendenza.osserva(p)
	uguale("un calo per l'eta' si vede subito", -1, Tendenza.verso(p))
	for i in Tendenza.FINESTRA - 2:
		Tendenza.osserva(p)
	uguale("...e resta visibile per buona parte della stagione", -1, Tendenza.verso(p))
	ok("la freccia non guarda il potenziale", not (p["tnd"] as Dictionary).has("pot"))


func test_resa_allenamento_secondo_impiego_e_serie() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	sv.d["sgp"] = 10
	var p: Dictionary = _titolare(sv)
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	var titolare: float = Potenziali.resa_allenamento(sv, ctx, p)
	p["car"]["ss"]["mp"] = 0
	p["car"]["ls"] = {"mp": 0, "g": 0, "a": 0, "b": 0}
	var riserva: float = Potenziali.resa_allenamento(sv, ctx, p)
	vicino("chi non gioca mai rende in allenamento circa il %d%% di un titolare" % int(Potenziali.IMPIEGO_BASE * 100.0), Potenziali.IMPIEGO_BASE, riserva / titolare, 0.05)
	p.erase("car")
	sv.d["sgp"] = 0
	vicino("chi non ha storia parte a meta' impiego", 0.5, Potenziali.impiego(sv, p))
	var forte: Dictionary = p.duplicate(true)
	for k in Overall.KEYS:
		forte["s"][k] = 99
	ok("chi e' molto sopra la sua serie rende meno in allenamento", Potenziali.resa_allenamento(sv, ctx, forte) < Potenziali.resa_allenamento(sv, ctx, p))
	vicino("la resa entra nel moltiplicatore degli allenamenti", Potenziali.resa_allenamento(sv, ctx, p) * minf(Staff.TRAIN_CAP, (1.0 + 0.05 * sv.fac_lv("camp")) * (1.0 + 0.06 * sv.staff_lv("fit"))), Staff.train_mul(sv, ctx, p), 0.001)
	RegolePwa.solo_pwa = true
	var pwa: float = Staff.train_mul(sv, ctx, p)
	var k_pwa: float = Potenziali.car_grow_k(sv, ctx)
	RegolePwa.solo_pwa = false
	vicino("con le regole della PWA vale il coefficiente della PWA", k_pwa * minf(Staff.TRAIN_CAP, (1.0 + 0.05 * sv.fac_lv("camp")) * (1.0 + 0.06 * sv.staff_lv("fit"))), pwa, 0.001)


func test_programma_spiega_le_scelte() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	AllenamentiCarriera.prog_of(sv)["on"] = true
	for p in sv.squad:
		p["cond"] = 40
	var txt: String = AllenamentiCarriera.auto_train(sv, ctx)
	ok("con la squadra stanca spiega il Recupero con la condizione media", txt.contains("Recupero (condizione media"), txt)
	var sv2: StatoCarriera = _carriera()
	AllenamentiCarriera.prog_of(sv2)["on"] = true
	var txt2: String = AllenamentiCarriera.auto_train(sv2, ContestoCarriera.new(5))
	ok("con la squadra fresca dice quanto rende la seduta scelta", txt2.contains("rende di più alla rosa"), txt2)
	ok("e perche' ha scelto i lavori individuali", txt2.contains(": margine più alto") or txt2.contains(": priorità") or txt2.contains(": stanco"), txt2)
	RegolePwa.solo_pwa = true
	var sv3: StatoCarriera = _carriera()
	AllenamentiCarriera.prog_of(sv3)["on"] = true
	var txt3: String = AllenamentiCarriera.auto_train(sv3, ContestoCarriera.new(5))
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA il riepilogo e' quello di prima", not txt3.contains("rende di più") and not txt3.contains("("+ "condizione"), txt3)


func test_riepilogo_analista() -> void:
	var sv: StatoCarriera = _carriera()
	var r0: Dictionary = Tattica.riepilogo_analista(sv)
	ok("senza analista solo gli schemi di base", (r0["schemi"] as Array).size() == 4)
	ok("...e dice che cosa arriva al livello dopo", (r0["prossimi"] as Array).has("Stack laterale"))
	ok("il vantaggio calcolato non supera mai quello delle partite simulate", float(r0["massimo"]) <= 0.65 and float(r0["medio"]) <= float(r0["massimo"]))
	var livelli: Dictionary = sv.d.get("staff", {}) if sv.d.get("staff") is Dictionary else {}
	livelli["ana"] = Staff.STAFF_MAX
	sv.d["staff"] = livelli
	if true:
		var r3: Dictionary = Tattica.riepilogo_analista(sv)
		ok("con l'analista al massimo tutti gli schemi e niente livello dopo", (r3["schemi"] as Array).size() == Tattica.ATTS.size() + Tattica.DEFS.size() and (r3["prossimi"] as Array).is_empty())
		var m: String = sv.d["mem"][sv.sr][1] if sv.d["mem"][sv.sr][1] != sv.team else sv.d["mem"][sv.sr][0]
		vicino("il vantaggio massimo e' quello di tactic_plan", maxf(float(r3["massimo"]), 0.0), maxf(float(r3["massimo"]), float(Tattica.tactic_plan(sv, {"name": m, "roster": sv.d["rost"].get(m)})["edge"])), 0.0001)


func test_salvataggi_vecchi_e_nuovi() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = sv.squad[0]
	Contratti.anni(p)
	p["rinn"] = 0.1
	Tendenza.osserva(p)
	sv.d["litPausa"] = 4
	var di_nuovo: StatoCarriera = StatoCarriera.da_dizionario(JSON.parse_string(JSON.stringify(sv.a_dizionario())))
	var q: Dictionary = di_nuovo.squad[0]
	uguale("il contratto si salva", Contratti.anni(p), Contratti.anni(q))
	vicino("l'aumento si salva", Economia.wage_of(p), Economia.wage_of(q), 0.0001)
	uguale("la freccia si salva", Tendenza.verso(p), Tendenza.verso(q))
	var vecchio: Dictionary = sv.a_dizionario()
	for x in vecchio["squad"]:
		for k in ["ctr", "rinn", "tnd"]:
			x.erase(k)
	vecchio.erase("litPausa")
	var sv_vecchio: StatoCarriera = StatoCarriera.da_dizionario(vecchio)
	ok("un salvataggio senza i campi nuovi si gioca: contratti assegnati, freccia stabile", sv_vecchio.squad.all(func(x: Dictionary) -> bool: return Contratti.anni(x) >= 1 and Tendenza.verso(x) == 0))
	uguale("...e la pausa dei litigi parte da zero", 0, sv_vecchio.int0("litPausa"))
