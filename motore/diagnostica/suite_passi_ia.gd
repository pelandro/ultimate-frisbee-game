class_name SuitePassiIa
extends SuitePassiCampo
## Passi della suite: IA e crescita (duelli, specializzazioni, crescita, schema 1 in 3-4, brick e partenza dal centro). PWA: 14-test.js.

func _p_duelli() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	sim.prep.set_squad(ros(62, "a"))
	sim.prep.apply_roster(ros(62, "b"))
	sim.prep.new_game()
	sim.vento.set_wind(0.0, 0.0)
	sim.schier.place_teams(1)
	# 1. duello: stessi giocatori, cambia solo la qualita' del lancio (errore di 0,3 m o di 4 m) e la rincorsa di chi riceve
	var a_p: GiocatoreSim = t[0][3]
	var d_p: GiocatoreSim = t[1][3]
	a_p.vx = 0.0
	a_p.vy = 0.0
	d_p.vx = 0.0
	d_p.vy = 0.0
	a_p._t = 0.0
	d_p._t = 0.0
	var fl: Callable = func(err: float) -> Dictionary: return {"high": true, "sp": Lanci.THROWS["huck"], "err": err, "intended": a_p}
	var rr: Callable = func(_p: GiocatoreSim) -> float: return 2.0
	var good: Dictionary = sim.prese.duel_score(fl.call(0.3), {"p": a_p, "d": 1.0}, {"p": d_p, "d": 1.0}, rr)
	var bad: Dictionary = sim.prese.duel_score(fl.call(4.0), {"p": a_p, "d": 1.0}, {"p": d_p, "d": 1.0}, rr)
	a_p.vx = 7.0
	var run_up: Dictionary = sim.prese.duel_score(fl.call(0.3), {"p": a_p, "d": 1.0}, {"p": d_p, "d": 1.0}, rr)
	a_p.vx = 0.0
	# 1b. chiamata rapida a un handler alle spalle del disco: scarico (reset) dietro al disco, non un taglio lungo
	var hd: GiocatoreSim = t[0][1]
	for q in t[0]:
		if q.role == "H" and q != t[0][0]:
			hd = q
			break
	var h0: GiocatoreSim = t[0][0]
	var d0: float = dir_of(0)
	g.holder = h0
	g.flight = null
	g.walk = null
	g.poss = 0
	h0.x = 40.0
	h0.y = Campo.MID
	hd.x = h0.x - d0 * 5.0
	hd.y = Campo.MID + 7.0
	var rk: Variant = sim.ia_att.call_cut(hd, "auto")
	var r_ok: bool = rk == "reset" and hd.cmd != null and (hd.cmd["x"] - h0.x) * d0 < 0.0 and absf(hd.cmd["y"] - h0.y) >= 5.0
	hd.cmd = null
	g.holder = null
	# 2. IA difficile (squadra rossa) con il disco: un compagno libero a 36 m e uno libero a 12 m. Avanti di 3, sotto di 3, vento forte alle spalle, contro
	g.lvl = [0.0, 2.0]
	var th: GiocatoreSim = t[1][0]
	var dr: float = dir_of(1)
	var far: GiocatoreSim = t[1][1]
	var near: GiocatoreSim = t[1][2]
	th.s["spa"] = 88
	var scene: Callable = func() -> void:
		th.x = 50.0
		th.y = Campo.MID
		far.x = th.x + dr * 36.0
		far.y = Campo.MID + 3.0
		near.x = th.x + dr * 12.0
		near.y = Campo.MID - 7.0
		far.vx = 0.0
		far.vy = 0.0
		near.vx = 0.0
		near.vy = 0.0
		for q in t[1]:
			if q != th and q != far and q != near:
				q.x = th.x - dr * 7.0
				q.y = Campo.MID + 9.0
		for j in t[0].size():
			var q: GiocatoreSim = t[0][j]
			q.x = th.x - dr * (10.0 + j)
			q.y = 4.0 + j * 4.0
			q.vx = 0.0
			q.vy = 0.0
		t[0][0].x = far.x - dr * 5.5
		t[0][0].y = far.y
		t[0][1].x = near.x - dr * 5.5
		t[0][1].y = near.y
		g.marker = null
		g.stall_t = 1.0
	var deep_share: Callable = func() -> float:
		var k: int = 0
		for i in 300:
			scene.call()
			if sim.ia_lanc.ai_pick(th)["best"] == far:
				k += 1
		return k / 300.0
	g.score = [1, 4]
	var ahead: float = deep_share.call()
	g.score = [4, 1]
	var behind: float = deep_share.call()
	g.score = [2, 2]
	sim.vento.set_wind(3.0, 0.0 if dr > 0.0 else PI)
	var tail: float = deep_share.call()
	sim.vento.set_wind(3.0, PI if dr > 0.0 else 0.0)
	var head: float = deep_share.call()
	sim.vento.set_wind(0.0, 0.0)
	g.score = [0, 0]
	g.lvl = [0.0, 0.0]
	return [row("Duello sul disco alto: punteggio di chi riceve con un lancio preciso e con uno sbagliato di 4 m", fx(good["sa"], 0) + " e " + fx(bad["sa"], 0), good["sa"] - bad["sa"] >= 5.0 and good["sd"] == bad["sd"], "il lancio preciso aiuta chi riceve"),
		row("Duello: vantaggio di chi arriva di corsa rispetto a chi salta da fermo", "+" + fx(run_up["sa"] - good["sa"], 1), run_up["sa"] - good["sa"] >= 2.0 and run_up["sa"] - good["sa"] <= 5.0),
		row("Chiamata rapida a un handler dietro al disco", str(rk) + (": scarico dietro al disco, sul lato" if r_ok else ": non valido"), r_ok),
		row("IA con il disco: lanci lunghi quando è avanti di 3 e quando è sotto di 3", pc(ahead) + " e " + pc(behind), behind > ahead + 0.08, "chi è avanti rischia meno"),
		row("IA con il disco: lanci lunghi con vento forte alle spalle e contro", pc(tail) + " e " + pc(head), tail > head + 0.08, "controvento si gioca corto")]


