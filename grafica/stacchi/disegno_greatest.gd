class_name DisegnoGreatest
extends RefCounted
## Il disegno del «Greatest» (novita' dell'app): l'attaccante corre verso la linea, si butta (o salta) a prendere il disco che esce, resta in aria al rallentatore
## mentre si gira e con una bracciata lo rilancia all'indietro, verso un compagno. Prima barra = presa, seconda barra = lancio.
## Lo stato della scena (tempi, barre, esito) lo tiene Stacco (`stage`, `bar0`, `out`); qui si legge soltanto. Lo chiama DisegnoStacco.disegna.

const RALLENTA: float = 0.5   # tra le due barre il tempo del giocatore va a meta' velocita'
const ARIA: float = 0.55      # quanto sale il salto (in u) sopra la corsa
const T_LANCIO: float = 0.9   # secondi di volo del disco rilanciato

## Posa «carica»: il braccio che prende viene portato davanti al corpo, pronto alla bracciata.
const SK_CARICA: Dictionary = {"L": [[[-0.05, 0.0], [-0.13, 0.42], [-0.42, 0.66]], [[0.06, 0.0], [-0.03, 0.45], [-0.3, 0.74]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [0.2, -0.22], [0.44, -0.36]]], "sh": [0.0, -0.52], "dv": true}
## Posa «bracciata»: il braccio spazza all'indietro, verso il campo (a sinistra), il busto resta girato verso fuori.
const SK_BRACCIATA: Dictionary = {"L": [[[-0.05, 0.0], [-0.2, 0.4], [-0.52, 0.55]], [[0.06, 0.0], [-0.08, 0.46], [-0.4, 0.66]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [-0.3, -0.72], [-0.78, -0.8]]], "sh": [-0.04, -0.52], "dv": true}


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
	if v <= 0.0:
		return {"x": xs, "hip": 0.9, "rot": 0.0, "pose": "run", "tt": tt}
	var k: float = clampf(v / Atleta.DV_CT, 0.0, 1.0)
	var salita: float = sin(k * PI / 2.0)
	var caduta: float = clampf((v - Atleta.DV_CT) / 0.45, 0.0, 1.0)   # dopo il picco, se la presa e' mancata, ricade
	return {"x": lerpf(xs, xc, _agevola(k)) + 0.3 * (v - Atleta.DV_CT if v > Atleta.DV_CT else 0.0), "hip": 0.9 + ARIA * salita * (1.0 - 0.9 * caduta * caduta), "rot": 0.3 * k, "pose": "up", "tt": tt}


