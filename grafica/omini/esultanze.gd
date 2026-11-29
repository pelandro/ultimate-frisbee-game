class_name Esultanze
extends RefCounted
## Le esultanze dopo la meta (solo la tua squadra). PWA: 20-ui/27-esultanze.js. Mentre scorre la fascia META! (g.banner.t da 2,4 a 0, dopo l'eventuale replay)
## chi ha segnato esulta: spike, petto contro petto, balletto, tuffo di festa, disco al cielo; sulla meta che vince la partita il trionfo (mucchio) e, se si
## vince all'universe, chi ha segnato si toglie la maglia e corre verso le tribune (universo). E' solo disegno: il motore non ne sa nulla e le posizioni vere
## non cambiano; l'unica cosa che passa al motore e' la durata della fascia dell'universo (ComandiGiocatore.allunga_banner).
## Il caso e' quello della grafica (`effetti.rng`), estratto nello stesso ordine di Math.random nella PWA, cosi' le prove di parita' sono esatte.
## Le pose passano da DisegnoOmini.puppet con pose «cel» e `cp` (mani, gambe, salto, accovacciata, vista); il disco di chi esulta lo disegna `disco`.

const CEL_UNI_X: float = 2.6   # secondi in piu' della fascia dell'universo
const CEL_UNI_OFF: float = 0.4   # secondi per sfilarsi la maglia
const KINDS: Array = ["spike", "petto", "ballo", "tuffo", "cielo"]
const SHOUT: Array = ["SIII!", "BOOM!", "DAJE!", "VAI!", "EVVAI!", "GRANDE!"]
const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W

var omini: DisegnoOmini
var cam: CameraPartita
var fx: Effetti
## Dall'app, a ogni fotogramma: replay della meta in corso (RP.on), «riduci animazioni».
var replay_on: bool = false
var riduci_animazioni: bool = false
## Allunga la fascia della meta (dell'universo): scrive nel motore (ComandiGiocatore.allunga_banner). Predefinito: scrive direttamente nel banner.
var allunga_banner: Callable = Callable()

var st: Variant = null      # l'esultanza in corso
var _ultima: String = ""
var _g: StatoPartita = null
var _fr: Variant = null     # celFr: le pose del fotogramma (Dictionary giocatore -> posa) o null


func _init(o: DisegnoOmini, c: CameraPartita, f: Effetti) -> void:
	omini = o
	cam = c
	fx = f