func _p_spec() -> Array:
	# 200 sedute di Tecnica con e senza indirizzo «Regista»: il vantaggio c'e', ma cala con l'eta'
	var gain_of: Callable = func(age: float, spec: String) -> float:
		var tt: float = 0.0
		for i in 200:
			var o: Dictionary = GenerazioneRose.make_roster(60, "spt|%d" % i)[0]
			var pl: Dictionary = {"s": o["s"].duplicate(), "tl": o["tl"], "tf": o["tf"], "tv": o["tv"], "age": age, "dev": 1, "full": "s%d" % i, "name": "s%d" % i}
			if spec != "":
				pl["spec"] = spec
			tt += Allenamenti.train_category(sim.rng, pl, Allenamenti.CATS[0], 1.0)["gain"]
		return tt / 200.0
	var r_y: float = gain_of.call(19.0, "reg") / gain_of.call(19.0, "")
	var r_o: float = gain_of.call(33.0, "reg") / gain_of.call(33.0, "")
	# intesa: simmetrica, solo per la tua squadra e con effetti contenuti
	sim.g.duo = {sim.intesa.duo_key("Anna", "Bruno"): 1}
	var a1: Dictionary = {"t": 0, "full": "Anna"}
	var b1: Dictionary = {"t": 0, "full": "Bruno"}
	var c1: Dictionary = {"t": 1, "full": "Bruno"}
	var sym: bool = sim.intesa.duo_of(a1, b1) == 1.0 and sim.intesa.duo_of(b1, a1) == 1.0
	var mine: bool = sim.intesa.duo_of(a1, c1) == 0.0
	sim.g.duo = {}
	return [row("Specializzazione: punti in più per seduta a 19 anni", ("+" if r_y >= 1.0 else "") + Js.stringa(Js.arrotonda((r_y - 1.0) * 100.0)) + "%", r_y >= 1.1 and r_y <= 1.35, "tra +10% e +35%"),
		row("Specializzazione: vantaggio a 33 anni, più basso di quello a 19", ("+" if r_o >= 1.0 else "") + Js.stringa(Js.arrotonda((r_o - 1.0) * 100.0)) + "%", r_o < r_y and r_o <= 1.16, "rendimenti decrescenti con l’età"),
		row("Intesa: simmetrica, solo per la tua squadra, bonus contenuti", "sì" if (sym and mine) else "no", sym and mine and Intesa.DUO_SIG <= 0.12 and Intesa.DUO_DROP <= 0.35)]


