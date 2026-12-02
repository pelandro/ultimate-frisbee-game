class_name Greatest
extends SistemaSim
## Il «Greatest» (novita' dell'app, non c'e' nella PWA): il disco esce dal campo ma un attaccante e' abbastanza vicino da provarci.
## Si apre una scena con due barre a tempo: la prima e' la presa (tuffo o salto), la seconda e' il lancio all'indietro verso un compagno.
## Verde = il compagno lo prende quasi sempre, giallo = ci va vicino, nero = lancio a caso. La seconda barra dipende soprattutto dal Lancio.
## Con `RegolePwa.solo_pwa` e' spento (i test di parita' con la PWA lo disattivano): il disco fuori resta fuori.

const EXTRA: float = 3.0   # oltre la portata normale, fin dove l'attaccante prova ancora a raggiungere il disco (m)
const P_AUTO_PRESA: float = 0.3    # senza scena (squadra del computer, scene spente): probabilita' di base della presa
const P_AUTO_LANCIO: float = 0.3   # idem per il lancio
const DIFF_K: Array = [1.0, 0.85, 0.7, 0.55]   # difficolta' (Facile, Medio, Difficile, Estrema): raggio d'azione e probabilita' del tuo Greatest; per il computer si inverte


## Difficolta' della partita (0..3), come in Stacco.
func _lvl() -> int:
	return clampi(int(g.lvl[1]), 0, 3) if g.lvl.size() > 1 and g.lvl[1] != null else 0


## Fattore di difficolta' per la squadra `team`: la tua (0) peggiora con la difficolta', quella del computer migliora.
func _k(team: int) -> float:
	var k: float = DIFF_K[_lvl()]
	return k if team == 0 else 2.0 - k


## Un attaccante abbastanza vicino al punto in cui il disco esce: lo restituisce (con la distanza), altrimenti null.
func candidato(f: Dictionary, l: Dictionary, atk: Array) -> Variant:
	var best: Variant = null
	var bd: float = 1e9
	for p in atk:
		var d: float = MathJs.hypot(p.x - l["x"], p.y - l["y"])
		if d <= s.prese.reach_of(f, p) + EXTRA * _k(p.t) and d < bd:
			bd = d
			best = p
	if best == null:
		return null
	return {"p": best, "d": bd}


## Il compagno migliore a cui lanciare: libero dai difensori, non troppo lontano, meglio se piu' avanti.
func _bersaglio(gp: GiocatoreSim, team: int) -> GiocatoreSim:
	var best: GiocatoreSim = null
	var bs: float = -1e9
	for q in t[team]:
		if q == gp or not s.prese.in_field(q):
			continue
		var libero: float = 9.0
		for o in t[1 - team]:
			libero = minf(libero, MathJs.hypot(o.x - q.x, o.y - q.y))
		var dist: float = MathJs.hypot(q.x - gp.x, q.y - gp.y)
		var avanti: float = (q.x - gp.x) * dir_of(team)
		var sc: float = minf(libero, 8.0) - 0.12 * dist + 0.05 * avanti
		if sc > bs:
			bs = sc
			best = q
	return best


