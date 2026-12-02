class_name DisegnoGreatest
extends RefCounted
## Il disegno del «Greatest» (novita' dell'app): l'attaccante corre verso la linea, si butta (o salta) a prendere il disco che esce, resta in aria al rallentatore
## mentre si gira e con una bracciata lo rilancia all'indietro, verso un compagno. Prima barra = presa, seconda barra = lancio.
## Lo stato della scena (tempi, barre, esito) lo tiene Stacco (`stage`, `bar0`, `out`); qui si legge soltanto. Lo chiama DisegnoStacco.disegna.

const RALLENTA: float = 1.0   # la presa va alla velocita' delle scene normali; il rallentatore e' il volo sospeso dopo la presa
const ARIA: float = 0.8      # quanto sale il salto (in u) sopra la corsa (la scena del salto normale arriva a 1,16)
const CT_SALTO: float = 0.36  # istante della presa nel salto (come ct della scena del salto)
const TK: float = 0.16        # ultimi passi di corsa prima dello stacco
const T_LANCIO: float = 0.9   # secondi di volo del disco rilanciato

## Posa «carica»: il braccio che prende viene portato davanti al corpo, pronto alla bracciata.
const SK_CARICA: Dictionary = {"L": [[[-0.05, 0.0], [-0.13, 0.42], [-0.42, 0.66]], [[0.06, 0.0], [-0.03, 0.45], [-0.3, 0.74]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [0.04, -0.95], [-0.1, -1.3]]], "sh": [0.0, -0.52], "dv": true}
## Posa «bracciata»: il braccio spazza all'indietro, verso il campo (a sinistra), il busto resta girato verso fuori.
const SK_BRACCIATA: Dictionary = {"L": [[[-0.05, 0.0], [-0.2, 0.4], [-0.52, 0.55]], [[0.06, 0.0], [-0.08, 0.46], [-0.4, 0.66]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [-0.3, -0.72], [-0.78, -0.8]]], "sh": [-0.04, -0.52], "dv": true}


## Le stesse pose per il tuffo: il corpo resta in orizzontale, la bracciata va all'indietro in diagonale, sopra il busto (verso il campo).
const SK_CARICA_T: Dictionary = {"L": [[[-0.03, 0.0], [-0.06, 0.5], [-0.03, 0.96]], [[0.04, 0.0], [0.1, 0.52], [0.22, 0.94]]],
	"A": [[[-0.08, -0.48], [-0.06, -0.95], [-0.03, -1.4]], [[0.1, -0.48], [0.04, -0.95], [-0.1, -1.3]]], "sh": [0.0, -0.52], "dv": true}
