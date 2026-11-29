class_name SuitePassiRegole
extends SuiteBase
## Passi della suite: regole e ritmo (stabilita', durata, timeout, livelli dell'IA, poser, prestazioni, ripresa, salto, Cambia tutti e 7). PWA: 14-test.js.

func _p_stabilita() -> Array:
	var t0: float = _ora()
	var lista: Array = run(ros(62, "a"), ros(62, "b"), n)
	base = lista
	ms = (_ora() - t0) / n
	var thr: float = _media(lista, func(m: Dictionary) -> float: return m["st"]["thr"][0] + m["st"]["thr"][1])
	var cmp: float = _media(lista, func(m: Dictionary) -> float: return m["st"]["cmp"][0] + m["st"]["cmp"][1]) / thr
	var to: float = _media(lista, func(m: Dictionary) -> float: return m["st"]["to"][0] + m["st"]["to"][1])
	var lose: float = _media(lista, func(m: Dictionary) -> float: return minf(m["score"][0], m["score"][1]))
	var hold: float = _media(lista, func(m: Dictionary) -> float: return float(m["hold"]) / maxf(1.0, m["pts"]))
	var tutti: Array = []
	for m in lista:
		tutti.append_array(m["ptT"])
	var pt_t: float = avg(tutti)
	var rev: float = _somma(lista, func(m: Dictionary) -> float: return m["rev"]) / maxf(1.0, _somma(lista, func(m: Dictionary) -> float: return m["revT"]) / 60.0)
	var lane: float = _somma(lista, func(m: Dictionary) -> float: return m["lane"]) / maxf(1.0, _somma(lista, func(m: Dictionary) -> float: return m["laneT"]))
	var htol: float = 2.6 * sqrt(0.25 / maxf(1.0, _somma(lista, func(m: Dictionary) -> float: return m["pts"])))   # con poche mete il caso pesa
	var bad: int = 0
	for m in lista:
		if m["stuck"] or m["nan"] > 0 or maxf(m["score"][0], m["score"][1]) != Campo.MATCH_TARGET or minf(m["score"][0], m["score"][1]) >= Campo.MATCH_TARGET:
			bad += 1
	return [row("Partite concluse senza blocchi né errori numerici", "%d su %d" % [n - bad, n], bad == 0),
		row("Regole del punteggio: si vince a %d" % Campo.MATCH_TARGET, "media sconfitta " + fx(lose, 1), lose >= 1.5 and lose <= 6.2, "attesa tra 1,5 e 6,2"),
		row("Lanci completati", pc(cmp), cmp >= 0.74 and cmp <= 0.93, "attesa tra 74% e 93%"),
		row("Turnover a partita", fx(to, 1), to >= 6.0 and to <= 24.0, "attesa tra 6 e 24"),
		row("Mete segnate da chi riceve il pull", pc(hold), hold >= 0.38 - htol and hold <= 0.8 + htol, "attesa tra 38% e 80%, con un margine di " + pc(htol) + " per il numero di mete giocate"),
		row("Durata media di una meta", fx(pt_t, 0) + " s", pt_t >= 10.0 and pt_t <= 60.0, "attesa tra 10 e 60 secondi"),
		row("Ripensamenti: inversioni di corsa di un attaccante senza disco, ogni minuto", fx(rev, 1), rev <= REV_MAX, "meno di " + Js.stringa(REV_MAX) + ": chi parte per uno scatto lo porta a termine"),
		row("Linee di passaggio verso chi taglia chiuse da un compagno", pc(lane), lane <= LANE_MAX, "al massimo " + pc(LANE_MAX) + ": chi finisce un taglio a vuoto esce di lato (taglio a liberare)")]