## Comincia il Greatest se c'e' un attaccante vicino al disco che esce. Restituisce true se ha preso in mano la situazione.
func prova(f: Dictionary, l: Dictionary, atk: Array) -> bool:
	if f.get("greatest") == true:
		return false   # il rilancio di un Greatest che esce di nuovo non ne apre un altro
	if RegolePwa.solo_pwa or g.drill != null or (g.primi != null and g.primi != ""):
		return false   # niente Greatest nell'allenamento e nei Primi passi: li' il disco fuori e' un'altra lezione
	var cd: Variant = candidato(f, l, atk)
	if cd == null:
		return false
	var gp: GiocatoreSim = cd["p"]
	var team: int = int(f["team"])
	var tgt: GiocatoreSim = _bersaglio(gp, team)
	if tgt == null:
		return false
	var hi: bool = bool(f["high"])
	var sk: String = "sal" if hi else "tuf"
	var fuori: float = maxf(0.0, cd["d"] - s.prese.reach_of(f, gp))
	var kd: float = _k(gp.t)
	var p0: float = clampf((0.3 + 0.6 * s.atl.ath_stat(gp, sk) / 100.0 - 0.1 * fuori) * kd, 0.05, 0.95)
	var sl: float = s.atl.ath_stat(gp, "lan")
	# il caso si estrae tutto adesso (sempre nello stesso ordine): cosi' la scena non cambia le estrazioni successive
	var r1: float = s.rng.prossimo()   # presa
	var r2: float = s.rng.prossimo()   # lancio: arriva al compagno
	var r3: float = s.rng.prossimo()   # direzione dell'errore
	var r4: float = s.rng.prossimo()   # distanza dell'errore
	var r5: float = s.rng.prossimo()   # computer: presa
	var r6: float = s.rng.prossimo()   # computer: lancio
	var resolve: Callable = func(b: float) -> Dictionary:
		return {"caught": b > 0.0 and r1 < clampf((p0 * 0.6 + 0.4 * b) * kd, 0.05, 0.97)}
	var resolve2: Callable = func(b: float) -> Dictionary:
		var kind: String = "verde" if b >= 1.0 else ("giallo" if b > 0.0 else "nero")
		var p_ok: float = 0.95 if b >= 1.0 else (0.35 + 0.45 * (b - 0.5) / 0.5 if b > 0.0 else 0.08)
		p_ok = clampf((p_ok + 0.1 * clampf((sl - 60.0) / 40.0, -1.0, 1.0)) * kd, 0.03, 0.97)
		var ang: float = r3 * TAU
		var dist: float = (2.5 + 4.0 * r4) if kind != "nero" else (6.0 + 6.0 * r4)
		return {"caught": true, "ok": r2 < p_ok, "kind": kind, "to": tgt, "mx": tgt.x + MathJs.cos(ang) * dist, "my": tgt.y + MathJs.sin(ang) * dist}
	var apply: Callable = func(out: Dictionary) -> void:
		_esito(f, gp, sk, out)
	var scena: bool = gp.t == 0 and g.opt.get("cine", false) and not g.no_cine and s.ganci.acceso("cine")
	if scena:
		s.ganci.emetti("cine", [{"kind": "greatest", "diver": gp, "to": tgt, "sk": sk, "jump": hi, "timing": true, "resolve": resolve, "resolve2": resolve2, "apply": apply}])
		return true
	# senza scena: la presa e il lancio riescono in base alle statistiche (squadra del computer)
	var b1: float = 1.0 if r5 < P_AUTO_PRESA + 0.4 * s.atl.ath_stat(gp, sk) / 100.0 * clampf(1.0 - 0.1 * fuori, 0.3, 1.0) * kd else 0.0
	var out: Dictionary = resolve.call(b1)
	if out["caught"]:
		out = resolve2.call(1.0 if r6 < P_AUTO_LANCIO + 0.5 * sl / 100.0 else (0.5 if r6 < 0.75 else 0.0))
	apply.call(out)
	return true


## Chiude il Greatest: presa mancata = fuori; altrimenti il disco riparte con un lancio vero verso il compagno.
func _esito(f: Dictionary, gp: GiocatoreSim, sk: String, out: Dictionary) -> void:
	var team: int = int(f["team"])
	if not out["caught"]:
		s.ganci.emetti("toast", ["Salto mancato" if sk == "sal" else "Tuffo mancato", 1 - gp.t])
		s.prese.out_turn(f)
		return
	# presa riuscita: il primo lancio e' completo, l'attaccante ha fatto un tuffo (o un salto) vincente
	s.lanci.register_throw(f["thrower"], true, f["cat"])
	g.st["dive" if sk == "tuf" else "jump"][gp.t] += 1
	g.st["cmp"][team] += 1
	gp.m[sk] += 1
	s.atl.ath_success(gp, sk)
	# il rilancio e' un vero lancio dal punto in cui e' il giocatore: si torna alla vista dall'alto e il disco vola verso il compagno (o dove e' finito il lancio)
	var tgt: GiocatoreSim = out["to"]
	var ax: float = tgt.x if out["ok"] else float(out["mx"])
	var ay: float = tgt.y if out["ok"] else float(out["my"])
	_lancia(gp, ax, ay, tgt if out["ok"] else null)


## Un lancio senza handblock e senza dispersione (l'errore e' gia' deciso dalla seconda barra): stessa forma di Lanci.do_throw.
func _lancia(th: GiocatoreSim, ax: float, ay: float, intended: Variant) -> void:
	var pl: Dictionary = s.lanci.plan_throw(th, ax, ay, 0, 0.0)
	var info: Dictionary = pl["info"]
	var sp: Dictionary = pl["sp"]
	var dl: float = maxf(0.5, MathJs.hypot(pl["tx"] - th.x, pl["ty"] - th.y))
	var team: int = th.t
	g.flight = {"sx": th.x, "sy": th.y, "tx": pl["tx"], "ty": pl["ty"], "t": 0.0, "T": maxf(0.45, dl / (sp["v"] * pl["vm"])), "H": s.lanci.throw_h(pl["kind"], dl), "high": sp["hi"], "team": team,
		"thrower": th, "intended": intended, "sparo": info["sparo"], "info": info, "cat": "buc" if info["c"] > 0.15 else ("spa" if info["sparo"] else "lan"), "kind": pl["kind"], "sp": sp,
		"duo_l": 0.0, "e": sp["ease"], "err": 0.0, "cx": 0.0, "cy": 0.0, "stall": 0.0, "brk": false, "greatest": true}
	g.holder = null
	g.stall_t = 0.0
	g.hold_t = 0.0
	g.st["thr"][team] += 1
	s.lanci.assign_flight()
	s.ganci.emetti("sfx", ["throw", dl, sp["hi"]])
