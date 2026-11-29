class_name SuiteMotore
extends RefCounted
## Suite di prova del motore (porting di 14-test.js): partite IA contro IA e prove mirate che controllano stabilita', ritmo e regole, equilibrio degli schemi,
## peso della forza e degli attributi, pull, vento, timeout, schemi, mira, gittata, duelli, poser, superpoteri. Ogni passo usa il suo generatore casuale
## (seme + i * 7919) e restituisce righe {name, val, ok, note} identiche a quelle della PWA (tests/parita/test_suite_motore.gd).
## La usano i test (CI) e, dalla tappa M6, la Diagnostica nel gioco. I passi di Ultimate Team arrivano con la tappa M10 (dominio/ultimate_team).
## Il motore non legge l'orologio: chi chiama puo' passare `orologio` (millisecondi) per il passo «Prestazioni».

const LANE_MAX: float = 0.14   # linee di passaggio verso chi taglia chiuse da un compagno che non taglia
const REV_MAX: float = 6.0     # ripensamenti al minuto
const RINVIATI: Dictionary = {"Pacchetti di Ultimate Team": "M10", "Potenziamenti di Ultimate Team": "M10", "Real player di Ultimate Team": "M10", "Equipaggiamento di Ultimate Team": "M10"}

var n: int = 6
var seed: int = 2026
var base: Variant = null   # le partite del primo passo (S.base)
var ms: float = 0.0        # millisecondi per partita (S.ms)
var orologio: Callable = Callable()
var sim: MatchSim
var _hq: Dictionary = {}   # p._hq della PWA (solo per le prove): ultime velocita' di ogni attaccante
var _passi: Array = []


func _init(n_partite: int = 6, seme: int = 2026) -> void:
	n = maxi(2, n_partite)
	seed = seme
	sim = MatchSim.new()
	sim.prep.init_teams()   # lo stato della PWA appena caricata (initTeams, resetStats)
	_passi = [
		["Stabilità, ritmo e regole", _p_stabilita], ["Equilibrio degli schemi", _p_equilibrio], ["Forza delle squadre: partite giocate e simulate", _p_forza],
		["Peso degli attributi", _p_attributi], ["Crescita dei giocatori", _p_crescita], ["Pull e difesa automatica", _p_pull], ["Durata della partita", _p_durata],
		["Vento", _p_vento], ["Timeout", _p_timeout], ["Adattamento della difesa e aderenza agli schemi", _p_adattamento], ["Cambia tutti e 7", _p_cambia7],
		["Compagni lontani dal portatore e tuffi che finiscono", _p_lontani], ["Brick e partenza dal centro dopo il pull", _p_brick], ["Disco fuori dal campo", _p_fuori],
		["Mira e chiamate", _p_mira], ["Gittata, fiducia e cognomi", _p_gittata], ["Duelli e letture dell’IA", _p_duelli], ["Specializzazioni e intesa", _p_spec],
		["Pacchetti di Ultimate Team", Callable()], ["Potenziamenti di Ultimate Team", Callable()], ["Real player di Ultimate Team", Callable()],
		["Livelli dell’IA", _p_livelli], ["Tratto Poser", _p_poser], ["Prestazioni", _p_prestazioni], ["Schema 1 in 3-4", _p_i34], ["Ripresa dalla linea di meta", _p_ripresa],
		["Salto da fermo o in corsa nella scena laterale", _p_salto], ["Equipaggiamento di Ultimate Team", Callable()], ["Superpoteri: i nove eroi e le combo", _p_superpoteri]]


func numero_passi() -> int:
	return _passi.size()


func nome_passo(i: int) -> String:
	return _passi[i][0]


## Il passo i e' portato? (quelli di Ultimate Team arrivano con la tappa indicata in RINVIATI)
func portato(i: int) -> bool:
	return (_passi[i][1] as Callable).is_valid()


func chiudi() -> void:
	sim.chiudi()


## PWA: selfTestRun(S,i). Esegue il passo i col suo generatore casuale; suoni, stacchi e scritte restano spenti (i ganci sono vuoti).
func esegui_passo(i: int) -> Array:
	var g: StatoPartita = sim.g
	var c0: Variant = g.opt.get("cine")
	g.opt["cine"] = false
	sim.rng = Rng.new(seed + i * 7919)
	var righe: Array
	if not portato(i):
		righe = [row(_passi[i][0], "rinviato alla tappa " + RINVIATI.get(_passi[i][0], "?"), false, "serve il dominio di Ultimate Team")]
	else:
		righe = (_passi[i][1] as Callable).call()
	g.opt["cine"] = c0
	g.auto = false
	g.skip = false
	sim.vento.set_wind(0.0, 0.0)
	g.fix = null
	g.in_match = false
	g.drill = null
	g.mode = "menu"
	return righe