func _p_durata() -> Array:
	# partita Competitiva (11 punti): finisce a 11, half time al sesto punto, esperienza per partita vicina a quella di una partita ai 7
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	var k: int = maxi(8, n)
	var lista: Array = run(ra, rb, k, {"len": 11})
	var end_ok: bool = true
	var half_ok: bool = true
	for m in lista:
		if not (maxf(m["score"][0], m["score"][1]) == 11.0 and minf(m["score"][0], m["score"][1]) < 11.0 and not m["stuck"] and m["nan"] == 0):
			end_ok = false
		if m["halfAt"] != 6:
			half_ok = false
	var xp_l: float = _media(lista, func(m: Dictionary) -> float: return m["xp"])
	var xp7: float = _media(base, func(m: Dictionary) -> float: return m["xp"]) if base != null else xp_l
	# partite simulate: stessa durata, e chi e' piu' forte vince piu' spesso su una partita lunga (meno caso)
	var w7: int = 0
	var w15: int = 0
	for i in 4000:
		if PartiteSimulate.sim_match(sim.rng, 64.0, 60.0, 0, 7)["a"] == 7:
			w7 += 1
		var r: Dictionary = PartiteSimulate.sim_match(sim.rng, 64.0, 60.0, 0, 15)
		if r["a"] == 15:
			w15 += 1
	var sim11: Dictionary = PartiteSimulate.sim_match(sim.rng, 60.0, 60.0, 0, 11)
	var sim_ok: bool = maxi(sim11["a"], sim11["b"]) == 11 and mini(sim11["a"], sim11["b"]) < 11
	return [row("Partita Competitiva: si chiude a 11 e l’half time arriva al sesto punto", "sì" if (end_ok and half_ok) else "no", end_ok and half_ok),
		row("Esperienza di una partita agli 11 e ai 7", fx(xp_l, 1) + " e " + fx(xp7, 1), xp_l >= xp7 * 0.7 and xp_l <= xp7 * 1.35, "le partite lunghe non fanno crescere di più"),
		row("Partite simulate: agli 11 finiscono a 11; +4 di forza vince ai 7 e ai 15", ("sì" if sim_ok else "no") + "; " + pc(w7 / 4000.0) + " e " + pc(w15 / 4000.0), sim_ok and w15 > w7, "la partita lunga premia di più la squadra più forte")]


func _p_timeout() -> Array:
	var g: StatoPartita = sim.g
	prepara(ros(62, "a"), ros(62, "b"))
	sim.prep.apply_form()
	g.start_rec = 0.0
	g.next_rec = 0.0
	sim.schier.start_point(0)
	var c: int = 0
	while c < 60 * 120 and not (g.mode == "play" and g.holder != null and g.holder.t == 0 and g.hold_t > 1.0 and g.flight == null and g.walk == null):
		c += 1
		update()
	var ok0: bool = sim.tmo.can_timeout(0)
	var ok1: bool = sim.tmo.can_timeout(1)
	g.stall_t = 7.6
	for p in sim.t[0]:
		p.st = 60.0
	var lb_before: Variant = sim.tmo.situation_label(g.holder, 8)
	var r1: bool = sim.tmo.call_timeout(0)
	var st1: float = g.stall_t
	var en: bool = true
	for p in sim.t[0]:
		if p.st != 60.0 + Timeout.TMO_REST:
			en = false
	var r2: bool = sim.tmo.call_timeout(0)
	var tt: float = g.target - 1.0
	g.score = [tt, tt]
	var uni: Variant = sim.tmo.situation_label(g.holder, 0)
	var last_t: Variant = sim.tmo.situation_label(g.holder, 9)
	g.score = [0, 0]
	var tutto: bool = ok0 and not ok1 and r1 and not r2 and st1 == 0.0 and en
	return [row("Timeout: si puo’ chiamare con il disco in mano, una sola volta; lo stall riparte da zero e la squadra recupera", "sì" if tutto else "no", tutto, "uno a partita, solo per chi ha il disco"),
		row("Etichetta della situazione sopra il portatore", (lb_before["txt"] if lb_before != null else "-") + ", " + (uni["txt"] if uni != null else "-") + ", " + (last_t["txt"] if last_t != null else "-"),
			lb_before != null and lb_before["txt"] == "STALL 8" and uni == null and last_t != null and last_t["txt"] == "ULTIMO LANCIO")]


