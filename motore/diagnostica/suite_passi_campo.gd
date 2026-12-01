class_name SuitePassiCampo
extends SuitePassiRegole
## Passi della suite: in campo (compagni lontani dal portatore e tuffi, disco fuori, mira e chiamate, gittata e cognomi). PWA: 14-test.js.

func _p_lontani() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	prepara(ros(62, "a"), ros(62, "b"))
	sim.prep.apply_form()
	g.start_rec = 0.0
	g.next_rec = 0.0
	sim.schier.start_point(0)
	var c: int = 0
	while c < 60 * 120 and not (g.mode == "play" and g.holder != null and g.holder.t == 0 and g.hold_t > 1.0 and g.flight == null and g.walk == null):
		c += 1
		update()
	# 1) un compagno attaccato al portatore con un taglio che gli passa sopra: non deve restargli addosso
	var near: float = 99.0
	var n1: int = 0
	var k: int = 0
	while k < 8 and n1 < 20:   # l'IA lancia in fretta: si riprova con i portatori successivi finche' ci sono abbastanza fotogrammi da misurare
		k += 1
		var w: int = 0
		while w < 60 * 40 and not (g.mode == "play" and g.holder != null and g.holder.t == 0 and g.flight == null and g.walk == null):
			w += 1
			update()
		var h: GiocatoreSim = g.holder
		var d: float = dir_of(0)
		if h == null:
			break
		var q: GiocatoreSim = null
		for x in t[0]:
			if x != h:
				q = x
				break
		q.x = h.x - d * 1.8
		q.y = clampf(h.y + 0.5, 3.0, Campo.FIELD_W - 3.0)
		q.vx = 0.0
		q.vy = 0.0
		q.cs = "cut"
		q.tx = h.x + d * 12.0
		q.ty = h.y
		q.cut_t = 3.0
		q.cmd = null
		for i in 60 * 3:
			if not (g.holder == h and g.flight == null):
				break
			update()
			if i >= 12 and g.holder == h and g.flight == null:
				n1 += 1
				for m in t[0]:
					if m != h:
						near = minf(near, MathJs.hypot(m.x - h.x, m.y - h.y))
		var z: int = 0
		while z < 60 * 5 and g.flight != null:
			z += 1
			update()
	var ok_near: bool = n1 >= 5 and near >= IaAttacco.TEAM_R - 0.5
	# 2) in una partita intera di un punto: nessun compagno resta sotto i 2,5 m dal portatore
	var min_p: float = 99.0
	var fr: int = 0
	k = 0
	while k < 6 and fr <= 30:   # se il punto in corso finisce subito se ne gioca un altro: servono abbastanza fotogrammi con il disco in mano
		if k > 0:
			g.mode = "ready"
			sim.schier.start_point(int(g.next_rec))
		k += 1
		c = 0
		while c < 60 * 90 and (g.mode == "play" or g.mode == "ready"):
			c += 1
			update()
			var hh: GiocatoreSim = g.holder
			if hh != null and g.mode == "play" and g.flight == null and g.walk == null and g.hold_t > 0.5:
				fr += 1
				for m in t[hh.t]:
					if m != hh:
						min_p = minf(min_p, MathJs.hypot(m.x - hh.x, m.y - hh.y))
	# 3) un tuffo senza chiusura (intercetto lungo la traiettoria, Salta) non lascia nessuno a terra
	var p1: GiocatoreSim = t[0][2]
	var p2: GiocatoreSim = t[0][3]
	var p3: GiocatoreSim = t[1][1]
	p1.dv = {"t0": 0, "dir": 1, "end": null}
	g.dive = null
	update()
	var orph: bool = p1.dv.get("end") != null
	p2.dv = {"t0": 0, "dir": 1, "end": null}
	g.dive = {"p": p2, "qual": 1, "color": "green"}
	g.dive_win = {"p": p2}
	sim.punto.end_dive()
	var ended: bool = p2.dv.get("end") != null and g.dive == null and g.dive_win == null
	p3.dv = {"t0": 0, "dir": 1, "end": null}
	sim.schier.place_teams(0)
	var reset: bool = p3.dv == null and p1.dv == null and p2.dv == null
	return [row("Compagno attaccato al portatore con un taglio che gli passa sopra", fx(near, 1) + " m", ok_near, "almeno " + fx(IaAttacco.TEAM_R - 0.5, 1) + " m"),
		row("Distanza minima dei compagni dal portatore in un punto intero", fx(min_p, 1) + " m" if fr > 30 else "-", fr > 30 and min_p >= 2.5, "mai sotto 2,5 m"),
		row("Tuffo senza chiusura: il giocatore si rialza (nessuno steso per tutta la partita)", ("sì" if orph else "no") + ", " + ("sì" if ended else "no") + ", " + ("sì" if reset else "no"), orph and ended and reset, "rete di sicurezza, endDive e nuovo punto")]