# ---------------------------------------------------------------- aiuti (come in selfTestPlan)

static func row(name: String, val: Variant, esito: bool, note: String = "") -> Dictionary:
	return {"name": name, "val": val, "ok": esito, "note": note}


static func pc(x: float) -> String:
	return Js.stringa(Js.arrotonda(x * 100.0)) + "%"


static func fx(x: float, d: int) -> String:
	return Js.to_fixed(x, d)


static func avg(a: Array) -> float:
	var t: float = 0.0
	for x in a:
		t += x
	return t / maxf(1.0, float(a.size()))


func ros(pw: float, tag: String) -> Array:
	return GenerazioneRose.make_roster(pw, "test|" + tag)


func run(ra: Array, rb: Array, k: int, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in k:
		var oo: Dictionary = o.duplicate()
		oo["rec"] = i % 2
		out.append(test_match(ra, rb, oo))
	return out


func sch_reset() -> void:
	sim.g.sch.merge({"att": "vert", "def": "man_out"}, true)
	sim.g.opp.merge({"att": "vert", "def": "man_out"}, true)


func margin(lista: Array) -> float:
	var a: Array = []
	for m in lista:
		a.append(m["score"][0] - m["score"][1])
	return avg(a)


## Preparazione comune di molti passi: le due rose, newGame e i parametri di una partita IA contro IA.
func prepara(ra: Array, rb: Array, auto: bool = true, lvl: Array = [0, 0]) -> void:
	var g: StatoPartita = sim.g
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	sim.prep.new_game()
	g.auto = auto
	g.lvl = [float(lvl[0]), float(lvl[1])]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false


func update() -> void:
	sim.punto.update(1.0 / 60.0)


func dir_of(team: int) -> float:
	return sim.g.dir[team]


# ---------------------------------------------------------------- testMatch

## PWA: testMatch(ra,rb,o). Una partita IA contro IA: punteggio, statistiche e controlli (blocchi, numeri, ripensamenti, linee di passaggio chiuse).
func test_match(ra: Array, rb: Array, o: Dictionary = {}) -> Dictionary:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = o.get("fix")
	sim.prep.new_game()
	if o.get("len"):
		g.target = float(o["len"])
	if o.get("wind"):
		sim.vento.set_wind(o["wind"][0], o["wind"][1])
	g.auto = true
	var lv: float = float(int(o.get("lvl", 0)))
	g.lvl = [lv, lv]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false
	sim.prep.apply_form()
	if o.has("hero"):
		g.hero_on = true
		sim.eroi.hero_init(sim.eroi.hero_rand(), sim.eroi.hero_rand())
		if not (o["hero"] is int and o["hero"] == 1):
			sim.eroi.hero_assign(t[0], g.hk[0])
		if not (o["hero"] is int and o["hero"] == 0):
			sim.eroi.hero_assign(t[1], g.hk[1])
	g.start_rec = float(int(o.get("rec", 0)))
	g.next_rec = g.start_rec
	sim.schier.start_point(int(g.start_rec))
	var dt: float = 1.0 / 60.0
	var r: Dictionary = {"time": 0.0, "nan": 0, "stuck": false, "hold": 0, "pts": 0, "ptT": [], "rev": 0, "revT": 0.0, "halfAt": -1, "lane": 0, "laneT": 0}
	var stato: Dictionary = {"pt": 0.0, "last": 0, "rec": -1, "fr": 0}
	var step: Callable = func() -> void:
		sim.punto.update(dt)
		r["time"] += dt
		stato["pt"] += dt
		stato["fr"] += 1
		if g.mode == "half":
			r["halfAt"] = int(maxf(g.score[0], g.score[1]))
			sim.punto.start_second_half()
		if stato["rec"] < 0 and g.mode == "ready":
			stato["rec"] = g.poss
		var tot: int = int(g.score[0] + g.score[1])
		if tot != stato["last"]:
			var sc: int = int(g.banner["team"]) if g.banner != null else (0 if g.score[0] > g.score[1] else 1)
			if sc == stato["rec"]:
				r["hold"] += 1
			r["pts"] += 1
			r["ptT"].append(stato["pt"])
			stato["pt"] = 0.0
			stato["last"] = tot
			stato["rec"] = -1
		if stato["pt"] > 240.0:
			r["stuck"] = true
			return
		if stato["fr"] % 6 == 0:   # ripensamenti: chi non ha il disco, mentre il portatore aspetta, inverte la corsa
			if g.mode == "play" and g.holder != null and g.flight == null and g.pull == null and g.hold_t > 1.0:
				var hh: GiocatoreSim = g.holder   # linee di passaggio intasate: un compagno che non taglia sta a meno di 2 m dalla linea tra il portatore e chi taglia
				for c in t[g.poss]:
					if c == hh or not sim.ia_att.cutting(c):
						continue
					var vx: float = c.x - hh.x
					var vy: float = c.y - hh.y
					var l2: float = vx * vx + vy * vy
					if l2 < 25.0:
						continue
					r["laneT"] += 1
					for q in t[g.poss]:
						if q == hh or q == c or sim.ia_att.cutting(q):
							continue
						var u: float = ((q.x - hh.x) * vx + (q.y - hh.y) * vy) / l2
						if u < 0.15 or u > 0.9:
							continue
						if MathJs.hypot(hh.x + vx * u - q.x, hh.y + vy * u - q.y) < 2.0:
							r["lane"] += 1
							break
				for p in t[g.poss]:
					if p == g.holder:
						_hq[p] = null
						continue
					if _hq.get(p) == null:
						_hq[p] = []
					var qq: Array = _hq[p]
					var sp: float = MathJs.hypot(p.vx, p.vy)
					qq.append([p.vx, p.vy])
					if qq.size() > 4:
						qq.pop_front()
					r["revT"] += 0.1
					if qq.size() == 4 and sp > 2.5:
						var o0: Array = qq[0]
						var so: float = MathJs.hypot(o0[0], o0[1])
						if so > 2.5 and (o0[0] * p.vx + o0[1] * p.vy) / (so * sp) < -0.5:
							r["rev"] += 1
							qq.clear()
			else:
				for p in t[0] + t[1]:
					_hq[p] = null
		if stato["fr"] % 30 == 0:
			for p in t[0] + t[1]:
				if is_nan(p.x) or is_inf(p.x) or is_nan(p.y) or is_inf(p.y):
					r["nan"] += 1
					p.x = 50.0
					p.y = 18.0
	var fps: float = float(o.get("fps", 60))
	var remainder: float = 0.0
	var passo: Callable = func(_d: float) -> bool:
		step.call()
		return g.mode != "over" and not r["stuck"] and r["time"] < 3600.0
	while g.mode != "over" and not r["stuck"] and r["time"] < 3600.0:
		remainder = sim.punto.advance_simulation(remainder, 1.0 / fps, passo)
	r["score"] = g.score.duplicate()
	r["st"] = g.st.duplicate(true)
	var xp: float = 0.0
	for p in sim.sq:
		if p.m["pts"] > 0:
			xp += Progressione.xp_total(p.m) * Progressione.XP_ROLE[Overall.pos_of({"s": p.s, "role": p.role})]
	r["xp"] = xp / 7.0 * sim.durata.len_k()
	sim.prep.restore_form()
	return r


func _somma(lista: Array, f: Callable) -> float:
	var t: float = 0.0
	for m in lista:
		t += f.call(m)
	return t


func _media(lista: Array, f: Callable) -> float:
	var a: Array = []
	for m in lista:
		a.append(f.call(m))
	return avg(a)


func _ora() -> float:
	return float(orologio.call()) if orologio.is_valid() else 0.0


# ---------------------------------------------------------------- passi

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

func _da_portare(nome: String) -> Array:
	return [row(nome, "da portare", false, "passo non ancora portato")]


## setSquad, applyRoster e newGame come all'inizio di molti passi (senza i parametri della partita IA contro IA).
func _base(ra: Array, rb: Array) -> void:
	var g: StatoPartita = sim.g
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	sim.prep.new_game()


static func _insieme(ids: Array) -> String:
	var a: Array = ids.duplicate()
	a.sort()
	var t: PackedStringArray = PackedStringArray()
	for x in a:
		t.append(Js.stringa(x))
	return ",".join(t)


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
	ruoli.sort()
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


func _fresh() -> void:
	prepara_auto_form()


## newGame e parametri della partita IA contro IA, forma del giorno, calma (fresh() del passo «Disco fuori»).
func prepara_auto_form() -> void:
	var g: StatoPartita = sim.g
	sim.prep.new_game()
	g.auto = true
	g.lvl = [0.0, 0.0]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false
	sim.prep.apply_form()
	sim.vento.set_wind(0.0, 0.0)


func _tick(massimo: int, stop: Callable) -> int:
	var c: int = 0
	while c < massimo and not stop.call():
		c += 1
		update()
	return c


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


## Gioca un possesso della squadra che riceve il pull finche' ha il disco (G.skip: la difesa automatica si risolve da sola). Ritorna i fotogrammi giocati.
func _possesso(team: int, ogni: Callable = Callable(), massimo: int = 14400) -> int:
	var g: StatoPartita = sim.g
	var c: int = 0
	while c < massimo and g.mode == "play" and g.poss == team:
		c += 1
		update()
		if ogni.is_valid() and ogni.call() == true:
			break
	return c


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
		var share: float = _media(lista, func(m: Dictionary) -> float: return m["score"][0] / (m["score"][0] + m["score"][1]))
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


static func _sn(v: bool) -> String:
	return "sì" if v else "no"


func _p_superpoteri() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	var e: Superpoteri = sim.eroi
	var ra: Array = ros(62, "ha")
	var rb: Array = ros(62, "hb")
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	sim.prep.new_game()
	var rk: Array = e.hero_rand()
	e.hero_init(rk, rk)
	e.hero_assign(t[0], rk)
	var distinti: Dictionary = {}
	for k in rk:
		distinti[k] = true
	var con_eroe: int = 0
	for x in t[0]:
		if x.hero != null:
			con_eroe += 1
	var three: bool = rk.size() == Superpoteri.HERO_N and distinti.size() == Superpoteri.HERO_N and con_eroe == Superpoteri.HERO_N
	for k in rk:
		if e.hero_of(0, k) == null:
			three = false
	g.hero_on = true
	e.hero_init()
	e.hero_assign(t[0])
	e.hero_assign(t[1])   # per provare i poteri: tutti in campo
	var lu: GiocatoreSim = e.hero_of(0, "lupo")
	var gi: GiocatoreSim = e.hero_of(0, "giraffa")
	var po: GiocatoreSim = e.hero_of(0, "polpo")
	var q: GiocatoreSim = null
	for x in t[1]:
		if x.hero != "giraffa":
			q = x
			break
	g.mode = "play"
	g.pull = null
	for tm in [0, 1]:
		for k in Superpoteri.HERO_K:
			g.hz[tm][k] = 0.0
	var base_s: Dictionary = lu.s
	var v0: float = lu.s.vel
	var used: bool = e.hero_use(0, "lupo")
	var v_u: float = lu.s.vel
	var up: bool = used and lu.s.vel >= minf(99.0, v0 + 10.0) and is_same(lu.hrb, base_s)
	var again: bool = not e.hero_use(0, "lupo")
	for i in int(ceilf(Superpoteri.HERO["lupo"]["dur"] * 10.0)) + 2:
		e.hero_tick(0.1)
	var back: bool = is_same(lu.s, base_s) and not (Superpoteri._n(lu.hx) > 0.0) and g.hz[0]["lupo"] > 0.0
	var f: Dictionary = {"high": true, "err": 0.0, "sp": {"cd": 0.0}, "intended": gi}
	var a_o: Dictionary = {"p": gi, "d": 0.8}
	var d_o: Dictionary = {"p": q, "d": 0.2}
	var reach: Callable = func(p: GiocatoreSim) -> float: return sim.prese.reach_of(f, p)
	gi._t = 0.0
	q._t = 0.0
	var s0: Dictionary = sim.prese.duel_score(f, a_o, d_o, reach)
	e.hero_use(0, "giraffa")
	var s1: Dictionary = sim.prese.duel_score(f, a_o, d_o, reach)
	var gir: bool = s1["sa"] - s1["sd"] > 80.0 and s1["sa"] - s1["sd"] > s0["sa"] - s0["sd"]
	var r0: float = sim.intercetti.lane_r(po, false)
	e.hero_use(0, "polpo")
	var pr: float = sim.intercetti.lane_r(po, false) / r0
	var pol: bool = pr > 2.0
	var fl: Dictionary = {"sx": 10.0, "sy": 20.0, "tx": 40.0, "ty": 20.0, "cx": 0.0, "cy": 0.0, "t": 1.0, "T": 2.0, "e": 1.0, "team": 0}
	var fs0: float = sim.lanci.flight_s(fl, 0.5)
	var p0: Dictionary = sim.lanci.flight_at(fl, fs0)
	var d0: float = MathJs.hypot(fl["tx"] - p0["x"], fl["ty"] - p0["y"])
	var turns: int = 0
	for i in 10:
		if e.hero_steer(fl, {"x": p0["x"], "y": p0["y"] + 30.0}, 0.05):
			turns += 1
	var p1: Dictionary = sim.lanci.flight_at(fl, fs0)
	var d1: float = MathJs.hypot(fl["tx"] - p1["x"], fl["ty"] - p1["y"])
	var ang: float = MathJs.atan2(fl["ty"] - p1["y"], fl["tx"] - p1["x"])
	var tk: bool = turns == 10 and MathJs.hypot(p1["x"] - p0["x"], p1["y"] - p0["y"]) < 1e-6 and absf(d1 - d0) < 1e-6 and absf(ang - Superpoteri.HERO_TK_ROT * 0.5) < 1e-3
	# clone: la copia non e' in T, chi marca il vero a volte la segue, chi lancia la conta tra i difensori; corre lontano dal vero e sparisce con lui
	var cl: GiocatoreSim = e.hero_of(0, "clone")
	g.poss = 0
	g.holder = null
	for x in t[0]:
		if x != cl and x.hero != "tele":
			g.holder = x
			break
	g.flight = null
	e.hero_use(0, "clone")
	var dc: Variant = g.dec[0]
	var c_ok: bool = dc != null and dc.fake == true and dc.o == cl and not t[0].has(dc) and e.hero_seen(0).size() == t[0].size() + 1 and e.hero_seen(0).has(dc)
	var mq: GiocatoreSim = t[1][0]
	var mk0: Variant = mq.mark
	mq.mark = cl
	var fooled: int = 0
	for i in 300:
		dc.fool.clear()
		if e.hero_mark_of(mq) == dc:
			fooled += 1
	var h0: GiocatoreSim = g.holder
	g.holder = cl
	dc.fool.clear()
	var sees: bool = e.hero_mark_of(mq) == cl
	g.holder = h0
	mq.mark = mk0
	for i in 25:
		e.hero_tick(0.1)
	var sep: float = MathJs.hypot(g.dec[0].x - cl.x, g.dec[0].y - cl.y) if g.dec[0] != null else 0.0
	e.hero_end(cl)
	var gone: bool = g.dec[0] == null
	# stregone: l'onda congela chi e' vicino (non chi e' lontano), poi il gelo passa; mietitore: gli avversari perdono energia, i tuoi no
	for k in Superpoteri.HERO_K:
		g.hz[1][k] = 99.0
	for x in t[1]:
		if Superpoteri._n(x.hx) > 0.0:
			e.hero_end(x)   # qui il computer non usa i suoi poteri (e chiude quelli in corso)
	var wz: GiocatoreSim = e.hero_of(0, "ghiaccio")
	var qs: Array = []
	for x in t[1]:
		if x.hero != "lupo":
			qs.append(x)
	var qn: GiocatoreSim = qs[0]
	var qf: GiocatoreSim = qs[1]
	qn.x = clampf(wz.x + 3.0, 1.0, Campo.FIELD_L - 1.0)
	qn.y = wz.y
	qf.x = wz.x - 35.0 if wz.x > Campo.FIELD_L / 2.0 else wz.x + 35.0
	qf.y = wz.y
	var vn0: float = sim.mov.vmax_of(qn)
	var vf0: float = sim.mov.vmax_of(qf)
	e.hero_use(0, "ghiaccio")
	var vn1: float = sim.mov.vmax_of(qn)
	var vf1: float = sim.mov.vmax_of(qf)
	for i in int(Superpoteri.ICE_T * 10.0) + 2:
		e.hero_tick(0.1)
	var vn2: float = sim.mov.vmax_of(qn)
	var ice: bool = vn1 < vn0 * 0.6 and vf1 == vf0 and vn2 == vn0 and not (Superpoteri._n(qn.frz) > 0.0)
	var rp: GiocatoreSim = e.hero_of(0, "mietitore")
	for x in t[0] + t[1]:
		x.st = 100.0
	e.hero_use(0, "mietitore")
	var dk: float = e.hero_drain(t[1][0])
	var dm: float = e.hero_drain(t[0][0])
	for i in 20:
		e.hero_tick(0.1)
	var mx: float = -INF
	for x in t[1]:
		mx = maxf(mx, x.st)
	var drop: float = 100.0 - mx
	var mine: float = INF
	for x in t[0]:
		mine = minf(mine, x.st)
	var reap: bool = drop >= 9.0 and mine == 100.0 and dk == Superpoteri.REAP_K and dm == 1.0 and Superpoteri._n(rp.hx) > 0.0
	e.hero_end(rp)
	# signore del vento: la sua squadra lancia piu' lontano, l'altra piu' corto; finita la trasformazione torna tutto com'era
	e.hero_assign(t[0], ["vento"])
	var vt: GiocatoreSim = e.hero_of(0, "vento")
	var a0: GiocatoreSim = t[0][0]
	var b0: GiocatoreSim = t[1][0]
	var ma: float = sim.gittata.throw_max(a0)
	var mb: float = sim.gittata.throw_max(b0)
	e.hero_use(0, "vento")
	var ma1: float = sim.gittata.throw_max(a0)
	var mb1: float = sim.gittata.throw_max(b0)
	var hw: Array = [e.hero_wind(0), e.hero_wind(1)]
	e.hero_end(vt)
	var wind: bool = ma1 == ma + Superpoteri.VENTO_R and mb1 == mb - Superpoteri.VENTO_R and hw[0] == 1.0 and hw[1] == -1.0 and sim.gittata.throw_max(a0) == ma and e.hero_wind(0) == 0.0
	# signore del tempo: in difesa lo stall avversario corre; in attacco il rallentatore per te, e per l'IA stall piu' lento e lanci piu' precisi
	e.hero_assign(t[0], ["tempo", "giraffa", "polpo", "ghiaccio"])
	for k in Superpoteri.HERO_K:
		g.hz[0][k] = 0.0
	g.auto = false
	g.mode = "play"
	g.pull = null
	g.flight = null
	g.dive_win = null
	var tp: GiocatoreSim = e.hero_of(0, "tempo")
	g.poss = 1
	g.holder = t[1][0]
	e.hero_use(0, "tempo")
	var sk1: float = e.hero_stall_k(1)
	g.poss = 0
	for x in t[0]:
		if x != tp:
			g.holder = x
			break
	g.tm_k = 1.0
	for i in 60:
		e.hero_time_tick(1.0 / 60.0)
	var slow: float = g.tm_k
	g.auto = true
	var sk0: float = e.hero_stall_k(0)
	var aim: float = e.hero_aim_k(0)
	g.auto = false
	var tempo_ok: bool = sk1 == Superpoteri.TEMPO_STALL and slow < 0.65 and sk0 == Superpoteri.TEMPO_OWN and aim == Superpoteri.TEMPO_AIM
	# combo: la barra si riempie con i passaggi completati, poi l'aggancio della giraffa mentre il signore del tempo e' trasformato fa partire «Volo lento»
	g.cb = [0.0, 0.0]
	g.cmb = [null, null]
	g.cbl = null
	e.combo_tick(0.0)
	var no_bar: bool = not e.combo_ready(0, "giraffa")
	g.st["cmp"][0] += 29
	e.combo_tick(0.01)
	var full: bool = g.cb[0] >= 1.0
	var gi2: GiocatoreSim = e.hero_of(0, "giraffa")
	var ok_r: bool = e.combo_ready(0, "giraffa")
	e.hero_use(0, "giraffa", true)
	var cmb_ok: bool = no_bar and full and ok_r and e.combo_on(0, "giraffa+tempo") and g.cb[0] == 0.0 and e.hero_reach(gi2) > 1.5 and not e.combo_ready(0, "polpo")
	for i in int(Superpoteri.COMBO_DUR * 10.0) + 2:
		e.combo_tick(0.1)
	var cmb_end: bool = g.cmb[0] == null
	for x in t[0]:
		if Superpoteri._n(x.hx) > 0.0:
			e.hero_end(x)
	g.tm_k = 1.0
	# le altre combo: ognuna cambia quello che deve (qui la combo si accende a mano, con gli eroi trasformati)
	e.hero_assign(t[0], ["lupo", "polpo", "vento", "giraffa", "tele", "mietitore", "ghiaccio"])
	for x in t[0]:
		if x.hero != null:
			x.hx = 5.0
			x.hxd = 5.0
	var cm: Callable = func(k: String) -> void: g.cmb = [{"k": k, "t": 5.0, "b0": 0}, null]
	var lw: GiocatoreSim = e.hero_of(0, "lupo")
	var gf: GiocatoreSim = e.hero_of(0, "giraffa")
	var cr: Array = []
	cm.call("lupo+polpo")
	g.poss = 1
	g.holder = t[1][0]
	cr.append(e.hero_stall_k(1) >= 1.5)
	cr.append(e.hero_aim_k(1) == 1.25)
	cm.call("lupo+vento")
	cr.append(absf(e.hero_slow(lw) - Superpoteri.COMBO_RUN) < 1e-9)
	cr.append(e.hero_drop_k(lw) == Superpoteri.COMBO_DROP)
	cm.call("giraffa+vento")
	cr.append(e.hero_range(0) == 2.0 * Superpoteri.VENTO_R)
	cm.call("giraffa+tele")
	cr.append(e.hero_drop_k(gf) == Superpoteri.COMBO_DROP)
	cr.append(e.hero_reach(gf) > 1.5)
	cm.call("tele+vento")
	var fl2: Dictionary = {"sx": 10.0, "sy": 20.0, "tx": 40.0, "ty": 20.0, "cx": 0.0, "cy": 0.0, "t": 1.0, "T": 2.0, "e": 1.0, "team": 0}
	var pp0: Dictionary = sim.lanci.flight_at(fl2, sim.lanci.flight_s(fl2, 0.5))
	var dd0: float = MathJs.hypot(fl2["tx"] - pp0["x"], fl2["ty"] - pp0["y"])
	for i in 20:
		e.hero_steer(fl2, {"x": fl2["tx"] + 30.0, "y": fl2["ty"]}, 0.1)
	var pp1: Dictionary = sim.lanci.flight_at(fl2, sim.lanci.flight_s(fl2, 0.5))
	var dd1: float = MathJs.hypot(fl2["tx"] - pp1["x"], fl2["ty"] - pp1["y"])
	cr.append(dd1 > dd0 + 5.0 and dd1 <= dd0 + Superpoteri.COMBO_EXT + 1e-6)
	cm.call("ghiaccio+mietitore")
	for k in Superpoteri.HERO_K:
		g.hz[0][k] = 99.0
		g.hz[1][k] = 99.0
	var qa: GiocatoreSim = t[1][0]
	var qb: GiocatoreSim = t[1][1]
	qa.frz = 3.0
	qb.frz = 0.0
	qa.st = 100.0
	qb.st = 100.0
	g.poss = 0
	g.holder = null
	e.hero_tick(0.5)
	cr.append(absf((100.0 - qa.st) - 2.0 * (100.0 - qb.st)) < 1e-6 and qb.st < 100.0)
	var combos_ok: bool = not cr.has(false)
	g.cmb = [null, null]
	for x in t[0] + t[1]:
		x.hx = 0.0
		x.frz = 0.0
	# IA: tra due compagni liberi allo stesso modo sceglie quello trasformato
	sim.schier.place_teams(0)
	g.pb = []
	g.flight = null
	g.poss = 0
	g.open = false
	g.mode = "play"
	var th: GiocatoreSim = t[0][0]
	var m1: GiocatoreSim = t[0][1]
	var m2: GiocatoreSim = t[0][2]
	th.x = 50.0
	th.y = Campo.MID
	m1.x = 50.0 + dir_of(0) * 14.0
	m2.x = m1.x
	m1.y = Campo.MID - 8.0
	m2.y = Campo.MID + 8.0
	g.holder = th
	for i in range(3, t[0].size()):
		t[0][i].x = 50.0 - dir_of(0) * 25.0
		t[0][i].y = 4.0 + (i - 3) * 4.0
	for i in t[1].size():
		t[1][i].x = 50.0 - dir_of(0) * 40.0
		t[1][i].y = 3.0 + i * 5.0
		t[1][i].mark = null
	for x in t[0] + t[1]:
		x.vx = 0.0
		x.vy = 0.0
		x.hero = null
		x.hx = 0.0
	var share: Callable = func() -> float:
		var aa: int = 0
		var bb: int = 0
		for i in 300:
			var qq: GiocatoreSim = sim.ia_lanc.ai_pick(th, false)["best"]
			if qq == m2:
				aa += 1
			elif qq == m1:
				bb += 1
		return float(aa) / maxi(1, aa + bb)
	var sh0: float = share.call()
	m2.hero = "polpo"
	m2.hx = 5.0
	var sh1: float = share.call()
	m2.hx = 0.0
	m2.hero = null
	# livelli di Ultimate Team: al livello 5 la trasformazione dura il 40% in piu' e la ricarica il 32% in meno
	var gl: GiocatoreSim = e.hero_of(0, "giraffa")
	if gl == null:
		gl = t[0][1]
	gl.hero = "giraffa"
	gl.hx = 0.0
	gl.hlv = 5
	g.hz[0]["giraffa"] = 0.0
	g.mode = "play"
	g.pull = null
	e.hero_use(0, "giraffa")
	var dur: float = Superpoteri.HERO["giraffa"]["dur"]
	var cd: float = Superpoteri.HERO["giraffa"]["cd"]
	var lv_ok: bool = absf(gl.hx - dur * 1.4) < 1e-6 and absf(g.hz[0]["giraffa"] - (dur * 1.4 + cd * 0.68)) < 1e-6
	e.hero_end(gl)
	gl.hlv = 0
	# (la squadra caricata online con gli eroi, utoPack e utoUnpack, e' di Ultimate Team: tappa M10)
	sim.schier.place_teams(0)
	var reset: bool = true
	for x in t[0] + t[1]:
		if Superpoteri._n(x.hx) > 0.0 or x.hrb != null or Superpoteri._n(x.frz) > 0.0:
			reset = false
	var both: Array = run(ra, rb, n, {"hero": "both"})
	var ok_b: bool = true
	var use_b: bool = true
	var con_st: int = 0
	for m in both:
		if m["stuck"] or m["nan"] > 0 or maxf(m["score"][0], m["score"][1]) != Campo.MATCH_TARGET:
			ok_b = false
		var h: Variant = m["st"].get("hero")
		if h != null:
			con_st += 1
		if not (h != null and h[0] > 0 and h[1] > 0):
			use_b = false
	var cr_t: PackedStringArray = PackedStringArray()
	for x in cr:
		cr_t.append(_sn(x))
	return [row("Tre eroi per squadra, ognuno col suo pulsante e il suo timer", ", ".join(PackedStringArray(rk)) if three else "no", three),
		row("Lupo mannaro: statistiche fisiche piu' alte, poi tornano com'erano e il timer riparte", "Velocità " + Js.stringa(v0) + " → " + Js.stringa(v_u) + ", poi " + ("di nuovo " + Js.stringa(lu.s.vel) if back else "non torna") + ("" if again else " (doppio uso!)"), up and back and again),
		row("Giraffa: vince i duelli in aria; Polpo: braccia piu' lunghe per intercettare", "duello " + Js.stringa(Js.arrotonda(s0["sa"] - s0["sd"])) + " → " + Js.stringa(Js.arrotonda(s1["sa"] - s1["sd"])) + ", raggio ×" + fx(pr, 1), gir and pol),
		row("Telecinetico: il disco cambia direzione, ma non la distanza che gli resta (e gira poco alla volta)", fx(d0, 1) + " m → " + fx(d1, 1) + " m, girato di " + Js.stringa(Js.arrotonda(ang * 180.0 / PI)) + "°", tk),
		row("Clone: la copia non prende dischi, inganna il marcatore e chi lancia, si allontana dal vero e sparisce con lui", "segue la copia " + Js.stringa(Js.arrotonda(fooled / 3.0)) + "% · dal vero " + fx(sep, 1) + " m", c_ok and fooled > 60 and fooled < 250 and sees and sep > 4.0 and gone),
		row("Stregone di ghiaccio: l'onda rallenta chi ha vicino, non chi e' lontano, e il gelo passa", "velocità " + fx(vn0, 1) + " → " + fx(vn1, 1) + " m/s (lontano " + fx(vf1, 1) + "), poi " + fx(vn2, 1), ice),
		row("Mietitore: gli avversari perdono energia in fretta (e gli scatti costano di più), i tuoi no", "−" + Js.stringa(Js.arrotonda(drop)) + " in 2 s, scatti ×" + Js.stringa(dk), reap),
		row("Signore del vento: i tuoi lanci arrivano piu' lontano, quelli avversari piu' corti, poi torna tutto come prima", "gittata " + Js.stringa(Js.arrotonda(ma)) + " → " + Js.stringa(Js.arrotonda(ma1)) + " m, avversari " + Js.stringa(Js.arrotonda(mb)) + " → " + Js.stringa(Js.arrotonda(mb1)) + " m", wind),
		row("Signore del tempo: stall avversario piu' veloce in difesa, rallentatore in attacco (per l'IA stall lento e lanci precisi)", "stall ×" + Js.stringa(sk1) + ", rallentatore " + Js.stringa(Js.arrotonda(slow * 100.0)) + "%, IA ×" + Js.stringa(sk0) + " e mira ×" + Js.stringa(aim), tempo_ok),
		row("Combo: la barra si riempie giocando, l'aggancio fa partire «Volo lento» e la barra si svuota", ("barra piena" if full else "barra vuota") + ", " + ("combo partita" if (e.combo_on(0, "giraffa+tempo") or not cmb_end) else "combo no") + (", poi finita" if cmb_end else ""), cmb_ok and cmb_end),
		row("Le altre combo: Branco, Corsa nel vento, Corrente ascensionale, Ascensore, Uragano, Gelo mortale", " ".join(cr_t), combos_ok),
		row("L'IA cerca i compagni trasformati: tra due ricevitori uguali sceglie quasi sempre l'eroe", Js.stringa(Js.arrotonda(sh0 * 100.0)) + "% → " + Js.stringa(Js.arrotonda(sh1 * 100.0)) + "%", sh1 >= 0.85 and sh1 > sh0 + 0.25),
		row("Livelli degli eroi (Ultimate Team): durata piu' lunga e ricarica piu' corta", "giraffa al livello 5: " + fx(dur * 1.4, 1) + " s", lv_ok),
		row("Squadra online con gli eroi: solo i titolari li portano e chi la scarica li ritrova", "rinviato alla tappa M10", false, "serve il dominio di Ultimate Team (utoPack, utoUnpack)"),
		row("A ogni punto le trasformazioni finiscono", _sn(reset), reset),
		row("Partite con gli eroi: finiscono regolarmente e le due IA usano i poteri", "%d su %d" % [con_st, n], ok_b and use_b)]