func _p_crescita() -> Array:
	var gain: Callable = func(age: float) -> float:
		var ro: Array = GenerazioneRose.make_roster(60, "cresc" + Js.stringa(age))
		var tt: float = 0.0
		for o in ro:
			o["age"] = age
			o["dev"] = 1
			var b: float = Overall.ovr_x(o)
			for i in 15:
				Progressione.grow_by(sim.rng, o, Progressione.sim_parts(sim.rng, o, 1.0), Progressione.XP_ROLE[Overall.pos_of(o)])
			tt += Overall.ovr_x(o) - b
		return tt / ro.size()
	var g18: float = gain.call(18.0)
	var g26: float = gain.call(26.0)
	var g34: float = gain.call(34.0)
	var xp: float = _media(base, func(m: Dictionary) -> float: return m["xp"]) if base != null else 30.0
	var per: Dictionary = {}
	for c in Allenamenti.CATS:
		var ro: Array = GenerazioneRose.make_roster(60, "all" + c["id"])
		var tt: float = 0.0
		for o in ro:
			o["age"] = 24
			o["dev"] = 1
			for i in 20:
				tt += Allenamenti.train_category(sim.rng, o, c)["gain"]
		per[c["id"]] = tt / ro.size() / 20.0
	var mx: float = -INF
	var mn: float = INF
	for v in per.values():
		mx = maxf(mx, v)
		mn = minf(mn, v)
	# anteprima degli allenamenti: i punti attesi (trainExpect) devono corrispondere a quelli che arrivano davvero, in media
	var ex: float = 0.0
	var re: float = 0.0
	for c in Allenamenti.CATS:
		var ro: Array = GenerazioneRose.make_roster(60, "exp" + c["id"])
		for o in ro:
			o["age"] = 23
			o["dev"] = 1
			ex += Allenamenti.train_expect(o, c, 1.0) * 40.0
			for i in 40:
				var cl: Dictionary = o.duplicate()
				cl["s"] = o["s"].duplicate()
				re += Allenamenti.train_category(sim.rng, cl, c, 1.0)["gain"]
	var parti: PackedStringArray = PackedStringArray()
	for c in Allenamenti.CATS:
		parti.append(c["name"] + " " + fx(per[c["id"]], 2))
	return [row("Overall guadagnato in 15 partite (18, 26, 34 anni)", "+" + fx(g18, 1) + ", +" + fx(g26, 1) + ", +" + fx(g34, 1), g18 > g26 and g26 > g34 and g34 >= 0.0 and g18 <= 6.0, "i giovani crescono di più"),
		row("Esperienza di una partita giocata e di una simulata", fx(xp, 1) + " e 30,0", xp >= 20.0 and xp <= 38.0, "devono essere vicine"),
		row("Anteprima degli allenamenti: punti attesi e punti arrivati davvero", fx(ex, 0) + " e " + fx(re, 0), absf(ex - re) <= re * 0.15, "scarto al massimo del 15%"),
		row("Punti per seduta di allenamento, per indirizzo", ", ".join(parti), mx <= mn * 2.6, "nessun indirizzo oltre due volte e mezza un altro")]


