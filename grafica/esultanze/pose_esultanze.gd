class_name PoseEsultanze
extends RefCounted
## Le pose e i movimenti di ogni esultanza, fotogramma per fotogramma. PWA: CEL_DO (spike, petto, ballo, tuffo, cielo, universo, mucchio), celGo, celTuffoD
## (20-ui/27-esultanze.js). Lo stato dell'esultanza in corso (E.st), la camera e il caso stanno in Esultanze.

## Esultanze possiede le pose. Il riferimento inverso serve solo durante il disegno.
var _esultanze: WeakRef
var E: Esultanze:
	get:
		return _esultanze.get_ref() as Esultanze


func _init(e: Esultanze) -> void:
	_esultanze = weakref(e)


static func _sm(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


static func _out_q(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)



## PWA: celGo(e,a,A). Posizione lungo la corsa verso il posto (con t1 = 0 e' gia' li').
func _va(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var tx: float = A["x"] + e["sx"] / E.cam.s
	var ty: float = A["y"] + e["sy"] / E.cam.s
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


## PWA: CEL_DO[kind](st,p,e,a,A). Posa e posizione di chi esulta a questo fotogramma (a = secondi dall'inizio della fascia).
func fai(s: MatchSim, p: GiocatoreSim, e: Dictionary, a: float, A: Dictionary) -> Variant:
	var kind: String = E.st["kind"]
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
		return _corsa(g, E.st["f"])
	var l: float = a - e["t1"]
	var f: int = E.st["f"]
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
	var me: bool = p == E.st["sc"]
	var f: int = E.st["s"] if me else -int(E.st["s"])
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, f)
	var l: float = a - E.st["c0"]
	if l < 0.0:
		return _posa(g, f, null)
	if l < 0.12:
		return _posa(g, f, {"crouch": 2, "lean": -1, "h": [[-4, 3], [-3, 5]]})   # si caricano
	if l < 0.52:
		var u: float = (l - 0.12) / 0.4
		var hop: float = 12.0 * sin(PI * u)
		var inn: float = lerpf(0.0, 1.0, u / 0.45) if u < 0.45 else lerpf(1.0, -1.5, (u - 0.45) / 0.55)
		if u >= 0.45 and not E.st["ev"].has("bump"):
			E.st["ev"]["bump"] = 1
			E.st["star"] = {"t": a}
			E._shake(s, 2.0)
			E._sfx(s, "catch", 0.8)
			var mx: float = A["x"] + E.st["s"] * 5.0 / E.cam.s
			for i in 8:
				var an: float = E.fx.rng.prossimo() * 6.283
				var vx: float = cos(an) * E.fx.rnd(2.0, 5.0)
				var vy: float = sin(an) * E.fx.rnd(0.6, 1.6)
				var vz: float = E.fx.rnd(1.0, 4.0)
				var life: float = E.fx.rnd(0.3, 0.5)
				E.fx.add_fx({"t": "spark", "x": mx, "y": A["y"], "vx": vx, "vy": vy, "z": 40.0 / E.cam.s, "vz": vz, "life": life, "max": 0.5, "c": "#ffffff" if i % 2 == 0 else E.omini.pal["gold"], "c2": E.omini.pal["gold"]})
		return _posa(g, f, {"hop": hop, "lean": 1 if u < 0.45 else 0, "h": [[-4, -1], [-3, 0]] if u < 0.45 else [[-4, -8], [-3, -7]], "lg": [[-1, 2], [1, 3]]}, {"ox": f * inn})   # in aria: petto in fuori, braccia indietro
	if l < 0.64:
		var k: String = "land" + str(1 if me else 0)
		if not E.st["ev"].has(k):
			E.st["ev"][k] = 1
			E.spruzzo(g["x"], g["y"], 4, 0, 0.6)
		return _posa(g, f, {"crouch": 2, "h": [[3, 4], [-2, 5]]}, {"ox": -f * 1.5})
	if l < 1.05:
		return _posa(g, f, {"h": [[6, -1], [-2, 5]]}, {"ox": -f * 1.5})   # si indicano
	return _posa(g, f, null, {"ox": -f * 1.5})


func _ballo(e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var g: Dictionary = _va(e, a, A)
	if g["run"]:
		return _corsa(g, E.st["f"])
	var d0: float = 0.5
	if a < d0:
		return _posa(g, 1 if e["sx"] < 0.0 else (-1 if e["sx"] > 0.0 else E.st["f"]), null)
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
	var d: int = E.st["d"]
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
		if not E.st["ev"].has("land"):
			E.st["ev"]["land"] = 1
			E.spruzzo(x, y, 8, d, 1.0)
		if E.fx.rng.prossimo() < 0.5:   # scivola: schizzi davanti, la scia resta (terreno)
			E.spruzzo(x + d * 1.2, y, 1, d, 0.7)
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
		return _corsa(g, E.st["f"])
	var l: float = a - e["t1"]
	var f: int = E.st["f"]
	if l < 0.25:
		return _posa(g, f, {"crouch": 2, "lean": 1, "h": [[3, 7], [-2, 5]]})   # carica il lancio
	if l < 0.32:
		var u: float = (l - 0.25) / 0.07
		return _posa(g, f, {"hop": 3.0 * u, "h": [[lerpf(3.0, 1.0, u), lerpf(7.0, -10.0, u)], [-2, 4]]})   # lo lancia in alto
	if l < 1.42:
		var k: int = int(l * 8.0) & 1
		var hi: bool = l > 1.05
		return _posa(g, f, {"lean": -1, "h": [[2, -10 if hi else -8], [-1, -9 if hi else -7]], "lg": [[-1, k], [1, 1 - k]]})   # lo segue con lo sguardo
	if not E.st["ev"].has("catch"):
		E.st["ev"]["catch"] = 1
		E._sfx(s, "catch", 0.6)
		E.fx.add_fx({"t": "pop", "x": g["x"], "y": g["y"], "z": 48.0 / E.cam.s, "vx": 0.0, "vy": 0.0, "vz": 0.0, "life": 0.3, "max": 0.3, "c": "#ffffff"})
	return _posa(g, f, {"hop": 2 if absf(sin((l - 1.42) * 9.0)) > 0.5 else 0, "h": [[1, -10], [-3, 4]]})   # preso: disco in alto


func _universo(p: GiocatoreSim, e: Dictionary, a: float, A: Dictionary) -> Dictionary:
	var D: Dictionary = E.st["D"]
	var L0: float = E.st["L0"]
	var bo: int = 1 if (a > L0 + 0.3 and sin((a - L0) * 11.0) > 0.0) else 0
	if e.get("role", "") == "sc":
		if a < Esultanze.CEL_UNI_OFF:
			var u0: float = _sm(a / Esultanze.CEL_UNI_OFF)   # si sfila la maglia: braccia incrociate che salgono sopra la testa
			return _posa({"x": A["x"], "y": A["y"]}, E.st["f"], {"crouch": 1 if u0 < 0.5 else 0, "lean": -1, "h": [[lerpf(-2.0, 2.0, u0), lerpf(3.0, -10.0, u0)], [lerpf(2.0, -2.0, u0), lerpf(3.0, -10.0, u0)]]}, {"bare": a > Esultanze.CEL_UNI_OFF * 0.6})
		var u: float = clampf((a - Esultanze.CEL_UNI_OFF) / (E.st["run1"] - Esultanze.CEL_UNI_OFF), 0.0, 1.0)
		var k: float = _sm(u)
		var x: float = lerpf(A["x"], D["x"], k)
		var y: float = lerpf(A["y"], D["y"], k)
		var f: int = 1 if D["x"] > A["x"] + 0.2 else (-1 if D["x"] < A["x"] - 0.2 else E.st["f"])
		if u < 1.0:
			var sg: int = int(a * 9.0) & 1   # corre con la maglia che gira sopra la testa
			return _posa({"x": x, "y": y}, f, {"h": [[2, -11], [-3, 3 + sg]], "lg": [[-3, 0], [3, 2]] if sg != 0 else [[-3, 2], [3, 0]], "hop": sg, "lean": 1}, {"bare": true, "rag": 1})
		if a < L0:
			return _posa({"x": x, "y": y}, f, {"h": [[2, -11], [-4, -8]], "hop": int(a * 8.0) & 1}, {"bare": true, "rag": 1})
		var w: float = _sm((a - L0) / 0.25)
		var wv: int = int(a * 6.0) & 1   # i compagni lo tirano su
		return _posa({"x": x, "y": y}, 1, {"view": 2, "ab": 1, "hop": 13.0 * w + bo, "lg": [[-3, 2.0 * w], [3, 2.0 * w]], "h": [[4, -11], [-3, -6]] if wv != 0 else [[3, -6], [-4, -10]]}, {"bare": true, "rag": 1})
	# i compagni: partono un attimo dopo, corrono da lui e gli si mettono attorno
	var tx: float = D["x"] + e["sx"] / E.cam.s
	var ty: float = D["y"] + e["sy"] / E.cam.s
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
	var L0: float = E.st["L0"]
	var bo: int = 1 if (a > L0 + 0.25 and sin((a - L0) * 11.0) > 0.0) else 0
	var m: int = 1 if e["sx"] < 0.0 else -1
	if e.get("role", "") == "sc":
		if g["run"]:
			return _corsa(g, E.st["f"])
		if a < L0:
			return _posa(g, E.st["f"], null)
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