func _p_livelli() -> Array:
	# 4 livelli (Facile, Medio, Difficile, Estrema): il comportamento migliora a ogni passo e ogni livello aggiunge un bonus alle statistiche dei 7 avversari
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	var mean: Callable = func() -> float:
		var t: float = 0.0
		for q in sim.t[1]:
			var s: float = 0.0
			for k in Campo.KEYS:
				s += q.s[k]
			t += s / Campo.KEYS.size()
		return t / sim.t[1].size()
	var gain: Array = []
	for pl in Punto.DIFF_PLUS:
		sim.prep.set_squad(ra)
		sim.prep.apply_roster(rb)
		var m0: float = mean.call()
		sim.prep.opp_boost(pl)
		gain.append(mean.call() - m0)
	var up: Callable = func(k: String, d: int) -> bool:
		for i in range(1, Punto.DIFF_AI.size()):
			var a: float = Punto.DIFF_AI[i][k]
			var b: float = Punto.DIFF_AI[i - 1][k]
			if not (a >= b if d > 0 else a <= b):
				return false
		return true
	var plus_ok: bool = Punto.DIFF_PLUS.size() == 4
	for i in Punto.DIFF_PLUS.size():
		if (i == 0 and Punto.DIFF_PLUS[i] != 0) or (i > 0 and not Punto.DIFF_PLUS[i] > Punto.DIFF_PLUS[i - 1]):
			plus_ok = false
	var beh: bool = Punto.DIFF_AI.size() == 4 and up.call("smart", 1) and up.call("react", -1) and up.call("mark", -1) and up.call("sprint", 1) and plus_ok
	var ok_g: bool = true
	var testi: Array = []
	var attesi: Array = []
	for i in gain.size():
		if absf(gain[i] - Punto.DIFF_PLUS[i]) > 0.35:
			ok_g = false
		testi.append("+" + fx(gain[i], 1))
		attesi.append("+" + Js.stringa(Punto.DIFF_PLUS[i]))
	sim.g.opp_plus = 0.0
	return [row("Livelli dell’IA: quattro, con attenzione, reazione, marcatura e scatto che crescono a ogni passo", "%d livelli" % Punto.DIFF_AI.size(), beh, "Facile, Medio, Difficile, Estrema"),
		row("Bonus di statistiche agli avversari per livello (Facile, Medio, Difficile, Estrema)", ", ".join(PackedStringArray(testi)), ok_g, ", ".join(PackedStringArray(attesi)) + " alla media dei 7 in campo")]


func _p_poser() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	sim.prep.set_squad(ros(62, "a"))
	sim.prep.apply_roster(ros(62, "b"))
	sim.prep.new_game()
	sim.schier.place_teams(0)
	var p: GiocatoreSim = t[0][0]
	var q: GiocatoreSim = t[0][1]
	var base_s: Dictionary = p.s
	var b0: Dictionary = base_s.duplicate()
	var tr0: Array = [p.tratto, q.tratto]
	p.tratto = "poser"
	q.tratto = null
	g.holder = p
	g.flight = null
	g.marker = t[1][0]
	var at: Callable = func(st: float) -> void:
		g.stall_t = st
		sim.poser.poser_tick()
	at.call(0.0)
	var z: bool = is_same(p.s, base_s)   # stall a zero: niente cambia
	at.call(5.0)
	var e5: bool = true
	for k in Campo.KEYS:
		if absf(p.s[k] - minf(99.0, b0[k] + 5.0 * Poser.POSER_PT)) >= 1e-9:
			e5 = false
	var sk5: float = sim.lanci.throw_info(p, 1.0, 0.0, 12.0)["skill"]
	at.call(0.0)
	var sk0: float = sim.lanci.throw_info(p, 1.0, 0.0, 12.0)["skill"]
	at.call(30.0)
	var cap: bool = true
	for k in Campo.KEYS:
		if absf(p.s[k] - minf(99.0, b0[k] + Poser.POSER_MAX)) >= 1e-9:
			cap = false
	var own: bool = is_same(base_s, p.pzb)
	for k in Campo.KEYS:
		if base_s[k] != b0[k]:
			own = false   # l'originale non si tocca mai
	g.flight = {}
	sim.poser.poser_tick()
	var flying: bool = is_same(p.s, base_s)   # disco in volo: statistiche di prima
	g.flight = null
	at.call(6.0)
	g.holder = null
	sim.poser.poser_tick()
	var back: bool = is_same(p.s, base_s) and g.pz.is_empty()   # ha lanciato: tornano quelle di prima
	g.holder = q
	g.stall_t = 8.0
	var sq_s: Dictionary = q.s
	sim.poser.poser_tick()
	var other: bool = is_same(q.s, sq_s) and q.pzb == null   # chi non e' Poser non cambia
	g.holder = p
	g.stall_t = 6.0
	sim.poser.poser_tick()
	sim.schier.place_teams(1)
	var rst: bool = is_same(p.s, base_s) and g.pz.is_empty()   # a ogni punto si ricomincia
	g.holder = p
	g.stall_t = 6.0
	sim.poser.poser_tick()
	sim.prep.restore_form()
	var end: bool = is_same(p.s, base_s) or is_same(p.s, p.b)   # a fine partita (restoreForm) anche
	p.s = base_s
	p.pzb = null
	g.pz = []
	g.holder = null
	g.stall_t = 0.0
	g.marker = null
	p.tratto = tr0[0]
	q.tratto = tr0[1]
	return [row("Poser: statistiche invariate a stall 0, +%s a tutte a stall 5, tetto +%s" % [Js.stringa(5.0 * Poser.POSER_PT), Js.stringa(Poser.POSER_MAX)], "sì" if (z and e5 and cap) else "no", z and e5 and cap, "più sale lo stall, più salgono tutte le statistiche"),
		row("Poser: il lancio a stall 5 è più preciso di quello a stall 0 (abilità di lancio)", fx(sk5, 1) + " contro " + fx(sk0, 1), sk5 > sk0 + 3.0, "almeno +3"),
		row("Poser: le statistiche tornano quelle di prima dopo il lancio, a disco in volo, a ogni punto e a fine partita; l’originale non si modifica", "sì" if (own and flying and back and rst and end) else "no", own and flying and back and rst and end),
		row("Chi non è Poser non cambia mai", "sì" if other else "no", other)]