func _p_i34() -> Array:
	var g: StatoPartita = sim.g
	var ra: Array = ros(62, "a")
	var rb: Array = ros(62, "b")
	for o in ra:
		o["s"]["vis"] = 90
	prepara(ra, rb, true, [0, 1])
	sim.prep.apply_form()
	g.start_rec = 1.0
	g.next_rec = 1.0
	var nb: int = 0
	var na: int = 0
	var full_b: int = 0
	var full_a: int = 0
	var nn: int = maxi(60, n * 10)
	for i in nn:
		sim.schier.place_teams(0)
		g.sch["att"] = "i34"
		g.opp["def"] = "man_out"
		g.rep = [{"k": "", "n": 0}, {"k": "", "n": 0}]
		var p: GiocatoreSim = g.puller
		p.s["spa"] = 99
		p.s["lan"] = 99
		sim.ia_lanc.do_pull(0.62, 0.0 if dir_of(1) > 0.0 else PI)
		g.skip = true
		var st: Dictionary = {"first": null}
		var log: PackedStringArray = PackedStringArray()
		_possesso(0, func() -> bool:
			var pb: Variant = g.pb[0] if g.pb.size() > 0 else null
			var f: Variant = g.flight
			if pb != null and pb["active"] and st["first"] == null:
				st["first"] = pb["id"]
			if f != null and f["team"] == 0 and f.get("_t") == null:
				f["_t"] = 1
				if pb != null and pb["active"] and f["intended"] != null:
					log.append(str(pb["id"]) + Js.stringa(pb["phase"]) + str(pb["role"].get(f["intended"].id)))
			return false)
		g.skip = false
		g.mode = "play"
		if st["first"] == "i34b":
			nb += 1
		elif st["first"] == "i34a":
			na += 1
		var sq: String = " ".join(log)
		if sq.contains("i34b1C4") and sq.contains("i34b2C3"):
			full_b += 1
		if sq.contains("i34a0C2") and sq.contains("i34a1C4"):
			full_a += 1
	var p_b: float = nb / maxf(1.0, nb + na)
	return [row("1 in 3-4: variante B scelta circa 7 volte su 10", pc(p_b), p_b >= 0.55 and p_b <= 0.85),
		row("1 in 3-4 con Visione 90: sequenze complete (B: C4 che torna, poi lungo a C3; A: C2 sotto, poi C4)", "B %d, A %d su %d" % [full_b, full_a, nn], full_b >= nn * 0.15 and full_a >= nn * 0.08, "i passaggi seguono lo schema disegnato")]