func _p_fuori() -> Array:
	# WFDF 11.8 e 13.8: si riparte dal punto della zona centrale piu' vicino a dove il disco e' uscito; i tuffi oltre la linea non valgono;
	# un pull fuori riparte dal brick o dal punto d'uscita, se conviene
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	sch_reset()
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	var fwd: float = 0.0 if dir_of(0) > 0.0 else PI
	# lanci: coordinate dalla linea di fondo dietro a chi lancia (x) e dal lato sinistro (y); cy = curva; div = un compagno pronto al tuffo
	var cases: Array = [{"x": 6.0, "y": 12.0, "tx": -8.0, "ty": 14.0}, {"x": 6.0, "y": 5.0, "tx": -6.0, "ty": 25.0}, {"x": 4.0, "y": 10.0, "tx": -3.0, "ty": 12.0, "cy": 6.0},
		{"x": 40.0, "y": 30.0, "tx": 42.0, "ty": 45.0}, {"x": 90.0, "y": 18.0, "tx": 102.5, "ty": 18.0, "div": 1}]
	var ok_n: int = 0
	var bad: String = ""
	for c in cases:
		_fresh()
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(0.99, fwd)
		_tick(60 * 14, func() -> bool: return g.holder != null and g.flight == null and g.pull == null and g.walk == null)
		if g.holder == null:
			bad += " [nessun possesso]"
			continue
		var pp: int = g.poss
		var xx: Callable = func(v: float) -> float: return v if dir_of(pp) > 0.0 else Campo.FIELD_L - v
		var th: GiocatoreSim = g.holder
		th.x = xx.call(c["x"])
		th.y = c["y"]
		var tx: float = xx.call(c["tx"])
		for q in t[0] + t[1]:
			if q != th and MathJs.hypot(q.x - tx, q.y - c["ty"]) < 10.0:
				q.x = Campo.FIELD_L / 2.0
				q.y = 3.0 if q.y < Campo.MID else Campo.FIELD_W - 3.0
		if c.has("div"):
			var qd: GiocatoreSim = null
			for o in t[pp]:
				if o != th:
					qd = o
					break
			qd.x = xx.call(Campo.FIELD_L - 0.8)
			qd.y = c["ty"]
			qd.s["tuf"] = 100   # a 3,3 m dal punto di caduta: fuori portata, dentro il tuffo
		g.flight = {"sx": th.x, "sy": th.y, "tx": tx, "ty": c["ty"], "t": 0.0, "T": 1.0, "H": 1.0, "high": false, "team": pp, "thrower": th, "intended": null, "sparo": false, "info": {}, "cat": "lan",
			"kind": "backhand", "sp": {"cd": 0.03, "hi": false}, "duo_l": 0.0, "e": 1.0, "err": 0.0, "cx": 0.0, "cy": c.get("cy", 0.0), "stall": 0.0, "brk": false}
		g.holder = null
		var sc: String = Js.stringa(g.score[0]) + "-" + Js.stringa(g.score[1])
		_tick(60 * 5, func() -> bool: return g.flight == null)
		var w: Variant = g.walk
		var pt: Variant = w["pick"] if w != null else g.holder
		var back: bool = c["tx"] < 0.0 or c["tx"] > Campo.FIELD_L
		var ln: float = xx.call(Campo.EZ + 0.6 if c["tx"] < 0.0 else Campo.FIELD_L - Campo.EZ - 0.6)
		var y_ex: Variant = null
		if back and not c.has("cy"):
			y_ex = clampf(c["y"] + (c["ty"] - c["y"]) * (c["x"] / (c["x"] - c["tx"]) if c["tx"] < 0.0 else (Campo.FIELD_L - c["x"]) / (c["tx"] - c["x"])), 2.5, Campo.FIELD_W - 2.5)
		var sc2: String = Js.stringa(g.score[0]) + "-" + Js.stringa(g.score[1])
		var good: bool = g.poss == 1 - pp and sc2 == sc and pt != null and not (w != null and w["line"] != null)
		if good:
			if back:
				good = absf(pt.x - ln) < 0.01 and (y_ex == null or absf(pt.y - y_ex) < 0.3)
			else:
				good = absf(pt.y - (Campo.FIELD_W - 1.0)) < 0.01
		if good:
			ok_n += 1
		else:
			bad += " [" + Js.stringa(c["x"]) + "," + Js.stringa(c["y"]) + "→" + Js.stringa(c["tx"]) + "," + Js.stringa(c["ty"]) + ": " + (fx(pt.x, 1) + "," + fx(pt.y, 1) if pt != null else "nulla") + (" poi linea" if (w != null and w["line"] != null) else "") + (" meta" if sc2 != sc else "") + "]"
	# pull: corto e fuori di lato (si riparte da dove e' uscito) e lunghissimo fuori dal fondo (brick)
	var p_s: int = 0
	var p_b: int = 0
	var p_n: int = 0
	var p_w: int = 0
	for i in 10:
		_fresh()
		sim.schier.place_teams(1)
		var ptm: int = int(g.pull_team)
		var f0: float = 0.0 if dir_of(ptm) > 0.0 else PI
		sim.ia_lanc.do_pull(0.3 if i < 5 else 1.0, (f0 + (1.3 if i % 2 == 1 else -1.3)) if i < 5 else f0)
		var pu: Variant = g.pull
		if pu == null or not pu["oob"]:
			continue
		p_n += 1
		var rec: int = g.poss
		var dr: float = dir_of(rec)
		var br: Dictionary = {"x": (Campo.EZ if dr > 0.0 else Campo.FIELD_L - Campo.EZ) + dr * 18.0, "y": Campo.MID}
		var lo: float = 0.0
		var hi: float = 1.0
		for kk in 20:
			var m: float = (lo + hi) / 2.0
			if sim.prese.in_field({"x": lerpf(pu["sx"], pu["tx"], m), "y": lerpf(pu["sy"], pu["ty"], m)}):
				lo = m
			else:
				hi = m
		var ex: Dictionary = sim.prese.out_restart({"x": lerpf(pu["sx"], pu["tx"], lo), "y": lerpf(pu["sy"], pu["ty"], lo)})
		var want_b: bool = (ex["x"] - br["x"]) * dr < IaLanciatore.PULL_OOB_GAIN
		var want: Dictionary = br if want_b else ex
		_tick(60 * 12, func() -> bool: return g.pull == null and g.holder != null)
		if g.holder == null:
			continue
		if MathJs.hypot(g.holder.x - want["x"], g.holder.y - want["y"]) > 1.6:
			p_w += 1
		elif want_b:
			p_b += 1
		else:
			p_s += 1
	return [row("Disco fuori: si riparte dalla linea di meta all’altezza dell’uscita (o dal punto d’uscita sul lato), niente tuffi oltre la linea", "%d casi su %d%s" % [ok_n, cases.size(), bad], ok_n == cases.size()),
		row("Pull fuori: dal punto d’uscita se conviene, altrimenti dal brick", "%d dal punto d’uscita, %d dal brick, %d sbagliati su %d fuori" % [p_s, p_b, p_w, p_n], p_w == 0 and p_s >= 3 and p_b >= 2)]