func _p_prestazioni() -> Array:
	var gt: float = _media(base, func(m: Dictionary) -> float: return m["time"]) if base != null else 0.0
	var k: float = gt / maxf(0.001, ms / 1000.0)
	return [row("Velocità di simulazione", Js.stringa(Js.arrotonda(ms)) + " ms a partita (" + Js.stringa(Js.arrotonda(k)) + " volte il tempo reale)", k >= 15.0, "almeno 15 volte")]


func _p_ripresa() -> Array:
	var g: StatoPartita = sim.g
	prepara(ros(62, "a"), ros(62, "b"), false)
	g.auto = false
	sim.schier.place_teams(0)
	g.mode = "play"
	var try_at: Callable = func(x: float, pk: bool) -> Variant:
		g.walk = null
		var q: GiocatoreSim = sim.t[1][2]
		q.x = x
		q.y = 12.0
		sim.prese.turnover(1, x, 12.0, q if pk else null, "", 1)
		return g.walk
	var w1: Variant = try_at.call(Campo.EZ * 0.5, true)
	var w2: Variant = try_at.call(Campo.FIELD_L - Campo.EZ * 0.5, true)
	var w3: Variant = try_at.call(Campo.FIELD_L / 2.0, true)
	var w4: Variant = try_at.call(Campo.EZ * 0.5, false)
	var ok1: bool = w1 != null and w1["line"] != null and absf(w1["line"]["x"] - (Campo.EZ + 0.6)) < 0.01
	var ok2: bool = w2 != null and w2["line"] != null and absf(w2["line"]["x"] - (Campo.FIELD_L - Campo.EZ - 0.6)) < 0.01
	var ok3: bool = w3 == null or w3["line"] == null
	var ok4: bool = w4 != null and w4["line"] != null
	g.walk = null
	var testi: Array = []
	for v in [ok1, ok2, ok3, ok4]:
		testi.append("sì" if v else "no")
	return [row("Turnover dentro una meta (anche con chi raccoglie al volo, come dopo un handblock): si riparte dalla linea di meta", ", ".join(PackedStringArray(testi)), ok1 and ok2 and ok3 and ok4, "nelle due mete sì, a centrocampo no")]


func _p_salto() -> Array:
	var f: Dictionary = {"tx": 30.0, "ty": 18.0}
	var p: Callable = func(x: float, y: float, vx: float, vy: float) -> GiocatoreSim:
		var g0: GiocatoreSim = GiocatoreSim.new()
		g0.x = x
		g0.y = y
		g0.vx = vx
		g0.vy = vy
		return g0
	var still: bool = not sim.prese.jump_run(p.call(30.5, 18.3, 0.5, 0.0), f)
	var run_far: bool = sim.prese.jump_run(p.call(31.0, 18.0, 6.0, 0.0), f)
	var stand: bool = not sim.prese.jump_run(p.call(31.0, 18.0, 0.0, 0.0), f)
	return [row("Chi era vicino al disco salta da fermo, chi arrivava da lontano entra di corsa", ("fermo" if (still and stand) else "no") + ", " + ("in corsa" if run_far else "no"), still and stand and run_far,
		"oltre " + Js.stringa(Prese.JUMP_STILL) + " m " + Js.stringa(Prese.JUMP_LOOK) + " s prima della presa")]