func _p_brick() -> Array:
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
	prepara_auto_form()
	var fwd: float = 0.0 if dir_of(0) > 0.0 else PI
	var kk: int = 12
	# BRICK: pull fuori dal campo (di lato). Appena il disco e' preso tutti sono al loro posto: i difensori accanto al loro uomo, nessuna attesa
	var b_ok: int = 0
	var b_far: int = 0
	var b_wait: int = 0
	for i in kk:
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(0.99, fwd + (1.25 if i % 2 == 1 else -1.25))
		if g.pull == null or not g.pull["oob"]:
			continue
		_tick(60 * 12, func() -> bool: return g.pull == null and g.holder != null)
		var h: GiocatoreSim = g.holder
		var d: Array = t[1 - g.poss]
		if h == null or not g.brick or g.open:
			continue
		b_ok += 1
		for q in d:
			if q.mark == null or MathJs.hypot(q.x - q.mark.x, q.y - q.mark.y) > 3.2:
				b_far += 1
				break
		var tt: float = _tick(60 * 6, func() -> bool: return g.holder != h or g.mode != "play") / 60.0
		if tt >= 4.5:
			b_wait += 1
	# PARTENZA DAL CENTRO: dopo il pull chi ha il disco lontano dal centro passa all'handler centrale; nessuno taglia finche' il disco non e' a lui
	var p_n: int = 0
	var p_h1: int = 0
	var p_c: int = 0
	var p_cut: int = 0
	var p_go: int = 0
	var p_t: float = 0.0
	var p_f: int = 0
	var p_h1f: int = 0
	var kp: int = 24
	for i in kp:
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(0.8, fwd)
		if g.pull == null or g.pull["oob"]:
			continue
		_tick(60 * 12, func() -> bool: return g.pull == null and g.holder != null)
		var h2: GiocatoreSim = g.holder
		if h2 == null or h2.t != 1:
			continue
		h2.y = 4.0 if i % 2 == 1 else Campo.FIELD_W - 4.0
		h2.vx = 0.0
		h2.vy = 0.0
		g.pb[1] = null
		sim.playbook.start_play(1)
		var pb: Variant = g.pb[1]
		if pb == null or not pb["prep"]:
			continue
		p_n += 1
		var stc: Dictionary = {"cut": false}
		var fol: bool = pb["follow"].get(h2.id, false) and pb["rp"].get("H1") != null and pb["follow"].get(pb["rp"]["H1"].id, false)
		if fol:
			p_f += 1
		var t2: float = _tick(60 * 8, func() -> bool:
			if pb["stage"] != "set":
				stc["cut"] = true
			return g.flight != null) / 60.0
		if g.flight == null:
			continue
		p_t += t2
		if stc["cut"]:
			p_cut += 1
		var inten: Variant = g.flight["intended"]
		if inten != null and pb["role"].get(inten.id) == "H1":
			p_h1 += 1
			if fol:
				p_h1f += 1
		if absf(g.flight["ty"] - Campo.MID) <= Playbook.PB_CENTER + 1.0:
			p_c += 1
		_tick(60 * 6, func() -> bool: return g.flight == null)
		if g.holder != null and g.holder.t == 1 and pb["active"] and not pb["prep"]:
			_tick(60 * 3, func() -> bool: return pb["stage"] == "go")
			if pb["stage"] == "go":
				p_go += 1
	# PULL IN MEZZO AL CAMPO O DENTRO LA META: chi va a prenderlo non sale con gli altri (PULL_BACK) e lo prende al volo
	var f_n: int = 0
	var f_air: int = 0
	var f_up: int = 0
	var kf: int = maxi(40, n * 6)
	for i in kf:
		sim.schier.place_teams(1)
		sim.ia_lanc.do_pull(0.62 if i % 2 == 1 else 0.8, fwd)
		if g.pull == null or g.pull["oob"]:
			continue
		var pu: Dictionary = g.pull
		var c: GiocatoreSim = pu["catcher"]
		f_n += 1
		var land: int = -1
		var cnt: int = 0
		var up: bool = false
		while cnt < 60 * 20 and g.pull != null:
			cnt += 1
			update()
			if g.pull != null and g.pull.get("fw") != null:
				for j in g.pull["fw"]:
					if int(j) < t[g.poss].size() and t[g.poss][int(j)] == c:
						up = true
			if g.pull != null and g.pull.get("landed", false) and land < 0:
				land = cnt
		if up:
			f_up += 1
		if land >= 0 and cnt - land <= 19 and g.holder == c:
			f_air += 1
	var pass_dopo: String = (" (passaggio dopo " + fx(p_t / p_n, 1) + " s)") if p_n > 0 else ""
	return [row("Brick: difensori accanto al loro uomo appena si riparte, e l’attacco lancia entro 4,5 secondi", "%d brick, %d difese fuori posto, %d attese" % [b_ok, b_far, b_wait], b_ok >= maxi(2, kk / 2 - 2) and b_far == 0 and b_wait == 0, "nessuna attesa"),
		row("Pull in campo: chi va a prenderlo resta dietro e lo prende al volo", "%d al volo su %d, %d volte tra quelli che salgono" % [f_air, f_n, f_up], f_up == 0 and f_air >= f_n * 0.7, "mai tra quelli che salgono, al volo almeno 7 su 10"),
		row("Partenza dal centro: chi ha preso il pull lontano dal centro passa all’handler centrale", "%d su %d tra chi segue lo schema (%d su %d in tutto), vicino al centro %d" % [p_h1f, p_f, p_h1, p_n, p_c], p_n >= kp - 6 and p_f >= p_n * 0.5 and p_h1f >= p_f * 0.9 and p_c >= p_h1 * 0.9, "il primo passaggio va al centro"),
		row("Partenza dal centro: nessun taglio prima del passaggio, poi lo schema parte", ("%d tagli in anticipo" % p_cut if p_cut > 0 else "nessun taglio in anticipo") + ", parte %d volte su %d" % [p_go, p_h1] + pass_dopo, p_cut == 0 and p_go >= p_h1 * 0.7 and p_n > 0 and p_t / p_n <= 4.0, "passaggio entro 4 s")]
