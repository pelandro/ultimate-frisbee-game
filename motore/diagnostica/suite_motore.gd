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


func _p_equilibrio() -> Array:
	return _da_portare("Equilibrio degli schemi")


func _p_forza() -> Array:
	return _da_portare("Forza delle squadre")


func _p_attributi() -> Array:
	return _da_portare("Peso degli attributi")


func _p_crescita() -> Array:
	return _da_portare("Crescita dei giocatori")


func _p_pull() -> Array:
	return _da_portare("Pull e difesa automatica")


func _p_vento() -> Array:
	return _da_portare("Vento")


func _p_adattamento() -> Array:
	return _da_portare("Adattamento")


func _p_brick() -> Array:
	return _da_portare("Brick")


func _p_gittata() -> Array:
	return _da_portare("Gittata")


func _p_duelli() -> Array:
	return _da_portare("Duelli")


func _p_spec() -> Array:
	return _da_portare("Specializzazioni")


func _p_i34() -> Array:
	return _da_portare("Schema 1 in 3-4")


func _p_superpoteri() -> Array:
	return _da_portare("Superpoteri")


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