## Disegna la scena. Restituisce {plates, benefit, result} per la parte comune di DisegnoStacco (nomi, esito).
static func disegna(d: DisegnoStacco, c: Dictionary, u: float, gy: int, cx: int, w: float, h: float, W: float, sd: float, vt: float) -> Dictionary:
	var sp: Dictionary = c["spec"]
	var gp: GiocatoreSim = sp["diver"]
	var tgt: GiocatoreSim = sp["to"]
	var salto: bool = bool(sp["jump"])
	var aim: bool = c["phase"] == "aim"
	var stage: int = int(c["stage"])
	var out: Variant = c["out"] if c["out"] is Dictionary else null
	var presa: bool = stage == 2   # la prima barra e' andata bene (anche dopo, nella fase del risultato)
	var xs: float = cx - 2.6 * u
	var xc: float = cx + 0.6 * u if salto else Atleta.dive_at(cx + 0.9 * u, u)
	var run_tt: float = sd * 11.0
	# il punto della presa: la mano di chi arriva, nell'istante DV_CT
	var zc: Dictionary = _moto(salto, Atleta.DV_CT, xs, xc, run_tt)
	var hc: Dictionary = Atleta.held_at(zc["x"], gy, zc["hip"], 1, zc["rot"], u, zc["pose"])
	var Ce: Vector2 = Vector2(hc["x"], hc["y"])
	var P0: Vector2 = Vector2(cx - W * 0.42, gy - 3.6 * u)
	var P1: Vector2 = Vector2(cx - W * 0.1, gy - 3.4 * u)
	var t: float = c["t"]
	# ---- tempi: v = tempo dello stacco (rallentato dopo la prima barra), pd = avanzamento del disco in arrivo
	var bar0: float = float(c["bar0"])
	var pd0: float = clampf((bar0 if presa else (t if aim else float(c.get("res_t0", t)))) / 2.7, 0.0, 0.85)
	var v: float
	if presa:
		v = (t - bar0) * RALLENTA
	elif aim:
		v = -1.0
	else:
		v = vt
	var pd: float
	var disc_in: bool = true
	if v < 0.0:
		pd = clampf(t / 2.7, 0.0, 0.85)
	else:
		pd = lerpf(pd0, 1.0, _agevola(v / Atleta.DV_CT))
		disc_in = v < Atleta.DV_CT
	# nel volo di attesa (dopo la presa) il giocatore non atterra: resta al picco e deriva piano
	var vm: float = v
	if presa and v > Atleta.DV_CT:
		vm = Atleta.DV_CT + 0.08 * (1.0 - exp(-(v - Atleta.DV_CT) / 0.6))
	var z: Dictionary = _moto(salto, vm, xs, xc, run_tt if vm <= 0.0 else t)
	var pose: Variant = z["pose"]
	var rot: float = z["rot"]
	var hip: float = z["hip"]
	# ---- la carica e la bracciata (solo dopo la presa)
	var t_lock: float = float(c.get("lock_t", t))
	var rilascio: float = t_lock + 0.2
	var lanciato: bool = presa and c["locked"] and t >= rilascio
	if presa and v > Atleta.DV_CT:
		var carica: float = _agevola((v - Atleta.DV_CT) / 0.9)
		pose = Atleta.sk_mix(Atleta.sk_of(pose, 0.0), SK_CARICA, carica)
		rot = lerpf(rot, 0.4, carica)
		hip += 0.28 * carica
		if c["locked"] and t >= t_lock:
			var br: float = _agevola((t - t_lock) / 0.2)
			pose = Atleta.sk_mix(SK_CARICA, SK_BRACCIATA, br)
			rot = lerpf(rot, 0.3, br)
	if presa and not aim and t > rilascio + 0.2:
		hip = maxf(0.9, hip - 0.6 * minf(1.0, (t - rilascio - 0.2) / 1.0))   # dopo il lancio scende piano
	var dx: float = float(z["x"])
	var tt: float = float(z["tt"])
	d.disegna_atleta(dx, gy, hip, 1, pose, rot, tt, u, null, false, gp)
	# ---- il compagno entra da sinistra e si ferma ad aspettare il lancio
	var xt: float = cx - 3.4 * u
	var tm: float = 0.0
	if presa:
		tm = _agevola((t - bar0) / 1.6)
		var tx: float = lerpf(-0.8 * u, xt, tm)
		var ric: bool = tm >= 1.0
		d.disegna_atleta(tx, gy + _ri(0.4 * u), 0.9, 1, "ready" if ric else "run", 0.0, run_tt if not ric else t, u * 1.04, null, false, tgt)
	# ---- il disco
	var hand: Dictionary = Atleta.held_at(dx, gy, hip, 1, rot, u, pose)
	if not d.solo_richieste:
		if not presa:
			var cp: Vector2 = DisegnoStacco.bez(P0, P1, Ce, pd) if (aim or not presa) else Ce
			if aim or pd < 1.0 or not (out is Dictionary and out["caught"]):
				if out is Dictionary and not out["caught"]:
					var tm2: float = maxf(0.0, vt - Atleta.DV_CT)
					var fin: Vector2 = Vector2(Ce.x + u * 3.0 * tm2, minf(gy - 0.15 * u, Ce.y + u * 5.0 * tm2 * tm2)) if vt >= Atleta.DV_CT else cp
					Atleta.disc_sprite(d.p, fin.x, fin.y, 0.17 * u, t * 9.0)
				else:
					Atleta.disc_sprite(d.p, cp.x, cp.y, 0.17 * u, t * 9.0)
			if aim or vt < Atleta.DV_CT:
				d._scia(P0, P1, Ce, pd)
		elif disc_in:
			var ci: Vector2 = DisegnoStacco.bez(P0, P1, Ce, pd)
			Atleta.disc_sprite(d.p, ci.x, ci.y, 0.17 * u, t * 9.0)
			d._scia(P0, P1, Ce, pd)
		elif not lanciato:
			Atleta.held_disc(d.p, dx, gy, hip, 1, rot, u, pose, gp, t * 9.0)
		else:
			_volo(d, c, out, Vector2(hand["x"], hand["y"]), Vector2(xt, gy - 1.2 * u), gy, u, t - rilascio, tgt)
	# ---- anello all'istante della presa
	if presa and not d.solo_richieste:
		var tc: float = (t - bar0) - Atleta.DV_CT / RALLENTA
		if tc >= 0.0 and tc < 0.4:
			var kk: float = tc / 0.4
			var r: int = _ri(u * (0.3 + kk * 1.2))
			d.p.pring(_ri(Ce.x), _ri(Ce.y), r, _ri(r * 0.8), "#ffffff" if kk < 0.5 else "#fff3b0", 2 if kk < 0.6 else 1)
	# ---- esito
	var res: Dictionary = {"plates": [{"x": cx + 1.6 * u, "p": gp, "col": d.kits[gp.t].get("man", d.kits[gp.t]["shirt"])}], "benefit": false, "result": ""}
	if presa:
		res["plates"].append({"x": xt, "p": tgt, "col": d.kits[tgt.t].get("man", d.kits[tgt.t]["shirt"])})
	if out is Dictionary:
		var ok: bool = out["caught"] and out["ok"]
		res["benefit"] = ok
		if not out["caught"]:
			res["result"] = "Salto mancato" if salto else "Tuffo mancato"
		else:
			res["result"] = "Greatest!" if ok else "Lancio sbagliato"
	return res