func _p_mira() -> Array:
	# il giocatore mira una zona libera con il dito che trema (e ogni tanto sfiora un compagno): il compagno chiamato deve correrci senza ripensamenti
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	prepara(ros(62, "a"), ros(62, "b"))
	sim.prep.apply_form()
	g.start_rec = 0.0
	g.next_rec = 0.0
	sim.schier.start_point(0)
	_tick(60 * 120, func() -> bool: return g.mode == "play" and g.holder != null and g.holder.t == 0 and g.hold_t > 1.5 and g.flight == null)
	var th: GiocatoreSim = g.holder
	var d: float = dir_of(0)
	var swaps: int = 0
	var rev: int = 0
	var ended: int = 0
	var prev_q: Variant = null
	var pv: Variant = null
	var moved: float = 99.0
	var sx: Variant = null
	var ok: bool = th != null
	if ok:
		g.auto = false   # adesso decide il giocatore: l'azione aspetta il lancio
		var zx: float = clampf(th.x + d * 24.0, 6.0, Campo.FIELD_L - 6.0)
		var zy: float = Campo.MID + 8.0 if th.y < Campo.MID else Campo.MID - 8.0
		var found: bool = false
		for ax in [24, 18, 30, 14, 10, 6, 2, -4, -10]:
			for ay in [-12, -8, 8, 12, -4, 4, 0, -16, 16]:
				if found:
					continue
				var x: float = clampf(th.x + d * ax, 6.0, Campo.FIELD_L - 6.0)
				var y: float = clampf(th.y + ay, 4.0, Campo.FIELD_W - 4.0)
				var nd: float = 99.0
				for q in t[0]:
					if q != th:
						nd = minf(nd, MathJs.hypot(q.x - x, q.y - y))
				if sim.lanci.compute_aim(th, x, y, false, true)["intended"] == null and nd >= 5.0 and nd <= sim.lanci.call_max(th) - 3.0 and MathJs.hypot(x - th.x, y - th.y) >= 8.0:
					zx = x
					zy = y
					found = true
		for i in 60 * 4:
			if not (g.holder == th and g.flight == null):
				break
			var j: float = MathJs.sin(i * 0.9) * 2.2
			var jx: float = zx + j
			var jy: float = zy + MathJs.cos(i * 1.3) * 2.2
			# ogni tanto il mirino sfiora per un attimo un compagno vicino: la chiamata non deve cadere
			var q0: Variant = g.call["q"] if g.call != null else null
			var wx: float = jx
			var wy: float = jy
			if q0 != null and i % 40 >= 20 and i % 40 < 26:
				wx = q0.x
				wy = q0.y
			sim.lanci.update_call(th, wx, wy, false)
			var cc: Variant = g.call
			if cc != null:
				if prev_q != null and prev_q != cc["q"]:
					swaps += 1
				prev_q = cc["q"]
			elif prev_q != null and i > 6:
				ended += 1
				prev_q = null
			update()
			var q: Variant = g.call["q"] if g.call != null else null
			if q != null:
				if sx == null:
					sx = [q.x, q.y]
				var sp: float = MathJs.hypot(q.vx, q.vy)
				if i >= 24 and pv != null and sp > 2.5 and MathJs.hypot(pv[0], pv[1]) > 2.5 and (pv[0] * q.vx + pv[1] * q.vy) / (sp * MathJs.hypot(pv[0], pv[1])) < -0.5:
					rev += 1
				if i % 6 == 0:
					pv = [q.vx, q.vy]
				moved = MathJs.hypot(q.x - g.call["x"], q.y - g.call["y"])
	# portata della chiamata secondo la Visione, e un solo chiamato: il piu' veloce ad arrivare, non il piu' vicino
	var cm: Array = [0, 0, 0, 0]
	var pick: String = "-"
	var pick_ok: bool = false
	if ok:
		var sv: float = th.s.vis
		cm = []
		for v in [25, 40, 60, 90]:
			th.s["vis"] = v
			cm.append(int(Js.arrotonda(sim.lanci.call_max(th))))
		th.s["vis"] = 99
		var altri: Array = []
		for q in t[0]:
			if q != th:
				altri.append(q)
		var q1: GiocatoreSim = altri[0]
		var q2: GiocatoreSim = altri[1]
		var px: float = th.x + d * 12.0
		var py: float = th.y + 6.0 if th.y < Campo.MID else th.y - 6.0
		for q in t[0]:
			if q != th:
				q.x = th.x - d * 16.0
				q.y = th.y
				q.vx = 0.0
				q.vy = 0.0
		q1.s["vel"] = 25
		q1.s["sca"] = 25
		q2.s["vel"] = 99
		q2.s["sca"] = 99
		q1.x = px - d * 7.0
		q1.y = py
		q2.x = px - d * 9.0
		q2.y = py
		g.call = null
		sim.lanci.update_call(th, px, py, false)
		if g.call == null:
			pick = "nessuno"
		elif g.call["q"] == q2:
			pick = "il veloce (piu’ lontano)"
		elif g.call["q"] == q1:
			pick = "il lento (piu’ vicino)"
		else:
			pick = "altro"
		pick_ok = g.call != null and g.call["q"] == q2
		th.s["vis"] = sv
	var cm_t: PackedStringArray = PackedStringArray()
	for x in cm:
		cm_t.append(str(x))
	var cm_s: String = ",".join(cm_t)
	return [row("Portata della chiamata con Visione 25, 40, 60 e 90", ", ".join(cm_t) + " m" if ok else "-", ok and cm_s == "10,10,14,20", "10 m fino a 40, 14 m a 60, 20 m da 90 in su"),
		row("Chiamata: sceglie chi arriva prima, non il piu’ vicino", pick if ok else "-", ok and pick_ok, "un solo compagno, il piu’ veloce a raggiungere la zona"),
		row("Chiamata a una zona libera con il dito che trema: cambi di compagno e chiamate cadute", "%d e %d" % [swaps, ended] if ok else "partita non pronta", ok and swaps <= 1 and ended == 0, "al massimo un cambio (un compagno arrivato molto piu’ vicino), nessuna chiamata caduta"),
		row("Chiamata: inversioni di corsa del compagno e distanza dal punto chiamato dopo 4 secondi", "%d e %s m" % [rev, fx(moved, 1)] if ok else "-", ok and rev <= 1 and moved <= 6.0, "arriva al punto e ci resta (al massimo un ripensamento)")]


