class_name SuitePassiLunghi
extends SuitePassiIa
## Passi lunghi della suite, con molte partite (equilibrio degli schemi, forza, attributi, pull, vento, adattamento). PWA: 14-test.js.

func _p_equilibrio() -> Array:
	var k: int = maxi(4, int(Js.arrotonda(n / 2.0)))   # 4 partite per coppia
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	var res: Array = []
	for at in SchemiDati.SCH_ATT:
		for df in SchemiDati.SCH_DEF:
			var lista: Array = run(ra, rb, k, {"fix": {"sch": {"att": at, "def": df}, "opp": {"att": at, "def": df}}})
			var gg: float = 0.0
			var ps: float = 0.0
			for m in lista:
				gg += m["score"][0] + m["score"][1]
				ps += m["score"][0] + m["score"][1] + m["st"]["to"][0] + m["st"]["to"][1]
			res.append([at + " contro " + df, gg / maxf(1.0, ps)])
	res = Js.ordina_stabile(res, func(a: Array, b: Array) -> float: return a[1] - b[1])
	var lo: Array = res[0]
	var hi: Array = res[res.size() - 1]
	return [row("Mete per possesso, la coppia più difficile", lo[0] + ": " + pc(lo[1]), lo[1] >= 0.12, "almeno 12%"),
		row("Mete per possesso, la coppia più facile", hi[0] + ": " + pc(hi[1]), hi[1] <= 0.72, "al massimo 72%"),
		row("Nessuno schema domina", "scarto " + pc(hi[1] - lo[1]), hi[1] - lo[1] <= 0.45, "scarto massimo 45 punti")]


func _p_forza() -> Array:
	var out: Array = []
	var rb: Array = ros(62, "b")
	var prev: float = -1.0
	var mono: bool = true
	for d in [0, 6, 12]:
		# almeno 10 partite per scarto: con 6 il caso pesava troppo
		var k: int = maxi(n, 10)
		var ra: Array = ros(62 + d, "a")
		var b0: Array = base if (d == 0 and base != null) else []
		var lista: Array = b0 + run(ra, rb, maxi(0, k - b0.size()))
		var diff: float = Potenza.roster_power(ra) - Potenza.roster_power(rb)
		var share: float = _media(lista, func(m: Dictionary) -> float: return float(m["score"][0]) / (m["score"][0] + m["score"][1]))   # il punteggio e' intero: niente divisione intera
		var ex: float = PartiteSimulate.sim_point_p(diff)
		var tol: float = maxf(0.1, 3.4 * sqrt(0.25 / (k * 11)))
		if share < prev - 0.04:
			mono = false
		prev = share
		out.append(row("Differenza di forza " + fx(diff, 1) + ": punti vinti", "giocate " + pc(share) + ", simulate " + pc(ex), absf(share - ex) <= tol, "scarto ammesso " + pc(tol)))
	out.append(row("La squadra più forte vince di più", "sì" if mono else "no", mono))
	return out


func _p_attributi() -> Array:
	# lo scarto medio di poche partite e' rumoroso (circa 3,3 punti di deviazione a partita): servono almeno 10 partite per lato e un margine di 2,6 deviazioni standard
	var k: int = maxi(n, 10)
	var rb: Array = ros(62, "b")
	var m0: float = margin(base if (base != null and n >= k) else run(ros(62, "a"), rb, k))
	var out: Array = []
	var slack: float = 2.6 * 3.3 * sqrt(2.0 / k)
	for c in Allenamenti.CATS:
		if c["keys"].size() <= 1:
			continue
		var ra: Array = ros(62, "a")
		for o in ra:
			for kk in c["keys"]:
				o["s"][kk] = minf(99.0, o["s"][kk] + 12)
		var mv: float = margin(run(ra, rb, k))
		out.append(row(c["name"] + " +12: scarto medio in punti", ("+" if mv >= 0.0 else "") + fx(mv, 1) + " (base " + ("+" if m0 >= 0.0 else "") + fx(m0, 1) + ")", mv > m0 - slack,
			"non deve peggiorare il risultato oltre il margine del caso (" + fx(slack, 1) + ")"))
	return out