const SK_BRACCIATA_T: Dictionary = {"L": [[[-0.03, 0.0], [-0.06, 0.5], [-0.03, 0.96]], [[0.04, 0.0], [0.1, 0.52], [0.22, 0.94]]],
	"A": [[[-0.08, -0.48], [-0.06, -0.95], [-0.03, -1.4]], [[0.1, -0.48], [-0.28, -0.1], [-0.55, 0.38]]], "sh": [0.0, -0.52], "dv": true}


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func _agevola(t: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Dove sta il giocatore (corsa, stacco, volo) al tempo v dello stacco (v<0: corsa). Il tuffo e il salto hanno la stessa forma di risultato.
static func _moto(salto: bool, v: float, xs: float, xc: float, tt: float) -> Dictionary:
	if not salto:
		var d: Dictionary = Atleta.dive_mo(v, xs, xc, tt)
		return {"x": d["dx"], "hip": d["hip"], "rot": d["rot"], "pose": d["pose"], "tt": tt}
	# come il salto in corsa della scena normale: ultimi passi, poi stacco; il punto piu' alto e' nell'istante della presa
	if v <= 0.0:
		return {"x": xs, "hip": 0.9, "rot": 0.0, "pose": "run", "tt": tt}
	var vx: float = lerpf(xs, xc, clampf(v / CT_SALTO, 0.0, 1.0)) + 0.3 * maxf(0.0, v - CT_SALTO)
	if v < TK:
		return {"x": vx, "hip": 0.9, "rot": 0.12, "pose": "run", "tt": tt}
	var jr: float = clampf((v - TK) / (2.0 * (CT_SALTO - TK)), 0.0, 1.0)
	return {"x": vx, "hip": 0.9 + pow(sin(PI * jr), 0.7) * ARIA, "rot": 0.42, "pose": "up", "tt": tt}


## Quanto e' lontano dalla linea chi corre (in u): si avvicina piano piano, come il corridore del salto normale.
static func _lontano(tm: float) -> float:
	return 3.4 - 1.4 * clampf(tm / 2.4, 0.0, 1.0)


## Disegna la scena. Restituisce {plates, benefit, result} per la parte comune di DisegnoStacco (nomi, esito).
## Come nelle scene normali: si corre (la prima barra) e SOLO dopo il tocco e la pausa del tocco (aim_end) parte lo stacco; qui la linea bianca sta ferma sullo schermo,
## chi corre le si avvicina e stacca prima di pestarla; il disco la supera e la presa succede oltre la linea.
static func disegna(d: DisegnoStacco, c: Dictionary, u: float, gy: int, cx: int, w: float, h: float, W: float, sd: float, vt: float) -> Dictionary:
	var sp: Dictionary = c["spec"]
	var gp: GiocatoreSim = sp["diver"]
	var salto: bool = bool(sp["jump"])
	var aim: bool = c["phase"] == "aim"
	var stage: int = int(c["stage"])
	var out: Variant = c["out"] if c["out"] is Dictionary else null
	var presa: bool = stage == 2 or (aim and c.get("caught1") == true)   # la prima barra e' andata bene
	var l2: bool = stage == 2 and bool(c["locked"])   # la seconda barra e' stata toccata
	var ct: float = CT_SALTO if salto else Atleta.DV_CT
	var t: float = c["t"]
	var xl: float = cx - 0.3 * u   # la linea bianca: ferma
	var xc: float = xl + 0.9 * u if salto else Atleta.dive_at(xl + 1.5 * u, u)   # il punto della presa e' oltre la linea
	# l'istante in cui parte lo stacco (come l'inizio della fase del risultato nelle scene normali)
	var tstart: float = float(c["bar0"]) if stage == 2 else (float(c.get("res_t0", t)) if not aim else float(c["aim_end"]))
	var attivo: bool = presa or not aim   # lo stacco c'e' (o sta per partire)
	var v: float = DisegnoStacco.slow_t(t - tstart, ct) if attivo else -1.0
	var run_tt: float = sd * 11.0
	var xs: float = xl - _lontano(minf(t, tstart) if attivo else t) * u   # dove sta chi corre (si ferma di salire quando parte lo stacco)
	# il punto della presa: la mano di chi arriva, nell'istante ct
	var zc: Dictionary = _moto(salto, ct, xs, xc, run_tt)
	var hc: Dictionary = Atleta.held_at(zc["x"], gy, zc["hip"], 1, zc["rot"], u, zc["pose"])
	var Ce: Vector2 = Vector2(hc["x"], hc["y"])
	var P0: Vector2 = Vector2(cx - W * 0.42, gy - 3.6 * u)
	var P1: Vector2 = Vector2(cx - W * 0.1, gy - 3.4 * u)
	var pd0: float = clampf(tstart / 2.7, 0.0, 0.85)
	var pd: float
	var disc_in: bool = true
	if v < 0.0:
		pd = clampf(t / 2.7, 0.0, 0.85)
	else:
		pd = lerpf(pd0, 1.0, _agevola(v / ct)) if presa else (0.85 + 0.15 * clampf(v / ct, 0.0, 1.0))
		disc_in = v < ct
	# nel volo di attesa (dopo la presa) il giocatore non atterra: resta al picco e deriva piano
	var vm: float = v
	if presa and v > ct:
		vm = ct + 0.04 * (1.0 - exp(-(v - ct) / 0.6))
	var z: Dictionary = _moto(salto, vm, xs, xc, run_tt)
	var pose: Variant = z["pose"]
	var rot: float = z["rot"]
	var hip: float = z["hip"]
	# ---- la bracciata (solo dopo la presa)
	var t_lock: float = float(c.get("lock_t", t)) if l2 else 1e9
	var rilascio: float = t_lock + 0.2
	var lanciato: bool = l2 and t >= rilascio
	if presa and v > ct:
		var carica: float = _agevola((v - ct) / 0.9)
		var p_car: Dictionary = SK_CARICA if salto else SK_CARICA_T
		var p_br: Dictionary = SK_BRACCIATA if salto else SK_BRACCIATA_T
		pose = Atleta.sk_mix(Atleta.sk_of(pose, 0.0), p_car, carica)
		if l2 and t >= t_lock:
			pose = Atleta.sk_mix(p_car, p_br, _agevola((t - t_lock) / 0.2))
	if presa and not aim and t > rilascio + 0.2:
		var giu: float = minf(1.0, (t - rilascio - 0.2) / 1.0)
		hip = maxf(0.9 if salto else 0.27, hip - (0.6 if salto else 0.55) * giu)   # dopo il lancio scende piano
	var dx: float = float(z["x"])
	var tt: float = run_tt if (pose is String and pose == "run") else t
	if not d.solo_richieste:
		_fuori_campo(d, xl, u, gy, w, h)
	# ---- le scie dello stacco (come nelle scene normali)
	if attivo and v > 0.0 and v < 0.75 and not (presa and v > ct + 0.2):
		for gk in [3, 2, 1]:
			var vg: float = v - gk * (0.045 if salto else 0.04)
			if vg <= 0.0:
				continue
			var zg: Dictionary = _moto(salto, vg, xs, xc, run_tt)
			d.disegna_atleta(zg["x"], gy, zg["hip"], 1, zg["pose"], zg["rot"], t, u, 0.1 + (3 - gk) * 0.07, true, gp)
		if not salto and not d.solo_richieste:
			for i in 7:
				var yy: int = _ri(gy - (0.2 + i * 0.17) * u)
				var ln: int = _ri(u * (0.8 + ((i * 53) % 5) / 5.0 * 1.2))
				var xx: int = _ri(float(z["x"]) - u * (0.6 + ((i * 37) % 7) / 7.0 * 1.2))
				d.p.px(xx - ln, yy, ln, 1, "rgba(255,255,255,.55)")
	d.disegna_atleta(dx, gy, hip, 1, pose, rot, tt, u, null, false, gp)
	# ---- il disco
	var hand: Dictionary = Atleta.held_at(dx, gy, hip, 1, rot, u, pose)
	if not d.solo_richieste:
		if not presa:
			var cp: Vector2 = DisegnoStacco.bez(P0, P1, Ce, pd)
			if out is Dictionary and not out["caught"] and v >= ct:
				var tm2: float = v - ct
				cp = Vector2(Ce.x + u * 3.0 * tm2, minf(gy - 0.15 * u, Ce.y + u * 5.0 * tm2 * tm2))
			Atleta.disc_sprite(d.p, cp.x, cp.y, 0.17 * u, t * 9.0)
			if v < ct:
				d._scia(P0, P1, Ce, pd)
		elif disc_in:
			var ci: Vector2 = DisegnoStacco.bez(P0, P1, Ce, pd)
			Atleta.disc_sprite(d.p, ci.x, ci.y, 0.17 * u, t * 9.0)
			d._scia(P0, P1, Ce, pd)
		elif not lanciato:
			Atleta.held_disc(d.p, dx, gy, hip, 1, rot, u, pose, gp, t * 9.0)
		else:
			_volo(d, c, Vector2(hand["x"], hand["y"]), gy, u, t - rilascio)
	# ---- anello all'istante della presa
	if presa and attivo and not d.solo_richieste:
		var tc: float = (t - tstart) - (ct + 0.12)   # l'istante in cui il tempo rallentato arriva a ct
		if tc >= 0.0 and tc < 0.4:
			var kk: float = tc / 0.4
			var r: int = _ri(u * (0.3 + kk * 1.2))
			d.p.pring(_ri(Ce.x), _ri(Ce.y), r, _ri(r * 0.8), "#ffffff" if kk < 0.5 else "#fff3b0", 2 if kk < 0.6 else 1)
	# ---- esito
	var res: Dictionary = {"plates": [{"x": cx + 1.6 * u, "p": gp, "col": d.kits[gp.t].get("man", d.kits[gp.t]["shirt"])}], "benefit": false, "result": ""}
	if out is Dictionary:
		var ok: bool = out["caught"] and out["ok"]
		res["benefit"] = ok
		if not out["caught"]:
			res["result"] = "Salto mancato" if salto else "Tuffo mancato"
		else:
			res["result"] = "Greatest!" if ok else "Lancio sbagliato"
	return res


## Il fuori campo: la linea bianca ferma (fino in fondo allo schermo) e, davanti a chi corre, un muro di cartelloni pubblicitari fermi.
static func _fuori_campo(d: DisegnoStacco, xl: float, u: float, gy: int, w: float, h: float) -> void:
	var b_h: int = _ri(0.75 * u)
	var gt: int = gy - _ri(0.3 * u)   # dove comincia il prato
	var xw: int = _ri(xl + 3.3 * u)
	var top: int = gt - b_h - _ri(0.7 * u)
	var largo: int = _ri(w) - xw + 4
	d.p.px(xw - 3, top - 3, largo + 3, gt - top + _ri(0.45 * u) + 6, Pittore.OUT)
	d.p.px(xw, top, largo, gt - top + _ri(0.45 * u), "#1b2748")
	d.p.px(xw, top, largo, 3, "#ffd23f")
	d.p.px(xw, top + _ri((gt - top) / 2.0), largo, 2, "#32467f")
	d.p.px(xw + 10, top + 12, 12, 3, "#ffd23f")
	d.p.px(xw + 10, top + 18, 12, 3, "#ffd23f")
	d.p.ptext("PIXEL", xw + 28, top + 8, {"f": "P", "c": "#ffffff", "a": "l", "o": false})
	d.p.ptext("ULTIMATE", xw + 10, top + _ri((gt - top) / 2.0) + 8, {"f": "p", "c": "#ffd23f", "a": "l", "o": false})
	d.p.px(_ri(xl) - 1, gt, maxi(7, _ri(0.16 * u)), _ri(h) - gt, "#ffffff")


## Il disco rilanciato: parte dalla mano in un arco verso sinistra (verso il campo) ed esce dalla scena; il resto si vede dall'alto, sul campo.
static func _volo(d: DisegnoStacco, c: Dictionary, da: Vector2, gy: int, u: float, tv: float) -> void:
	if d.solo_richieste:
		return
	var f: float = clampf(tv / T_LANCIO, 0.0, 1.0)
	var fine: Vector2 = Vector2(-4.0 * u, gy - 3.2 * u)
	var alto: Vector2 = Vector2((da.x + fine.x) / 2.0, minf(da.y, fine.y) - 1.2 * u)
	var q: Vector2 = DisegnoStacco.bez(da, alto, fine, f)
	Atleta.disc_sprite(d.p, q.x, q.y, 0.17 * u, c["t"] * 9.0)
	if f < 1.0:
		d._scia(da, alto, fine, f)


## La scritta GREATEST in alto, sempre visibile e sempre gialla.
static func titolo(d: DisegnoStacco, c: Dictionary, cx: int, h: float) -> void:
	var a: float = DisegnoStacco.ease_out(clampf(float(c["t"]) / 0.3, 0.0, 1.0))
	d._testo("GREATEST", cx, h * 0.215, _ri(h * 0.085), "#ffd23f", a)
	if int(c["stage"]) == 2 and String(c["quality1"]) != "" and c["phase"] == "aim":
		var b1: float = float(c["bonus1"])
		d._testo("Presa: " + String(c["quality1"]), cx, h * 0.3, 10, "#6dff9e" if b1 >= 1.0 else ("#ffe27a" if b1 >= 0.5 else "#ff8a8a"), a)