func _p_gittata() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	sim.prep.set_squad(ros(62, "a"))
	sim.prep.apply_roster(ros(62, "b"))
	sim.prep.new_game()
	sim.vento.set_wind(0.0, 0.0)
	sim.schier.place_teams(1)
	var th: GiocatoreSim = t[0][0]
	var d: float = dir_of(0)
	var spa0: float = th.s.spa
	var cut: GiocatoreSim = t[0][3]
	for q in t[0]:
		if q.role == "C":
			cut = q
			break
	# 1. gittata: Sparo 20 non arriva a 60 m (il disco cade corto), Sparo 99 si', e i limiti seguono lo Sparo
	th.s["spa"] = 20
	var lo: Dictionary = sim.lanci.plan_throw(th, th.x + d * 60.0, th.y, 0)
	var mx_lo: float = sim.gittata.throw_max(th)
	th.s["spa"] = 99
	var hi: Dictionary = sim.lanci.plan_throw(th, th.x + d * 90.0, th.y, 0)
	var mx_hi: float = sim.gittata.throw_max(th)
	# 2. i compagni: tagli lunghi (frequenza e distanza) con un lanciatore debole, forte, forte e con tanta intesa
	var deep_stat: Callable = func(spa: float, duo: int) -> Dictionary:
		th.s["spa"] = spa
		g.duo = {sim.intesa.duo_key(th.full if th.full != "" else th.name, cut.full if cut.full != "" else cut.name): 1} if duo != 0 else {}
		var nn: int = 0
		var tot: float = 0.0
		var hh: GiocatoreSim = GiocatoreSim.new()   # il portatore visto dal compagno: solo posizione, statistiche e nome (come l'oggetto H della PWA)
		hh.x = th.x
		hh.y = th.y
		hh.s = th.s
		hh.t = 0
		hh.full = th.full
		hh.name = th.name
		for i in 2500:
			var c: Dictionary = sim.ia_att.pick_cut(cut, hh, d, "vert", 0.0)
			if c.get("deep", false):
				nn += 1
				tot += (c["x"] - th.x) * d
		return {"f": nn / 2500.0, "dist": tot / nn if nn > 0 else 0.0}
	var w: Dictionary = deep_stat.call(25.0, 0)
	var f0: Dictionary = deep_stat.call(90.0, 0)
	var f1: Dictionary = deep_stat.call(90.0, 1)
	g.duo = {}
	# 3. l'IA non lancia dove il disco non arriva: Sparo 20, un compagno libero a 55 m e uno coperto a 10 m
	th.s["spa"] = 20
	var far_pick: int = 0
	var far: GiocatoreSim = t[0][1]
	var near: GiocatoreSim = t[0][2]
	for q in t[0]:
		if q != th and q != far and q != near:
			q.x = th.x - d * 6.0
			q.y = th.y + 8.0
	for i in 200:
		far.x = th.x + d * 55.0
		far.y = th.y
		near.x = th.x + d * 10.0
		near.y = th.y + 6.0
		for j in t[1].size():
			t[1][j].x = near.x + (1.0 if j % 2 == 1 else -1.0) * 0.8
			t[1][j].y = near.y + 0.3 * j
		if sim.ia_lanc.ai_pick(th)["best"] == far:
			far_pick += 1
	th.s["spa"] = spa0
	# 3b. Lancio e Visione: il disco di chi ha piu' Lancio viaggia piu' veloce; chi ha piu' Visione decide prima
	var lan0: float = th.s.lan
	var vis0: float = th.s.vis
	th.s["lan"] = 30
	var t_l: float = sim.lanci.plan_throw(th, th.x + d * 20.0, th.y, 0)["T"]
	th.s["lan"] = 99
	var t_h: float = sim.lanci.plan_throw(th, th.x + d * 20.0, th.y, 0)["T"]
	th.s["lan"] = lan0
	var thk: Callable = func(v: float) -> float:
		th.s["vis"] = v
		var tt: float = 0.0
		for i in 400:
			tt += sim.punto.think_for(0, 1.0, 1.0, th)
		return tt / 400.0
	var k_lo: float = thk.call(30.0)
	var k_hi: float = thk.call(99.0)
	th.s["vis"] = vis0
	# 4. cognomi in partita: solo il cognome, con l'iniziale se due compagni lo condividono; i giocatori inventati restano col nome
	var lst: Array = []
	for e in [["Rossi", "Mario Rossi", "Mario"], ["Rossi", "Luca Rossi", "Luca"], ["Bianchi", "Anna Bianchi", "Anna"], ["", "Pippo", "Pippo"], ["Spaccapanico Proietti", "Ugo Spaccapanico Proietti", "Ugo"], ["De Luca", "Ada De Luca", "Ada"]]:
		var o: GiocatoreSim = GiocatoreSim.new()
		o.sur = e[0]
		o.label = e[1]
		o.name = e[2]
		lst.append(o)
	sim.prep.apply_surnames(lst)
	var nomi: PackedStringArray = PackedStringArray()
	for o in lst:
		nomi.append(o.name)
	var nm: String = "|".join(nomi)
	return [row("Gittata col Sparo: massimo a Sparo 20 e a Sparo 99", Js.stringa(Js.arrotonda(mx_lo)) + " m e " + Js.stringa(Js.arrotonda(mx_hi)) + " m", mx_lo <= 32.0 and mx_hi >= 96.0, "20 non spara lontano, 99 fa tutto il campo"),
		row("Lancio da 60 m con Sparo 20 (cade corto) e da 90 m con Sparo 99", ("corto" if lo["short"] else "ok") + " e " + ("corto" if hi["short"] else "ok"), lo["short"] and lo["dist"] <= mx_lo + 0.01 and not hi["short"]),
		row("Tagli lunghi con lanciatore debole, forte, forte e affiatato", pc(w["f"]) + ", " + pc(f0["f"]) + ", " + pc(f1["f"]), w["f"] < f0["f"] * 0.7 and f0["f"] < f1["f"], "chi lancia lontano e conosce i compagni fa partire piu’ tagli lunghi"),
		row("Distanza media dei tagli lunghi con lanciatore debole e forte", fx(w["dist"], 0) + " m e " + fx(f0["dist"], 0) + " m", w["dist"] <= 30.0 and f0["dist"] >= 38.0, "il corridore si ferma dove il lancio arriva"),
		row("L’IA con Sparo 20 lancia al compagno libero a 55 m", "%d su 200" % far_pick, far_pick <= 4, "non lancia dove il disco non arriva"),
		row("Tempo di volo di un lancio da 20 m con Lancio 30 e con Lancio 99", fx(t_l, 2) + " s e " + fx(t_h, 2) + " s", t_l > t_h * 1.03 and t_l < t_h * 1.12, "chi lancia meglio lancia piu’ veloce"),
		row("Tempo di decisione con Visione 30 e con Visione 99 (1 = standard)", fx(k_lo, 2) + " e " + fx(k_hi, 2), k_lo > 1.05 and k_hi < 0.9 and k_lo < 1.2, "chi vede meglio decide prima"),
		row("Cognomi in partita", nm, nm == "Rossi M.|Rossi L.|Bianchi|Pippo|Spaccapanico|De Luca")]