func _p_pull() -> Array:
	var g: StatoPartita = sim.g
	var k: int = maxi(120, n * 40)
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	var d0: Variant = g.opt.get("def")
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	sch_reset()
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	sim.prep.new_game()
	g.lvl = [0.0, 0.0]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.in_match = true
	g.scheme_open = false
	var avanti0: Callable = func() -> float: return 0.0 if dir_of(0) > 0.0 else PI
	# 1) i pull dell'IA: una parte deve uscire, la maggior parte deve arrivare nella meta avversaria
	var brick: int = 0
	var deep: int = 0
	for i in k:
		g.auto = true
		sim.schier.place_teams(i % 2)
		sim.ia_lanc.ai_pull()
		if g.pull["oob"]:
			brick += 1
		elif Campo.in_ez(g.pull["spot"], dir_of(int(g.pull["team"]))):
			deep += 1
	# 2) le zone delle barre dicono il vero: verde e centro restano in campo, oltre la tacca o di lato si esce
	var pull_at: Callable = func(c: float, rel: float) -> int:
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(c, avanti0.call() + rel)
		return 1 if g.pull["oob"] else 0
	var g_out: int = 0
	var r_out: int = 0
	var s_out: int = 0
	var verde: float = (IaLanciatore.PULL_G0 + IaLanciatore.PULL_TH) / 2.0
	for i in k:
		g_out += pull_at.call(verde, 0.0)
		r_out += pull_at.call(1.0, 0.0)
		s_out += pull_at.call(verde, IaLanciatore.PULL_SW * 0.85)
	# 3) difesa automatica: il possesso avversario si gioca da solo fino alla meta o al recupero, senza difensore guidato ne' cerchi dell'handblock
	g.opt["def"] = 0
	g.auto = false
	var goals: int = 0
	var stuck: int = 0
	var cont: Dictionary = {"ctrl": 0, "hbw": 0}
	var m: int = maxi(40, n * 10)
	for i in m:
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(0.8, avanti0.call())
		g.skip = true
		_possesso(1, func() -> bool:
			if g.ctrl != null:
				cont["ctrl"] += 1
			if sim.lanci.hb_window() != null:
				cont["hbw"] += 1
			return false)
		g.skip = false
		if g.mode == "banner":
			if g.banner["team"] == 1:
				goals += 1
		elif g.poss != 0:
			stuck += 1
		g.mode = "play"
	g.opt["def"] = d0
	# 4) la bravura conta: con Sparo e Lancio alti il pull riesce meglio (e le barre vanno piu' piano)
	var human_q: Callable = func(ps: float) -> Array:
		var cnt: Array = [0, 0, 0, 0]
		var kk: int = maxi(1200, n * 100)
		for i in kk:
			sim.schier.place_teams(1)
			var p: GiocatoreSim = g.puller
			p.s["spa"] = ps
			p.s["lan"] = ps
			var t0: float = sim.ia_lanc.pull_period(p, 0)
			var t1: float = sim.ia_lanc.pull_period(p, 1)
			var carica: float = clampf(verde + sim.rng.normale() * 0.07 / t0, 0.12, 1.0)
			var angolo: float = avanti0.call() + sim.rng.normale() * 0.07 / t1 * 2.0 * IaLanciatore.PULL_SW
			sim.ia_lanc.do_pull(carica, angolo, IaLanciatore.PULL_HUM)   # come in partita: anche l'errore in piu' di chi gioca
			cnt[int(g.pull["q"])] += 1
		return cnt.map(func(x: int) -> float: return float(x) / kk)
	var lo: Array = human_q.call(30.0)
	var hi: Array = human_q.call(90.0)
	sim.schier.place_teams(1)
	var pl: GiocatoreSim = g.puller
	pl.s["spa"] = 30
	var per30: float = sim.ia_lanc.pull_period(pl, 0)
	pl.s["spa"] = 90
	var per90: float = sim.ia_lanc.pull_period(pl, 0)
	var mm: int = maxi(450, n * 50)
	var after_pull: Callable = func(c: float) -> float:   # mete di chi riceve nel possesso dopo un pull di quel tipo (tira un fuoriclasse)
		var gg: int = 0
		for i in mm:
			sim.schier.place_teams(1)
			var p: GiocatoreSim = g.puller
			p.s["spa"] = 99
			p.s["lan"] = 99
			sim.ia_lanc.do_pull(c, avanti0.call())
			g.opt["def"] = 0
			g.auto = false
			g.skip = true
			_possesso(1)
			g.skip = false
			if g.mode == "banner" and g.banner["team"] == 1:
				gg += 1
			g.mode = "play"
		return float(gg) / mm
	var g_gran: float = after_pull.call(verde)
	var g_short: float = after_pull.call(0.5)
	var g_brick: float = after_pull.call(1.0)
	g.opt["def"] = d0
	return [row("Pull dell’IA che escono dal campo", pc(float(brick) / k), float(brick) / k >= 0.08 and float(brick) / k <= 0.35, "attesa tra 8% e 35%"),
		row("Pull dell’IA che arrivano nella meta avversaria", pc(float(deep) / k), float(deep) / k >= 0.35, "almeno 35%"),
		row("Pull fermato nel verde e al centro: fuori", pc(float(g_out) / k), float(g_out) / k <= 0.04, "al massimo 4%"),
		row("Pull a tutta potenza o verso la linea laterale: fuori", pc(float(r_out) / k) + " e " + pc(float(s_out) / k), float(r_out) / k >= 0.6 and float(s_out) / k >= 0.9, "almeno 60% e 90%"),
		row("Possessi avversari saltati che arrivano in fondo", "%d su %d" % [m - stuck, m], stuck == 0),
		row("Mete avversarie per possesso saltato", pc(float(goals) / m), float(goals) / m >= 0.02 and float(goals) / m <= 0.85, "attesa tra 2% e 85%: né muro né colabrodo"),
		row("Difesa automatica senza difensore guidato né cerchio dell’handblock", "sì" if cont["ctrl"] + cont["hbw"] == 0 else "no", cont["ctrl"] + cont["hbw"] == 0),
		row("Pull: con Sparo e Lancio alti riesce meglio (Gran pull / fuori, con Sparo e Lancio a 30 e a 90)", pc(lo[3]) + " / " + pc(lo[0]) + " e " + pc(hi[3]) + " / " + pc(hi[0]) + "; barra a " + fx(per30, 1) + " s e " + fx(per90, 1) + " s",
			hi[3] - lo[3] >= 0.20 and lo[0] - hi[0] >= 0.1 and per90 >= per30 * 1.6, "+20 punti di Gran pull, 10 punti di fuori in meno, barra almeno 1,6 volte piu’ lenta"),
		row("Un buon pull vale: mete di chi riceve dopo un Gran pull, un pull corto e un brick", pc(g_gran) + ", " + pc(g_short) + " e " + pc(g_brick), g_gran <= g_short * 0.85 and g_gran < g_brick, "dopo un Gran pull segna almeno il 15% in meno che dopo un pull corto")]