## Il disco rilanciato: va verso il compagno in un arco; se il lancio e' riuscito finisce nella sua mano, altrimenti cade vicino o lontano.
static func _volo(d: DisegnoStacco, c: Dictionary, out: Variant, da: Vector2, a: Vector2, gy: int, u: float, tv: float, tgt: GiocatoreSim) -> void:
	if d.solo_richieste:
		return
	var ok: bool = out is Dictionary and bool(out["ok"])
	var f: float = clampf(tv / T_LANCIO, 0.0, 1.0)
	var fine: Vector2 = a
	if not ok:
		var kind: String = String(out["kind"]) if out is Dictionary else "nero"
		var lato: float = 1.0 if (out is Dictionary and float(out["mx"]) > tgt.x) else -1.0
		fine = Vector2(a.x + lato * u * (0.9 if kind == "giallo" else 2.2), gy - 0.15 * u)
	var alto: Vector2 = Vector2((da.x + fine.x) / 2.0, minf(da.y, fine.y) - 1.4 * u)
	var q: Vector2 = DisegnoStacco.bez(da, alto, fine, f)
	if f >= 1.0 and ok:
		var hh: Dictionary = Atleta.held_at(a.x, gy + _ri(0.4 * u), 0.9, 1, 0.0, u * 1.04, "ready")
		Atleta.disc_sprite(d.p, hh["x"], hh["y"], 0.17 * u, 0.0)
		return
	Atleta.disc_sprite(d.p, q.x, q.y, 0.17 * u, c["t"] * 9.0)
	if f < 1.0:
		d._scia(da, alto, fine, f)


## La scritta GREATEST in alto, sempre visibile; dopo la presa lampeggia piano (oro e bianco).
static func titolo(d: DisegnoStacco, c: Dictionary, cx: int, h: float) -> void:
	var lampo: bool = int(c["stage"]) == 2 and int(float(c["t"]) * 6.0) % 2 == 0
	var a: float = DisegnoStacco.ease_out(clampf(float(c["t"]) / 0.3, 0.0, 1.0))
	d._testo("GREATEST", cx, h * 0.215, _ri(h * 0.085), "#fff" if lampo else "#ffd23f", a)
	if int(c["stage"]) == 2 and String(c["quality1"]) != "" and c["phase"] == "aim":
		var b1: float = float(c["bonus1"])
		d._testo("Presa: " + String(c["quality1"]), cx, h * 0.3, 10, "#6dff9e" if b1 >= 1.0 else ("#ffe27a" if b1 >= 0.5 else "#ff8a8a"), a)