# ---------------------------------------------------------------- passi ancora da portare (in questa sessione)


func _p_cambia7() -> Array:
	var g: StatoPartita = sim.g
	_base(ros(62, "a"), ros(62, "b"))
	g.in_match = true
	sim.schier.place_teams(0)
	var first: Array = sim.rose.lineup_ids()
	var healthy: int = 0
	for p in sim.sq:
		if not (p.inj > 0.0):
			healthy += 1
	# 1) i 7 piu' forti sono in campo: entrano i secondi 7 (nessuno dei primi), con 3 handler e 4 cutter
	var b1: Variant = sim.rose.block_ids(false)
	var out1: bool = b1 != null
	var ruoli: Array = []
	if b1 != null:
		for id in b1:
			if first.has(id):
				out1 = false
			ruoli.append(sim.sq[int(id)].role)
	ruoli = Js.ordina_stabile(ruoli, func(x: String, y: String) -> float: return -1.0 if x < y else (1.0 if x > y else 0.0))   # sort() dei testi: «C» prima di «H»
	var roles: String = "".join(PackedStringArray(ruoli))
	var ovx: Callable = func(p: GiocatoreSim) -> float: return sim.rose.ovr_x(p)
	var top7: Array = sim.rose.pick_seven(sim.sq, ovx).map(func(p: GiocatoreSim) -> int: return p.id)
	var altri: Array = []
	for p in sim.sq:
		if not top7.has(p.id):
			altri.append(p)
	var rest: Array = sim.rose.pick_seven(altri, ovx).map(func(p: GiocatoreSim) -> int: return p.id)
	var ok_second: bool = b1 != null and _insieme(first) == _insieme(top7) and _insieme(b1) == _insieme(rest)
	# 2) premendolo di nuovo tornano i primi 7
	sim.rose.set_lineup(b1)
	var b2: Variant = sim.rose.block_ids(false)
	var ok_back: bool = b2 != null and _insieme(b2) == _insieme(first)
	# 3) un infortunato in panchina non entra; con meno di 7 sani in panchina entrano tutti e restano i migliori
	sim.rose.set_lineup(first.duplicate())
	var hurt: GiocatoreSim = null
	for p in sim.sq:
		if not first.has(p.id):
			hurt = p
			break
	hurt.inj = 2.0
	var b3: Variant = sim.rose.block_ids(true)
	var ok_inj: bool = b3 != null and not b3.has(hurt.id) and b3.size() == 7
	hurt.inj = 0.0
	var bench: Array = []
	for p in sim.sq:
		if not first.has(p.id):
			bench.append(p)
	for p in bench.slice(0, bench.size() - 3):
		p.inj = 1.0
	var b4: Variant = sim.rose.block_ids(false)
	var ok_few: bool = b4 != null and b4.size() == 7
	if ok_few:
		var visti: Dictionary = {}
		for id in b4:
			visti[id] = true
		ok_few = visti.size() == 7
		for p in bench.slice(bench.size() - 3):
			if not b4.has(p.id):
				ok_few = false
	for p in bench:
		p.inj = 0.0
	# 4) senza nessuno in panchina non c'e' niente da cambiare
	var all: Array = sim.sq.duplicate()
	sim.sq.resize(7)
	sim.rose.set_lineup(sim.sq.map(func(p: GiocatoreSim) -> int: return p.id))
	var none: bool = sim.rose.block_ids(false) == null
	sim.sq.clear()
	sim.sq.append_array(all)
	sim.rose.set_lineup(first.duplicate())
	return [row("Cambia tutti e 7: entrano i secondi 7 più forti (3 handler e 4 cutter) e premendolo di nuovo tornano i primi", ("sì" if (ok_second and out1) else "no") + ", " + roles + ", " + ("tornano" if ok_back else "non tornano"), ok_second and out1 and roles == "CCCCHHH" and ok_back and healthy >= 14),
		row("Cambia tutti e 7: salta gli infortunati; con meno di 7 in panchina entrano tutti; senza panchina non fa nulla", ("sì" if ok_inj else "no") + ", " + ("sì" if ok_few else "no") + ", " + ("sì" if none else "no"), ok_inj and ok_few and none)]