func _p_vento() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	var k: int = maxi(10, n)
	var cmp_of: Callable = func(lista: Array) -> float: return _media(lista, func(m: Dictionary) -> float: return (m["st"]["cmp"][0] + m["st"]["cmp"][1]) / maxf(1.0, m["st"]["thr"][0] + m["st"]["thr"][1]))
	var calm: float = cmp_of.call(base if base != null else run(ra, rb, k))
	var strong: float = cmp_of.call(run(ra, rb, k, {"wind": [3, PI / 2.0]}))
	var bad: int = 0
	for m in run(ra, rb, 2, {"wind": [3, 0.0]}):
		if m["stuck"] or m["nan"] > 0:
			bad += 1
	# deriva di un lancio alto da 40 m col vento forte di lato: grande per chi lancia male, piccola per chi lancia bene
	sim.vento.set_wind(3.0, PI / 2.0)
	var drift: Callable = func(sk: float) -> float:
		var w: Dictionary = sim.vento.wind_on(sk, 40.0, 0.0, 40.0, 40.0 / 23.4, true, false)
		return MathJs.hypot(w["x"], w["y"])
	var d_lo: float = drift.call(45.0)
	var d_hi: float = drift.call(90.0)
	# il pull va piu' lungo col vento alle spalle
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	sim.prep.new_game()
	sim.schier.place_teams(1)
	var p: GiocatoreSim = g.puller
	var land: Callable = func() -> float:
		var q: Dictionary = sim.ia_lanc.pull_plan(p, 0, 0.8, 0.0)
		return q["dist"] + q["wx"] * dir_of(0)
	var caso: Callable = Callable(sim.rng, "prossimo")
	var w0: Variant = g.opt.get("wind")
	g.opt["wind"] = false
	var off_ok: bool = true
	for i in 50:
		if sim.vento.wind_for(caso)[0] != 0:
			off_ok = false
	g.opt["wind"] = true
	var some: bool = false
	for i in 50:
		if sim.vento.wind_for(caso)[0] > 0:
			some = true
	off_ok = off_ok and some
	g.opt["wind"] = w0
	var wx_n: Array = [0, 0, 0]
	for i in 4000:
		wx_n[sim.vento.weather_for(caso)] += 1
	var th0: GiocatoreSim = t[0][0]
	var wx_diff: Array = []
	var wx_sig: Array = []
	for v in [0, 1, 2]:
		sim.vento.set_wx(v)
		wx_diff.append(sim.prese.catch_info({"kind": "backhand", "high": false, "sp": Lanci.THROWS["backhand"]}, {"p": t[0][3], "d": 1.0}, [])["diff"])
	for v in [0, 1, 2]:
		sim.vento.set_wx(v)
		wx_sig.append(sim.lanci.plan_throw(th0, th0.x + dir_of(0) * 15.0, th0.y, 0)["sig"])
	sim.vento.set_wx(0)
	sim.vento.set_wind(3.0, 0.0 if dir_of(0) > 0.0 else PI)
	var tail: float = land.call()
	sim.vento.set_wind(3.0, PI if dir_of(0) > 0.0 else 0.0)
	var head: float = land.call()
	sim.vento.set_wind(0.0, 0.0)
	var f0: float = wx_n[0] / 4000.0
	var f1: float = wx_n[1] / 4000.0
	var f2: float = wx_n[2] / 4000.0
	var dt: PackedStringArray = PackedStringArray()
	for x in wx_diff:
		dt.append(fx(x, 3))
	var stt: PackedStringArray = PackedStringArray()
	for x in wx_sig:
		stt.append(fx(x, 2))
	return [row("Lanci completati con calma e con vento forte di lato", pc(calm) + " e " + pc(strong), strong < calm + 0.01 and strong >= calm - 0.16, "il vento forte toglie al massimo 16 punti"),
		row("Partite con vento forte concluse senza blocchi", "%d su 2" % (2 - bad), bad == 0),
		row("Deriva di uno sparo da 40 m (Sparo 45 e Sparo 90)", fx(d_lo, 1) + " m e " + fx(d_hi, 1) + " m", d_lo > d_hi * 1.8 and d_lo <= 8.0 and d_hi >= 0.3, "chi lancia bene compensa"),
		row("Meteo: sereno, pioggia, neve nel sorteggio (4000 prove)", pc(f0) + ", " + pc(f1) + ", " + pc(f2), f0 > 0.57 and f0 < 0.67 and f1 > 0.22 and f1 < 0.30 and f2 > 0.09 and f2 < 0.15),
		row("Pioggia e neve: la presa e’ piu’ difficile e il lancio meno preciso", " < ".join(dt) + "; sigma x" + " x".join(stt), wx_diff[0] < wx_diff[1] and wx_diff[1] < wx_diff[2] and wx_sig[0] < wx_sig[1] and wx_sig[1] < wx_sig[2], "sereno, pioggia, neve"),
		row("Vento spento dalle impostazioni: il sorteggio da’ sempre calma", "sì" if off_ok else "no", off_ok),
		row("Pull con vento alle spalle e controvento", fx(tail, 0) + " m e " + fx(head, 0) + " m", tail - head >= 10.0 and tail - head <= 24.0, "tra 10 e 24 metri di differenza")]