static func _sm(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


static func _out_q(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


func _scegli(a: Array) -> Variant:
	return a[int(fx.rng.prossimo() * a.size())]


## PWA: celOn(). L'esultanza in corso (null = nessuna: si saltella come sempre).
func in_corso(s: MatchSim) -> Variant:
	var g: StatoPartita = s.g
	_g = g
	var b: Variant = g.banner
	if g.mode != "banner" or b == null:
		st = null
		return null
	if int(b["team"]) != 0 or float(b["t"]) > 2.4 + float(b.get("cel_x", 0.0)) or replay_on or Js.vero(b.get("sim")) or riduci_animazioni or g.drill != null or not g.in_match:
		return null
	if st == null or not is_same(st["b"], b):
		st = _avvia(s, b)
	return st if st["kind"] != "" else null


## PWA: celStart(b). A inizio fascia: quale esultanza, chi partecipa e dove va.
func _avvia(s: MatchSim, b: Dictionary) -> Dictionary:
	var g: StatoPartita = s.g
	var sc: Variant = b.get("scorer")
	var e: Dictionary = {"b": b, "kind": "", "sc": sc, "m": {}, "ev": {}, "f": 1, "bub": false, "bt": 9.0, "shout": "", "len": 0.0}
	if sc == null or (sc as GiocatoreSim).t != 0 or not s.t[0].has(sc):
		return e
	var q0: GiocatoreSim = sc
	var A: Dictionary = ancora(q0.x, q0.y)
	var sx0: float = float(cam.sxw(q0.x))
	var mates: Array = []
	for q in s.t[0]:
		if q != q0:
			mates.append({"q": q, "d": MathJs.hypot(q.x - q0.x, q.y - q0.y), "sx": float(cam.sxw(q.x)) - sx0})
	mates = Js.ordina_stabile(mates, func(u: Dictionary, v: Dictionary) -> float: return u["d"] - v["d"])
	var win: bool = g.score[0] >= g.target and g.score[0] > g.score[1]
	var hero: bool = g.hero_on and Js.vero(q0.hero)
	e["f"] = -1 if q0.x > FIELD_L / 2.0 else 1
	var uni: bool = win and g.score[1] == g.target - 1 and g.score[0] == g.target
	if uni and mates.size() >= 2:
		e["kind"] = "universo"
		b["cel_x"] = CEL_UNI_X
		if allunga_banner.is_valid():
			allunga_banner.call(CEL_UNI_X)
		else:
			b["t"] += CEL_UNI_X
		e["len"] = 2.4 + CEL_UNI_X
	elif win and mates.size() >= 2:
		e["kind"] = "mucchio"
	else:
		var pool: Array = []
		for k in KINDS:
			if k != _ultima and not (k == "tuffo" and hero) and not (k == "petto" and not (mates.size() > 0 and mates[0]["d"] < 24.0)):
				pool.append(k)
		e["kind"] = _scegli(pool if not pool.is_empty() else ["spike"])
		_ultima = e["kind"]
	# il grido: a volte legato all'azione (presa in tuffo, in salto, huck), altrimenti a caso
	var lp: Variant = g.last_play if (b.get("kind") != "callahan" and g.last_play != null and g.last_play["pt"] == g.point_no and g.last_play["team"] == 0) else null
	var cx: Array = []
	if lp != null and lp["ck"] == "tuffo":
		cx.append("CHE TUFFO!")
	if lp != null and lp["ck"] == "salto":
		cx.append("CHE SALTO!")
	if lp != null and lp["gain"] >= 35:
		cx.append("HUCK!")
	e["shout"] = _scegli(cx) if (not cx.is_empty() and fx.rng.prossimo() < 0.6) else _scegli(SHOUT)
	var dA: float = MathJs.hypot(A["x"] - q0.x, A["y"] - q0.y)
	var m: Dictionary = e["m"]
	var aggiungi: Callable = func(q: GiocatoreSim, sx: float, sy: float, t1: float, o: Dictionary) -> void:
		var d: Dictionary = {"x0": q.x, "y0": q.y, "sx": sx, "sy": sy, "t1": t1}
		d.merge(o, true)
		m[q] = d
	aggiungi.call(q0, 0.0, 0.0, clampf(dA / 12.0, 0.12, 0.35) if dA > 0.4 else 0.0, {"role": "sc"})
	var t_run: Callable = func(d: float, v: float, a: float, z: float) -> float: return clampf(d / v, a, z)
	var kind: String = e["kind"]
	if kind == "petto":
		var mm: Dictionary = mates[0]
		var sg: int = 1 if mm["sx"] > 0.0 else (-1 if mm["sx"] < 0.0 else e["f"])
		e["s"] = sg
		aggiungi.call(mm["q"], sg * 10.0, -2.0, t_run.call(mm["d"], 14.0, 0.18, 0.5), {"role": "pt"})   # un passo piu' indietro: si vedono tutte e due le teste
		e["c0"] = maxf(maxf(0.45, m[mm["q"]]["t1"]), m[q0]["t1"]) + 0.02
	elif kind == "ballo":
		var ds: Array = []
		for u in mates:
			if u["d"] < 20.0 and ds.size() < 2:
				ds.append(u)
		ds = Js.ordina_stabile(ds, func(u: Dictionary, v: Dictionary) -> float: return u["sx"] - v["sx"])
		if ds.size() == 2:
			aggiungi.call(ds[0]["q"], -13.0, 0.0, t_run.call(ds[0]["d"], 13.0, 0.15, 0.45), {})
			aggiungi.call(ds[1]["q"], 13.0, 0.0, t_run.call(ds[1]["d"], 13.0, 0.15, 0.45), {})
		elif ds.size() == 1:
			aggiungi.call(ds[0]["q"], -13.0 if ds[0]["sx"] < 0.0 else 13.0, 0.0, t_run.call(ds[0]["d"], 13.0, 0.15, 0.45), {})
		e["bub"] = fx.rng.prossimo() < 0.4
		e["bt"] = 0.6
	elif kind == "tuffo":
		# scivola dal lato con meno giocatori davanti (e con lo spazio per farlo)
		var D: int = int(g.dir[0])
		var occupati: Callable = func(d: int) -> int:
			var n: int = 0
			for q in s.t[0] + s.t[1]:
				if q != q0 and absf(q.y - q0.y) < 3.5 and (q.x - q0.x) * d > 0.0 and (q.x - q0.x) * d < 12.0:
					n += 1
			return n
		var spazio: Callable = func(d: int) -> float: return FIELD_L - 1.0 - q0.x if d > 0 else q0.x - 1.0
		var ok: Callable = func(d: int) -> bool: return spazio.call(d) >= 10.0
		var dd: int
		if not ok.call(-D):
			dd = D
		elif not ok.call(D):
			dd = -D
		else:
			var bd: int = occupati.call(D)
			var bm: int = occupati.call(-D)
			dd = D if bd < bm else (-D if bm < bd else D)
		e["d"] = dd
		e["bub"] = fx.rng.prossimo() < 0.45
		e["bt"] = 1.55
	elif kind == "spike":
		e["bub"] = fx.rng.prossimo() < 0.45
		e["bt"] = 0.36
	elif kind == "cielo":
		e["bub"] = true
		e["bt"] = 1.48
	elif kind == "universo":
		# dove corre: verso le tribune (in alto), qualche metro verso il centro del campo, dentro lo schermo
		var top: float = ancora(q0.x, -99.0)["y"] + 24.0 / cam.s
		var Dd: Dictionary = {"x": clampf(A["x"] + e["f"] * 9.0, 4.0, FIELD_L - 4.0), "y": minf(top, A["y"])}
		e["D"] = Dd
		var dD: float = MathJs.hypot(Dd["x"] - A["x"], Dd["y"] - A["y"])
		e["run1"] = CEL_UNI_OFF + clampf(dD / 6.5, 1.1, 1.8)
		var md: Array = []
		for u in mates:
			md.append({"q": u["q"], "d": MathJs.hypot(u["q"].x - Dd["x"], u["q"].y - Dd["y"]), "sx": u["sx"]})
		md = Js.ordina_stabile(md, func(u: Dictionary, v: Dictionary) -> float: return u["d"] - v["d"])
		var run1: float = e["run1"]
		var va: Callable = func(u: Dictionary, sx: float, sy: float, role: String) -> void:
			var t0: float = fx.rnd(0.5, 0.9)   # partono quando lui e' gia' in corsa
			var t1: float = run1 + fx.rnd(0.0, 0.45)
			aggiungi.call(u["q"], sx, sy, 0.0, {"role": role, "t0": t0, "t1": t1, "D": true})
		va.call(md[0], -4.0, -1.0, "lift")
		va.call(md[1], 4.0, -1.0, "lift")
		var Ls: Array = [[-12.0, -3.0], [-9.0, 4.0], [-17.0, 1.0]]
		var Rs: Array = [[12.0, -3.0], [9.0, 4.0], [17.0, 1.0]]
		for i in range(2, md.size()):
			var u2: Dictionary = md[i]
			var sl: Variant = Ls.pop_front() if ((float(cam.sxw(u2["q"].x)) < float(cam.sxw(Dd["x"])) and not Ls.is_empty()) or Rs.is_empty()) else Rs.pop_front()
			if sl == null:
				break
			va.call(u2, sl[0], sl[1], "")
		var l0: float = run1
		for v in m.values():
			if v["role"] == "lift":
				l0 = maxf(l0, v["t1"])
		e["L0"] = l0 + 0.12
		e["shout"] = "UNIVERSE!"
		e["bub"] = true
		e["bt"] = e["L0"] + 0.25
	elif kind == "mucchio":
		var ls: Array = []
		for u in mates:
			if ls.size() < 2:
				ls.append(u)
		ls = Js.ordina_stabile(ls, func(u: Dictionary, v: Dictionary) -> float: return u["sx"] - v["sx"])
		aggiungi.call(ls[0]["q"], -4.0, -1.0, t_run.call(ls[0]["d"], 16.0, 0.15, 0.8), {"role": "lift"})
		aggiungi.call(ls[1]["q"], 4.0, -1.0, t_run.call(ls[1]["d"], 16.0, 0.15, 0.8), {"role": "lift"})
		var Lm: Array = [[-12.0, -3.0], [-9.0, 4.0], [-17.0, 1.0]]
		var Rm: Array = [[12.0, -3.0], [9.0, 4.0], [17.0, 1.0]]
		for i in range(2, mates.size()):
			var u3: Dictionary = mates[i]
			var sl2: Variant = Lm.pop_front() if ((u3["sx"] < 0.0 and not Lm.is_empty()) or Rm.is_empty()) else Rm.pop_front()
			if sl2 == null:
				break
			aggiungi.call(u3["q"], sl2[0], sl2[1], t_run.call(u3["d"], 16.0, 0.2, 1.0), {})
		e["L0"] = maxf(maxf(maxf(0.35, m[ls[0]["q"]]["t1"]), m[ls[1]["q"]]["t1"]), m[q0]["t1"]) + 0.08
	return e


## PWA: celAnchor(sc). Dove si esulta: dove ha segnato, ma sopra la fascia nera della meta (in basso) e sotto la barra in alto.
func ancora(sx: float, sy: float) -> Dictionary:
	var y: float = sy
	var lo: float = (cam.bar + 42 - cam.oyi) / cam.s
	var hi: float = (cam.vh - 66 - cam.oyi) / cam.s
	if lo < hi:
		y = clampf(y, lo, hi)
	return {"x": clampf(sx, 2.0, FIELD_L - 2.0), "y": clampf(y, 0.6, FIELD_W - 0.6)}


## PWA: celGo(e,a,A). Posizione lungo la corsa verso il posto (con t1 = 0 e' gia' li').
func _va(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var tx: float = A["x"] + e["sx"] / cam.s
	var ty: float = A["y"] + e["sy"] / cam.s
	var dx: float = tx - e["x0"]
	var dy: float = ty - e["y0"]
	var u: float = clampf(a / e["t1"], 0.0, 1.0) if e["t1"] > 0.0 else 1.0
	var k: float = _out_q(u)
	var d: float = MathJs.hypot(dx, dy)
	return {"x": e["x0"] + dx * k, "y": e["y0"] + dy * k, "run": u < 1.0 and d > 0.35, "dx": dx, "dy": dy, "ph": d * k * 1.9}


func _corsa(g: Dictionary, f: int) -> Dictionary:
	var view: int = 0
	if absf(g["dy"]) > absf(g["dx"]) * 1.3:
		view = 1 if g["dy"] < 0.0 else 2
	return {"wx": g["x"], "wy": g["y"], "f": (1 if g["dx"] > 0.0 else -1) if absf(g["dx"]) > 0.05 else f, "pose": "run", "ph": g["ph"], "run": 0.8, "view": view}


func _posa(g: Dictionary, f: int, cp: Variant, o: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"wx": g["x"], "wy": g["y"], "f": f, "pose": "cel" if cp != null else "cheer", "cp": cp}
	r.merge(o, true)
	return r


## PWA: celTuffoD(a). Metri percorsi (rincorsa, volo, scivolata che rallenta).
static func tuffo_d(a: float) -> float:
	if a < 0.28:
		return 2.5 * a / 0.28
	if a < 0.42:
		return 2.5 + 2.5 * (a - 0.28) / 0.14
	if a < 1.05:
		return 5.0 + 4.5 * _out_q((a - 0.42) / 0.63)
	return 9.5


func _shake(s: MatchSim, n: float) -> void:
	s.ganci.emetti("shake", [n])


func _sfx(s: MatchSim, n: String, v: float) -> void:
	s.ganci.emetti("sfx", [n, v])


## PWA: CEL_DO[kind](st,p,e,a,A). Posa e posizione di chi esulta a questo fotogramma (a = secondi dall'inizio della fascia).
func _fai(s: MatchSim, p: GiocatoreSim, e: Dictionary, a: float, A: Dictionary) -> Variant:
	var kind: String = st["kind"]
	match kind:
		"spike":
			return _spike(e, a, A)
		"petto":
			return _petto(s, p, e, a, A)
		"ballo":
			return _ballo(e, a, A)
		"tuffo":
			return _tuffo(e, a, A)
		"cielo":
			return _cielo(s, e, a, A)
		"universo":
			return _universo(p, e, a, A)
		"mucchio":
			return _mucchio(e, a, A)
	return null


func _spike(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, st["f"])
	var l: float = a - e["t1"]
	var f: int = st["f"]
	if l < 0.22:
		var u: float = _sm(l / 0.16)
		return _posa(g, f, {"h": [[lerpf(3.0, 1.0, u), lerpf(4.0, -10.0, u)], [-2, 5]], "lean": -u, "hop": 1 if u > 0.9 else 0})   # alza il disco e lo tiene su un attimo
	if l < 0.28:
		var u2: float = (l - 0.22) / 0.06
		return _posa(g, f, {"h": [[lerpf(1.0, 6.0, u2), lerpf(-10.0, 9.0, u2)], [-3, 4]], "lean": lerpf(-1.0, 2.0, u2), "crouch": 2.0 * u2, "lg": [[-2, 0], [2, 0]]})   # e lo schiaccia
	if l < 0.85:
		var k: int = int(l * 16.0) & 1
		return _posa(g, f, {"h": [[5, 1 - k], [-4, 1 + k]], "lean": -1, "crouch": 1, "lg": [[-2, 0], [2, 0]]})   # braccia larghe: «dai!»
	return _posa(g, f, null)


func _petto(s: MatchSim, p: GiocatoreSim, e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var me: bool = p == st["sc"]
	var f: int = st["s"] if me else -int(st["s"])
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, f)
	var l: float = a - st["c0"]
	if l < 0.0:
		return _posa(g, f, null)
	if l < 0.12:
		return _posa(g, f, {"crouch": 2, "lean": -1, "h": [[-4, 3], [-3, 5]]})   # si caricano
	if l < 0.52:
		var u: float = (l - 0.12) / 0.4
		var hop: float = 12.0 * sin(PI * u)
		var inn: float = lerpf(0.0, 1.0, u / 0.45) if u < 0.45 else lerpf(1.0, -1.5, (u - 0.45) / 0.55)
		if u >= 0.45 and not st["ev"].has("bump"):
			st["ev"]["bump"] = 1
			st["star"] = {"t": a}
			_shake(s, 2.0)
			_sfx(s, "catch", 0.8)
			var mx: float = A["x"] + st["s"] * 5.0 / cam.s
			for i in 8:
				var an: float = fx.rng.prossimo() * 6.283
				var vx: float = cos(an) * fx.rnd(2.0, 5.0)
				var vy: float = sin(an) * fx.rnd(0.6, 1.6)
				var vz: float = fx.rnd(1.0, 4.0)
				var life: float = fx.rnd(0.3, 0.5)
				fx.add_fx({"t": "spark", "x": mx, "y": A["y"], "vx": vx, "vy": vy, "z": 40.0 / cam.s, "vz": vz, "life": life, "max": 0.5, "c": "#ffffff" if i % 2 == 0 else omini.pal["gold"], "c2": omini.pal["gold"]})
		return _posa(g, f, {"hop": hop, "lean": 1 if u < 0.45 else 0, "h": [[-4, -1], [-3, 0]] if u < 0.45 else [[-4, -8], [-3, -7]], "lg": [[-1, 2], [1, 3]]}, {"ox": f * inn})   # in aria: petto in fuori, braccia indietro
	if l < 0.64:
		var k: String = "land" + str(1 if me else 0)
		if not st["ev"].has(k):
			st["ev"][k] = 1
			spruzzo(g["x"], g["y"], 4, 0, 0.6)
		return _posa(g, f, {"crouch": 2, "h": [[3, 4], [-2, 5]]}, {"ox": -f * 1.5})
	if l < 1.05:
		return _posa(g, f, {"h": [[6, -1], [-2, 5]]}, {"ox": -f * 1.5})   # si indicano
	return _posa(g, f, null, {"ox": -f * 1.5})


func _ballo(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, st["f"])
	var d0: float = 0.5
	if a < d0:
		return _posa(g, 1 if e["sx"] < 0.0 else (-1 if e["sx"] > 0.0 else st["f"]), null)
	var t: float = (a - d0) / 0.22
	var n: int = int(floor(t))
	var w: float = t - n   # un passo ogni 0,22 s, tutti insieme nella stessa direzione
	if n < 4:
		var sd: int = 1 if (n & 1) != 0 else -1   # passo laterale: il braccio dal lato del passo in alto, l'altra gamba alzata
		return _posa(g, 1, {"view": 2, "ab": 1, "crouch": 1 if w < 0.4 else 0, "h": [[4, -8], [-3, 5]] if sd > 0 else [[3, 5], [-4, -8]], "lg": [[-1, 2], [3, 0]] if sd > 0 else [[-3, 0], [1, 2]]}, {"ox": sd * 2})
	if n < 6:
		var q: int = mini(3, int(floor((t - 4.0) * 2.0)))   # giro su se stessi: di fronte, di lato, di schiena, dall'altro lato
		return _posa(g, -1 if q == 3 else 1, {"view": [2, 0, 1, 0][q], "ab": 1, "hop": 2.0 * sin(PI * ((t - 4.0) * 2.0 - q)), "h": [[3, -7], [-3, -7]]})
	if n < 8:
		var sd2: int = -1 if (n & 1) != 0 else 1   # «febbre del sabato sera»: un braccio in alto in diagonale, l'altro in basso
		return _posa(g, 1, {"view": 2, "ab": 1, "h": [[5, -9], [-3, 6]] if sd2 > 0 else [[3, 6], [-5, -9]], "lg": [[-2, 0], [2, 0]]}, {"ox": sd2})
	return _posa(g, 1, {"view": 2, "ab": 1, "hop": 2, "h": [[4, -8], [-4, -8]], "lg": [[-2, 0], [2, 0]]})


func _tuffo(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var d: int = st["d"]
	var y: float = lerpf(e["y0"], A["y"], _out_q(a / 0.28))
	var dist: float = tuffo_d(a)
	var x: float = A["x"] + d * dist
	var g: Dictionary = {"x": x, "y": y}
	if a < 0.28:
		return {"wx": x, "wy": y, "f": d, "pose": "run", "ph": dist * 1.9, "run": 0.9, "view": 0}
	if a < 0.42:
		var u: float = (a - 0.28) / 0.14
		return {"wx": x, "wy": y, "f": d, "dive": {"dir": d, "lift": 2.0 + 7.0 * sin(PI * u)}}   # in volo
	if a < 1.05:
		if not st["ev"].has("land"):
			st["ev"]["land"] = 1
			spruzzo(x, y, 8, d, 1.0)
		if fx.rng.prossimo() < 0.5:   # scivola: schizzi davanti, la scia resta (terreno)
			spruzzo(x + d * 1.2, y, 1, d, 0.7)
		return {"wx": x, "wy": y, "f": d, "dive": {"dir": d, "lift": 2}}
	if a < 1.32:
		return {"wx": x, "wy": y, "f": d, "dive": {"dir": d, "lift": 2}}
	if a < 1.52:
		return _posa(g, d, {"crouch": 3, "lean": 1, "h": [[4, 7], [2, 8]]})   # si tira su
	var k: int = int(a * 7.0) & 1
	return _posa(g, d, {"view": 2, "ab": 1, "crouch": 4, "h": [[4, -10], [-4, -7]] if k != 0 else [[4, -7], [-4, -10]]})   # in ginocchio, pugni al cielo


func _cielo(s: MatchSim, e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, st["f"])
	var l: float = a - e["t1"]
	var f: int = st["f"]
	if l < 0.25:
		return _posa(g, f, {"crouch": 2, "lean": 1, "h": [[3, 7], [-2, 5]]})   # carica il lancio
	if l < 0.32:
		var u: float = (l - 0.25) / 0.07
		return _posa(g, f, {"hop": 3.0 * u, "h": [[lerpf(3.0, 1.0, u), lerpf(7.0, -10.0, u)], [-2, 4]]})   # lo lancia in alto
	if l < 1.42:
		var k: int = int(l * 8.0) & 1
		var hi: bool = l > 1.05
		return _posa(g, f, {"lean": -1, "h": [[2, -10 if hi else -8], [-1, -9 if hi else -7]], "lg": [[-1, k], [1, 1 - k]]})   # lo segue con lo sguardo
	if not st["ev"].has("catch"):
		st["ev"]["catch"] = 1
		_sfx(s, "catch", 0.6)
		fx.add_fx({"t": "pop", "x": g["x"], "y": g["y"], "z": 48.0 / cam.s, "vx": 0.0, "vy": 0.0, "vz": 0.0, "life": 0.3, "max": 0.3, "c": "#ffffff"})
	return _posa(g, f, {"hop": 2 if absf(sin((l - 1.42) * 9.0)) > 0.5 else 0, "h": [[1, -10], [-3, 4]]})   # preso: disco in alto


func _universo(p: GiocatoreSim, e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var D: Dictionary = st["D"]
	var L0: float = st["L0"]
	var bo: int = 1 if (a > L0 + 0.3 and sin((a - L0) * 11.0) > 0.0) else 0
	if e.get("role", "") == "sc":
		if a < CEL_UNI_OFF:
			var u0: float = _sm(a / CEL_UNI_OFF)   # si sfila la maglia: braccia incrociate che salgono sopra la testa
			return _posa({"x": A["x"], "y": A["y"]}, st["f"], {"crouch": 1 if u0 < 0.5 else 0, "lean": -1, "h": [[lerpf(-2.0, 2.0, u0), lerpf(3.0, -10.0, u0)], [lerpf(2.0, -2.0, u0), lerpf(3.0, -10.0, u0)]]}, {"bare": a > CEL_UNI_OFF * 0.6})
		var u: float = clampf((a - CEL_UNI_OFF) / (st["run1"] - CEL_UNI_OFF), 0.0, 1.0)
		var k: float = _sm(u)
		var x: float = lerpf(A["x"], D["x"], k)
		var y: float = lerpf(A["y"], D["y"], k)
		var f: int = 1 if D["x"] > A["x"] + 0.2 else (-1 if D["x"] < A["x"] - 0.2 else st["f"])
		if u < 1.0:
			var sg: int = int(a * 9.0) & 1   # corre con la maglia che gira sopra la testa
			return _posa({"x": x, "y": y}, f, {"h": [[2, -11], [-3, 3 + sg]], "lg": [[-3, 0], [3, 2]] if sg != 0 else [[-3, 2], [3, 0]], "hop": sg, "lean": 1}, {"bare": true, "rag": 1})
		if a < L0:
			return _posa({"x": x, "y": y}, f, {"h": [[2, -11], [-4, -8]], "hop": int(a * 8.0) & 1}, {"bare": true, "rag": 1})
		var w: float = _sm((a - L0) / 0.25)
		var wv: int = int(a * 6.0) & 1   # i compagni lo tirano su
		return _posa({"x": x, "y": y}, 1, {"view": 2, "ab": 1, "hop": 13.0 * w + bo, "lg": [[-3, 2.0 * w], [3, 2.0 * w]], "h": [[4, -11], [-3, -6]] if wv != 0 else [[3, -6], [-4, -10]]}, {"bare": true, "rag": 1})
	# i compagni: partono un attimo dopo, corrono da lui e gli si mettono attorno
	var tx: float = D["x"] + e["sx"] / cam.s
	var ty: float = D["y"] + e["sy"] / cam.s
	var u2: float = clampf((a - e["t0"]) / maxf(0.1, e["t1"] - e["t0"]), 0.0, 1.0)
	var k2: float = _out_q(u2)
	var x2: float = lerpf(e["x0"], tx, k2)
	var y2: float = lerpf(e["y0"], ty, k2)
	var m: int = 1 if e["sx"] < 0.0 else -1
	if a < e["t0"]:
		return _posa({"x": e["x0"], "y": e["y0"]}, m, null)
	if u2 < 1.0:
		return _corsa({"x": x2, "y": y2, "dx": tx - e["x0"], "dy": ty - e["y0"], "ph": MathJs.hypot(tx - e["x0"], ty - e["y0"]) * k2 * 1.9}, m)
	if e.get("role", "") == "lift":
		if a < L0:
			return _posa({"x": x2, "y": y2}, m, null)
		if a < L0 + 0.12:
			return _posa({"x": x2, "y": y2}, m, {"view": 2, "ab": 1, "crouch": 2, "h": [[2, 4], [-2, 4]]})
		return _posa({"x": x2, "y": y2}, m, {"view": 2, "ab": 1, "hop": bo, "h": [[2, -5], [-4, -9]] if m > 0 else [[4, -9], [-2, -5]]})   # una mano lo tiene, l'altra al cielo
	return _posa({"x": x2, "y": y2}, m, null)   # gli altri attorno saltano


func _mucchio(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var g: Dictionary = _va(e, a, A)
	var L0: float = st["L0"]
	var bo: int = 1 if (a > L0 + 0.25 and sin((a - L0) * 11.0) > 0.0) else 0
	var m: int = 1 if e["sx"] < 0.0 else -1
	if e.get("role", "") == "sc":
		if g["run"]:
			return _corsa(g, st["f"])
		if a < L0:
			return _posa(g, st["f"], null)
		var u: float = _sm((a - L0) / 0.25)
		var wv: int = int(a * 6.0) & 1   # sale sulle spalle dei due compagni
		return _posa(g, 1, {"view": 2, "ab": 1, "hop": 13.0 * u + bo, "lg": [[-3, 2.0 * u], [3, 2.0 * u]], "h": [[4, -7], [-4, -7]] if u < 1.0 else ([[4, -10], [-3, -6]] if wv != 0 else [[3, -6], [-4, -10]])})
	if g["run"]:
		return _corsa(g, m)
	if e.get("role", "") == "lift":
		if a < L0:
			return _posa(g, m, null)
		if a < L0 + 0.12:
			return _posa(g, m, {"view": 2, "ab": 1, "crouch": 2, "h": [[2, 4], [-2, 4]]})
		return _posa(g, m, {"view": 2, "ab": 1, "hop": bo, "h": [[2, -5], [-4, -9]] if m > 0 else [[4, -9], [-2, -5]]})   # una mano lo tiene, l'altra al cielo
	return _posa(g, m, null)   # gli altri attorno saltano


## PWA: celFrame(). Posa e posizione di chi esulta in questo fotogramma (Dictionary giocatore -> {x, y schermo, wx, wy mondo, f, pose, cp, view, dive, ph, run});
## null fuori dalle esultanze.
func fotogramma(s: MatchSim) -> Variant:
	var e: Variant = in_corso(s)
	if e == null:
		_fr = null
		return null
	var a: float = (e["len"] if e["len"] > 0.0 else 2.4) - float(e["b"]["t"])
	var A: Dictionary = ancora(e["sc"].x, e["sc"].y)
	var M: Dictionary = {}
	e["a"] = a
	e["A"] = A
	e["R"] = null
	for p in e["m"]:
		if not s.t[0].has(p):
			continue
		var R: Variant = _fai(s, p, e["m"][p], a, A)
		if R == null:
			continue
		R["x"] = cam.sxw(R["wx"]) + _ri(float(R.get("ox", 0.0)))
		R["y"] = cam.syw(R["wy"])
		M[p] = R
		if p == e["sc"]:
			e["R"] = R
	_fr = M
	return M


## PWA: celSurf(). Colori degli schizzi: neve, fango o acqua con la pioggia, polvere sulla terra; null = prato asciutto (fili d'erba e polvere).
func _superficie(g: StatoPartita) -> Variant:
	var wx: int = int(g.wx)
	var fk: int = Stadio.field_kind(g, Stadio.venue_now(g))
	if wx == 2:
		return ["#ffffff", "#cfdbe8"]
	if wx == 1:
		return ["#7d5f3e", "#4a3826"] if fk == 0 else ["#d6ebff", "#86b0d8"]
	return ["#e6d3a4", "#b39467"] if fk == 0 else null


## PWA: celSpray(wx,wy,n,dir,pw).
func spruzzo(wx: float, wy: float, n: int, dir: int, pw: float) -> void:
	var C: Variant = _superficie(_g)
	for i in n:
		var an: float = fx.rng.prossimo() * 6.283
		var sp: float = fx.rnd(1.5, 4.5) * pw
		var vx: float = cos(an) * sp + dir * fx.rnd(1.0, 4.0) * pw
		var vy: float = sin(an) * sp * 0.4
		if C != null:
			var vz: float = fx.rnd(3.0, 6.5) * pw
			var life: float = fx.rnd(0.35, 0.6)
			fx.add_fx({"t": "spark", "x": wx, "y": wy, "vx": vx, "vy": vy, "z": 0.1, "vz": vz, "life": life, "max": 0.6, "c": C[0], "c2": C[1]})
		elif i % 2 != 0:
			var vz2: float = fx.rnd(0.8, 1.6)
			fx.add_fx({"t": "blade", "x": wx, "y": wy, "vx": vx, "vy": vy, "z": 0.2, "vz": vz2, "life": 0.45, "max": 0.45})
		else:
			fx.add_fx({"t": "dust", "x": wx, "y": wy, "vx": vx * 0.5, "vy": vy * 0.5, "z": 0.1, "vz": 0.6, "life": 0.5, "max": 0.5, "r": 0.2})


## PWA: celGround(). Sotto i giocatori: la scia del tuffo di festa.
func terreno(p: Pittore, g: StatoPartita) -> void:
	var e: Variant = st
	if e == null or e["kind"] != "tuffo" or not e.has("A") or tuffo_d(e["a"]) - 1.6 <= 5.0:
		return
	var d: int = e["d"]
	var x0: int = cam.sxw(e["A"]["x"] + d * 5.0)
	var x1: int = cam.sxw(e["A"]["x"] + d * (tuffo_d(e["a"]) - 1.6))
	var y: int = cam.syw(e["A"]["y"])
	var c: String = "rgba(30,20,8,.34)" if int(g.wx) == 1 else "rgba(20,28,10,.22)"   # trasparente: si vede sul prato, sulla terra e nella meta colorata
	var a: int = mini(x0, x1)
	var b: int = maxi(x0, x1)
	for x in range(a, b + 1):
		var h: int = Pittore.ihash(x - a, 7) % 5
		if h != 0:
			p.px(x, y - 1, 1, 2 if h > 2 else 1, c)


## PWA: celOverlay(). Sopra i giocatori: la stellina del petto contro petto, la maglia che gira e il fumetto del grido.
func sopra(p: Pittore, g: StatoPartita) -> void:
	var e: Variant = st
	if e == null or e.get("R") == null:
		return
	var R: Dictionary = e["R"]
	var a: float = e["a"]
	var gold: String = omini.pal["gold"]
	if e.has("star") and a - e["star"]["t"] < 0.22:
		var k: float = (a - e["star"]["t"]) / 0.22
		var x: int = int(R["x"]) + int(e["s"]) * 4
		var y: int = int(R["y"]) - 30
		var r: int = 2 + _ri(3.0 * k)
		var c: String = "#ffffff" if k < 0.5 else gold
		p.px(x - r, y + 1, 2 * r + 1, 1, Pittore.OUT)
		p.px(x - r, y, 2 * r + 1, 1, c)
		p.px(x, y - r, 1, 2 * r + 1, c)
		if k > 0.3:
			for uv in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
				p.px(x + uv[0] * (r - 1), y + uv[1] * (r - 1), 1, 1, c)
	var an: Dictionary = omini._a(e["sc"])
	var in_mano: bool = an["ht"] == omini._tick
	if R.has("rag") and in_mano:   # la maglia che gira sopra la testa
		var w: float = a * 15.0
		var hx: int = an["hx"]
		var hy: int = an["hy"]
		var cx: int = hx + _ri(cos(w) * 4.0)
		var cy: int = hy - 2 + _ri(sin(w) * 2.0)
		var c2: String = omini.uni[0]["shirt"]
		var d: int = 1 if cos(w) > 0.0 else -1
		p.px(cx - 3, cy - 2, 7, 4, Pittore.OUT)
		p.px(cx - 2, cy - 1, 5, 2, c2)
		p.px(cx + d * 3, cy, 2, 1, c2)
		p.px(hx - 1, hy - 1, 2, 2, Pittore.OUT)
	var durata: float = e["len"] if e["len"] > 0.0 else 2.4
	if e["bub"] and a >= e["bt"] and a < durata - 0.1:
		var l: float = a - e["bt"]
		var cp: Variant = R.get("cp")
		var top: int
		if R.has("dive"):
			top = int(R["y"]) - 12
		else:
			top = int(R["y"]) - 24 - _ri(float(cp.get("hop", 0)) if cp != null else 0.0) + _ri(float(cp.get("crouch", 0)) if cp != null else 0.0) - (3 if R["pose"] == "cheer" else 0)
		if in_mano:
			top = mini(top, an["hy"] - 2)   # sopra il disco alzato
		_fumetto(p, e["shout"], R["x"], top - 3, l)


## PWA: celBubble(txt,x,y,l). Fumetto bianco col bordo nero e la punta verso la testa; compare con un piccolo scatto.
func _fumetto(p: Pittore, txt: String, x: float, y: float, l: float) -> void:
	var w: int = Pittore.ptw(txt, "p") + 8
	var h: int = 12
	var pop: int = 2 if l < 0.07 else 0
	var bx: int = int(clampf(_ri(x - w / 2.0), 2.0, cam.vw - w - 2.0))
	var by: int = maxi(cam.bar + 2, _ri(y - h - 3)) - pop
	var tx: int = int(clampf(_ri(x), bx + 3.0, bx + w - 4.0))
	p.pbox(bx - 1, by - 1, w + 2, h + 2, Pittore.OUT)
	p.pbox(bx, by, w, h, "#ffffff")
	p.px(tx - 2, by + h, 5, 1, Pittore.OUT)
	p.px(tx - 1, by + h, 3, 1, "#ffffff")
	p.px(tx - 1, by + h + 1, 3, 1, Pittore.OUT)
	p.px(tx, by + h + 1, 1, 1, "#ffffff")
	p.px(tx, by + h + 2, 1, 1, Pittore.OUT)
	p.ptext(txt, bx + 4, by + 2, {"f": "p", "a": "l", "c": "#1b2a55", "o": false})


## PWA: celDisc(). Il disco di chi esulta (true = disegnato qui): in mano, schiacciato a terra che rimbalza, lanciato in alto, davanti a chi scivola.
func disco(s: MatchSim) -> bool:
	var e: Variant = st
	if _fr == null or e == null or e.get("R") == null:
		return false
	var g: StatoPartita = s.g
	var R: Dictionary = e["R"]
	var sc: GiocatoreSim = e["sc"]
	var a: float = e["a"]
	var f: int = e["f"]
	var gx: int = R["x"]
	var gy: int = R["y"]
	var em: Variant = e["m"].get(sc)
	var l: float = a - (em["t1"] if em != null else 0.0)
	var an: Dictionary = omini._a(sc)
	if e["kind"] == "universo":
		var ux: int = cam.sxw(e["A"]["x"]) + int(e["f"]) * 6
		var uy: int = cam.syw(e["A"]["y"])
		if a > CEL_UNI_OFF:   # la maglia al posto del disco: il disco resta a terra
			_disco_a(ux, uy - 1, uy, 0.0, 0, 0, false)
			return true
	var in_mano: bool = an["ht"] == omini._tick
	var rf: int = R["f"]
	if e["kind"] == "spike" and l >= 0.26:
		if l < 0.3:
			var u: float = (l - 0.26) / 0.04
			var h0: Array = e["rh"] if e.has("rh") else [f * 3, -23]
			_disco_a(gx + lerpf(h0[0], f * 6.0, u), gy + lerpf(h0[1], -1.0, u), gy, omini._tick * 22.0, 0, 0, false)
			return true
		if not e["ev"].has("imp"):
			e["ev"]["imp"] = 1
			spruzzo(e["A"]["x"] + f * 6.0 / cam.s, e["A"]["y"], 12, f, 1.0)
			fx.add_fx({"t": "ring", "x": e["A"]["x"] + f * 6.0 / cam.s, "y": e["A"]["y"], "life": 0.35, "max": 0.35})
			_shake(s, 3.0)
			_sfx(s, "block", 1.0)
		var x: float = 0.0
		var h: float = 0.0
		var sp: float = 0.0
		var tl: int = 0
		if l < 0.62:
			var u2: float = (l - 0.3) / 0.32
			x = gx + f * lerpf(6.0, 10.0, u2)
			h = 18.0 * 4.0 * u2 * (1.0 - u2)
			sp = omini._tick * 22.0
			tl = 1 if (int(l * 14.0) & 1) != 0 else -1
		elif l < 0.82:
			var u3: float = (l - 0.62) / 0.2
			x = gx + f * lerpf(10.0, 12.0, u3)
			h = 5.0 * 4.0 * u3 * (1.0 - u3)
			sp = omini._tick * 14.0
			if not e["ev"].has("b2"):
				e["ev"]["b2"] = 1
				spruzzo(e["A"]["x"] + f * 10.0 / cam.s, e["A"]["y"], 3, f, 0.5)
		else:
			x = gx + f * 12.0
		_disco_a(_ri(x), gy - 1 - _ri(h), gy, sp, 0, tl, false)
		return true
	# balletto: chi ha segnato posa il disco a terra davanti a se' e balla
	if e["kind"] == "ballo" and a >= 0.5:
		_disco_a(_ri(gx + f * 4.0), gy + 2, gy + 2, 0.0, 0, 0, false)
		return true
	if e["kind"] == "cielo" and l >= 0.29 and l < 1.42:
		var uu: float = (l - 0.29) / 1.13
		var pk: float = clampf(gy - cam.bar - 44.0, 12.0, 48.0)
		var hh: float = pk * 4.0 * uu * (1.0 - uu)
		_disco_a(gx + f * 3 + _ri(f * 2.0 * sin(PI * uu)), gy - 23 - _ri(hh), gy, omini._tick * 24.0, 2 if hh > 30.0 else (1 if hh > 12.0 else 0), 1 if (int(l * 10.0) & 1) != 0 else -1, false)
		return true
	if R.has("dive"):
		_disco_a(gx + int(R["dive"]["dir"]) * 14, gy - 5 - _ri(float(R["dive"]["lift"])), gy, 0.0, 0, 0, true)
		return true
	if in_mano:
		_disco_a(an["hx"] + 1 + rf * 2, an["hy"] + 1, gy, omini._tick * 3.0, 0, 0, true)
		if e["kind"] == "spike":
			e["rh"] = [an["hx"] + 1 + rf * 2 - gx, an["hy"] + 1 - gy]
		return true
	return false


## PWA: celDiscAt(x,y,gy,spin,sz,tl,noSh).
func _disco_a(x: float, y: float, gy: float, spin: float, sz: int, tl: int, no_sh: bool) -> void:
	var p: Pittore = omini.p
	if not no_sh:
		var hk: float = clampf((gy - y) / 40.0, 0.0, 1.0)
		p.pell(x, gy + 1, _ri(lerpf(4.0, 2.0, hk)), 1, "rgba(10,30,10,%s)" % Js.to_fixed(0.42 - 0.2 * hk, 2))
	omini.disc_scr = Vector2(x, y)
	omini.pdisc_sprite(x, y, spin, sz, tl, false)