func _p_adattamento() -> Array:
	var g: StatoPartita = sim.g
	prepara(ros(62, "a"), ros(62, "b"), true, [0, 2])
	sim.prep.apply_form()
	g.start_rec = 1.0
	g.next_rec = 1.0
	var mm: int = maxi(200, n * 30)
	var avanti1: Callable = func() -> float: return 0.0 if dir_of(1) > 0.0 else PI
	# possessi di chi riceve il pull con uno schema fisso: quota di mete quando e' il primo possesso con quello schema e quando e' il quarto di fila
	var rate: Callable = func(sch: String, def: String, nn: int) -> Array:
		var gg: int = 0
		var tn: int = 0
		for i in mm:
			sim.schier.place_teams(0)
			g.sch["att"] = sch
			g.opp["def"] = def
			g.rep = [{"k": sch, "n": nn - 1}, {"k": "", "n": 0}]
			var p: GiocatoreSim = g.puller
			p.s["spa"] = 99
			p.s["lan"] = 99
			sim.ia_lanc.do_pull(0.62, avanti1.call())
			g.skip = true
			_possesso(0)
			g.skip = false
			if g.mode == "banner" and g.banner["team"] == 0:
				gg += 1
			elif g.poss == 1:
				tn += 1
			g.mode = "play"
		return [gg, gg + tn]
	var out: Array = []
	var a1: int = 0
	var b1: int = 0
	var a4: int = 0
	var b4: int = 0
	for e in [["vert", "man_out"], ["hex", "man_in"], ["side", "man_out"]]:   # contro la marcatura a uomo (la zona si adatta meno)
		var x: Array = rate.call(e[0], e[1], 1)
		var y: Array = rate.call(e[0], e[1], 4)
		a1 += x[0]
		b1 += x[1]
		a4 += y[0]
		b4 += y[1]
	var r1: float = float(a1) / maxi(1, b1)
	var r4: float = float(a4) / maxi(1, b4)
	out.append(row("Stesso schema di fila: mete per possesso al primo e al quarto possesso (vert, hex e side contro la marcatura a uomo)", pc(r1) + " e " + pc(r4), r4 <= r1 * 0.88 and r4 >= r1 * 0.4, "dal quarto di fila la difesa lo legge: tra il 12% e il 60% in meno"))
	g.rep = [{"k": "vert", "n": 1}, {"k": "vert", "n": 1}]
	var first: float = sim.ia_def.adapt_of(0)
	g.rep = [{"k": "vert", "n": 9}, {"k": "vert", "n": 9}]
	var top: float = sim.ia_def.adapt_of(0)
	g.lvl = [0.0, 0.0]
	var easy: float = sim.ia_def.adapt_of(0)
	g.lvl = [0.0, 2.0]
	out.append(row("Adattamento: nessuno al primo possesso, massimo dopo molte ripetizioni, nessuno contro l’IA Facile", fx(first, 2) + ", " + fx(top, 2) + ", " + fx(easy, 2), first == 0.0 and top > 0.5 and easy == 0.0))
	g.rep = [{"k": "", "n": 0}, {"k": "", "n": 0}]
	# aderenza: chi vede bene segue lo schema esattamente, chi vede poco quasi sempre
	var v40: GiocatoreSim = GiocatoreSim.new()
	v40.s = {"vis": 40}
	var v85: GiocatoreSim = GiocatoreSim.new()
	v85.s = {"vis": 85}
	var low_a: float = sim.playbook.adh_of(v40)
	var hi_a: float = sim.playbook.adh_of(v85)
	out.append(row("Aderenza allo schema con Visione 40 e 85", pc(low_a) + " e " + pc(hi_a), low_a >= 0.75 and low_a < 0.9 and hi_a == 1.0, "a Visione alta esattamente come disegnato, a Visione bassa non perfetto"))
	# T1: il primo passaggio dopo l'apertura va a C4, come da schema: chi ha Visione alta lo fa piu' spesso
	var t1c4: Callable = func(vis: float) -> float:
		for q in sim.sq:
			q.s["vis"] = vis
		var cnt: Dictionary = {"c4": 0, "tot": 0}
		for i in maxi(60, n * 10):
			sim.schier.place_teams(0)
			g.sch["att"] = "t1"
			g.opp["def"] = "man_out"
			g.rep = [{"k": "", "n": 0}, {"k": "", "n": 0}]
			var p: GiocatoreSim = g.puller
			p.s["spa"] = 99
			p.s["lan"] = 99
			sim.ia_lanc.do_pull(0.62, avanti1.call())
			g.skip = true
			var visto: Callable = func() -> bool:
				var pb: Variant = g.pb[0] if g.pb.size() > 0 else null
				var f: Variant = g.flight
				if pb != null and pb["id"] == "t1" and int(pb["phase"]) == 0 and f != null and f["team"] == 0 and pb["role"].get(f["thrower"].id) == "H1" and f["intended"] != null:
					cnt["tot"] += 1
					if pb["role"].get(f["intended"].id) == "C4":
						cnt["c4"] += 1
					return true
				return false
			_possesso(0, visto, 3600)
			g.skip = false
			g.mode = "play"
		return float(cnt["c4"]) / maxi(1, cnt["tot"])
	var lo: float = t1c4.call(30.0)
	var hi: float = t1c4.call(90.0)
	out.append(row("T1: quota dei primi passaggi a C4 (come da schema) con Visione 30 e 90", pc(lo) + " e " + pc(hi), hi >= lo + 0.1 and hi >= 0.4, "a Visione alta lo schema e’ eseguito piu’ alla lettera"))
	return out
