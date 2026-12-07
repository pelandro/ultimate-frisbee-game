class_name Playbook
extends SistemaSim
## Schemi d'attacco a sequenza (playbook): formazione, movimenti per fase, attesa del taglio, passaggi consentiti, attacco in meta e formazione libera.
## PWA: 03-movimento-schemi.js (PLAYBOOK, startPlay, pbTarget, updatePlay, brickSet, anchor...), 03b-playbook.js (ezCheck), 03c-schema-1in34.js.
## Lo stato di ogni schema in corso e' g.pb[squadra]: un Dictionary con id, phase, stage ('set'|'go'), stage_t, shift, hu, hy, follow, role, rp, wp, post, active, ready, prep
## (e, quando servono, cspot e read). Le chiavi numeriche (id del giocatore) sono interi.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const PB_ROLES: Array[String] = ["H1", "H2", "H3", "C1", "C2", "C3", "C4"]
const PB_STALL: float = 3.0   # il portatore aspetta che lo schema sia pronto, ma non oltre lo stall 3: da li' lo schema si abbandona e si gioca libero
const PB_END: float = 1.0     # secondi dopo lo stall massimo in cui lo schema finisce da solo
const PB_CENTER: float = 6.0  # oltre questi metri dal centro chi ha il disco passa prima all'handler centrale
const PB_PREP_STALL: float = 6.0   # fino a quando lo aspetta
const PB_FREE: float = 3.5
const PB_FREE_D: float = 2.7
const PB_OPEN_T: float = 3.5
const PB_OPEN_M: float = 6.0
const PB_OPEN_G: float = 10.0
const PB_WIDE: float = 12.0
const PB_WIDE_T: float = 1.5
const PB_HOLD: float = 6.5
const RZ_BACK: float = 3.0
const EZ_LINE: float = FIELD_L - 2.0 * EZ   # la linea di meta che si attacca, in metri dalla propria (64)
const EZ_NEAR: float = 22.0


## PWA: pbBook(sch). Sceglie la variante di uno schema (anche per la tua squadra: decide i tagli dei compagni).
func pb_book(sch: String) -> String:
	if not SchemiDati.PB_VAR.has(sch):
		return sch
	var v: Array = SchemiDati.PB_VAR[sch]
	var r: float = s.rng.prossimo()
	for e in v:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return v[v.size() - 1][0]


## PWA: adhOf(p). Quanto segue lo schema: Visione 40 -> 79%, 55 -> 87%, 70 -> 95%, da 80 in su esattamente come disegnato.
func adh_of(p: GiocatoreSim) -> float:
	return clampf(0.58 + 0.53 * s.ia_att.vis_of(p), 0.7, 1.0)


## PWA: pbStall(pb). Gli schemi con piu' tagli di fila (1 in 3-4) aspettano un po' di piu'.
func pb_stall(pb: Dictionary) -> float:
	var book: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]
	return book["stall"] if book.has("stall") else PB_STALL


## PWA: pbPos(pb,team,u,y,m). Posizione di uno schema: [u, y] si sposta con il punto di partenza del portatore; 'a' assoluta; 'h' relativa a dove il portatore ha iniziato.
func pb_pos(pb: Dictionary, team: int, u: float, y: float, m: Variant) -> Dictionary:
	var d: float = dir_of(team)
	var own: float = EZ if d > 0.0 else FIELD_L - EZ
	var uu: float
	if m == "a":
		uu = u
	elif m == "h":
		uu = pb["hu"] + u
	else:
		uu = u + pb["shift"]
	var yy: float = pb["hy"] + y if m == "h" else y
	return {"x": clampf(own + d * uu, 1.0, FIELD_L - 1.0), "y": clampf(yy, 2.5, FIELD_W - 2.5)}


## Posizione dal punto [u, y, (m)] di una tabella di SchemiDati.
func pb_pos_p(pb: Dictionary, team: int, pt: Array) -> Dictionary:
	return pb_pos(pb, team, pt[0], pt[1], pt[2] if pt.size() > 2 else null)


## PWA: startPlay(team, force). Avvia uno schema (quello scelto, o `force`: l'attacco in meta).
func start_play(team: int, force: String = "") -> void:
	# rs: il punto da cui si riparte. Dopo un turnover chi raccoglie sta ancora correndo verso il disco (G.walk): la formazione si dispone attorno al disco
	# (o al punto della linea di meta dove lo porta), non attorno a dove si trova lui in quel momento, a volte 20-30 m piu' indietro
	var sch: String = force if force != "" else (g.sch["att"] if team == 0 else g.opp["att"])
	var h0: GiocatoreSim = g.holder
	var rs: Variant = h0
	if h0 != null and g.walk != null:
		rs = g.walk["line"] if g.walk.get("line") != null else g.walk["pick"]
	# ripresa vicino alla meta (turnover, brick, timeout): si gioca subito l'attacco in meta
	var near: bool = false
	if force != "ez" and h0 != null and h0.t == team:
		near = (rs.x - (EZ if dir_of(team) > 0.0 else FIELD_L - EZ)) * dir_of(team) > EZ_LINE - EZ_NEAR
	var bk: String = "ez" if near else pb_book(sch)
	var book: Variant = SchemiDati.PLAYBOOK.get(bk)
	if force == "":
		if g.ez_used == null:
			g.ez_used = [false, false]
		g.ez_used[team] = false   # nuovo possesso: l'attacco in meta si puo' usare di nuovo
		var r_tab: Dictionary = g.sch_r if team == 0 else g.def_r
		var k: String = g.sch["att"] if team == 0 else g.sch["def"]
		if not r_tab.has(k):
			r_tab[k] = [0, 0]
		r_tab[k][0] += 1   # per il riepilogo: possessi per schema (tuo attacco, tua difesa)
		if g.rep.is_empty():
			g.rep = [{"k": "", "n": 0}, {"k": "", "n": 0}]
		var rr: Dictionary = g.rep[team]   # possessi di fila con lo stesso schema: la difesa avversaria si adatta (adaptOf)
		if rr["k"] == sch:
			rr["n"] += 1
		else:
			rr["k"] = sch
			rr["n"] = 1
	if g.pb.size() < 2:
		g.pb = [null, null]
	var h: GiocatoreSim = g.holder
	if book == null or h == null or h.t != team:
		g.pb[team] = null
		return
	var d: float = dir_of(team)
	var own: float = EZ if d > 0.0 else FIELD_L - EZ
	var uh: float = (rs.x - own) * d   # da dove si riparte: la formazione si muove con il disco
	# PARTENZA DAL CENTRO: tutti vanno prima nella formazione dello schema ('set') e i tagli partono solo con il disco in mano all'handler centrale (H1).
	# Se chi ha il disco e' lontano dal centro (dopo il pull o un turnover) un altro handler va al centro e riceve il primo passaggio (pb.prep)
	var pb: Dictionary = {"id": bk, "phase": 0, "stage": "set", "stage_t": 0.0, "shift": clampf(uh, -2.0, 30.0) - 0.6, "hu": uh, "hy": rs.y,
		"follow": {}, "role": {}, "rp": {}, "wp": {}, "post": {}, "active": true, "ready": false, "prep": false}
	var others: Array = []
	for p in t[team]:
		if p != h:
			others.append(p)
	var set_pos: Dictionary = {}
	var s0: Dictionary = book["phases"][0].get("set", {})
	if near:
		if g.ez_used == null:
			g.ez_used = [false, false]
		g.ez_used[team] = true
		g.st["ez"][team] += 1
	var cspot: Dictionary = {"x": rs.x, "y": MID}
	var cen: GiocatoreSim = null
	if bk != "ez" and absf(rs.y - MID) > PB_CENTER:
		var hs: Array = []
		for p in others:
			if p.role == "H":
				hs.append(p)
		hs = Js.ordina_stabile(hs, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return MathJs.hypot(a.x - cspot["x"], a.y - cspot["y"]) - MathJs.hypot(b.x - cspot["x"], b.y - cspot["y"]))
		cen = hs[0] if hs.size() > 0 else null
	var hr: String = "H1"
	if cen != null:
		var sy_of: Callable = func(r: String) -> float: return s0[r][1] if s0.has(r) else (MID - 10.0 if r == "H2" else MID + 10.0)
		hr = "H2" if absf(sy_of.call("H2") - rs.y) <= absf(sy_of.call("H3") - rs.y) else "H3"   # chi ha il disco fa da handler di lato, dal suo lato
		pb["prep"] = true
		pb["cspot"] = cspot
		pb["role"][cen.id] = "H1"
		pb["rp"]["H1"] = cen
	pb["role"][h.id] = hr
	pb["rp"][hr] = h
	var roles: Array = []
	for r in PB_ROLES:
		if not pb["rp"].has(r):
			roles.append(r)
	var rest: Array = []
	for p in others:
		if p != cen:
			rest.append(p)
	for r in roles:
		var sp: Variant = s0.get(r)
		set_pos[r] = pb_pos_p(pb, team, sp) if sp != null else {"x": h.x, "y": h.y}
	var pairs: Array = []
	for p in rest:
		for r in roles:
			pairs.append([MathJs.hypot(p.x - set_pos[r]["x"], p.y - set_pos[r]["y"]) + (0.0 if (p.role == "H") == (r[0] == "H") else 25.0), p, r])   # handler agli handler, cutter ai cutter
	pairs = Js.ordina_stabile(pairs, func(a: Array, b: Array) -> float: return a[0] - b[0])
	var up: Dictionary = {}
	var ur: Dictionary = {}
	for e in pairs:
		var p2: GiocatoreSim = e[1]
		var r2: String = e[2]
		if up.has(p2) or ur.has(r2):
			continue
		up[p2] = true
		ur[r2] = true
		pb["role"][p2.id] = r2
		pb["rp"][r2] = p2
	for p in t[team]:
		pb["follow"][p.id] = s.rng.prossimo() < adh_of(p)
	g.pb[team] = pb


## PWA: pbTarget(team,p). Dove deve andare p secondo lo schema: {x,y,am,vm}, {hold:true}, {free:true,post} oppure null.
func pb_target(team: int, p: GiocatoreSim) -> Variant:
	var pb: Variant = g.pb[team] if g.pb.size() > team else null
	if pb == null or not pb["active"] or not pb["follow"].get(p.id, false):
		return null
	var r: Variant = pb["role"].get(p.id)
	var ph: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]["phases"][int(pb["phase"])]
	if r == null:
		return null
	if pb["prep"] and r == "H1":
		return {"x": pb["cspot"]["x"], "y": pb["cspot"]["y"], "am": 1.0, "vm": 1.0}   # l'handler centrale va al centro a prendere il primo passaggio
	if int(pb["phase"]) == 0 and pb["stage"] == "set":
		var sp: Variant = ph["set"].get(r)
		if sp == null:
			return {"hold": true}
		var tt: Dictionary = pb_pos_p(pb, team, sp)
		var far: bool = MathJs.hypot(p.x - tt["x"], p.y - tt["y"]) > 10.0
		return {"x": tt["x"], "y": tt["y"], "am": 1.15 if far else 1.0, "vm": 1.05 if far else 0.9}   # chi e' rimasto indietro (dopo un lancio lungo) corre al suo posto
	var way: Variant = ph["go"].get(r)
	if way == null:
		if not pb["post"].has(p.id):
			var sp2: Variant = ph["set"].get(r) if (int(pb["phase"]) == 0 and ph.has("set")) else null
			pb["post"][p.id] = pb_pos_p(pb, team, sp2) if sp2 != null else {"x": p.x, "y": p.y}
		return {"free": true, "post": pb["post"][p.id]}   # handler dietro: vanno al loro posto e li' cercano di liberarsi
	if not pb["wp"].has(p.id):
		var t0: Dictionary = pb_pos_p(pb, team, way[0])
		pb["wp"][p.id] = 1 if (way.size() > 1 and MathJs.hypot(p.x - t0["x"], p.y - t0["y"]) > 12.0) else 0   # se parte lontano dal punto della finta, va direttamente al taglio
	var i: int = int(pb["wp"][p.id])
	var tg: Dictionary = pb_pos_p(pb, team, way[i])
	if i < way.size() - 1 and MathJs.hypot(p.x - tg["x"], p.y - tg["y"]) < 2.5:
		i += 1
		pb["wp"][p.id] = i
		tg = pb_pos_p(pb, team, way[i])
	return {"x": tg["x"], "y": tg["y"], "am": 1.0, "vm": 1.0}


## PWA: updatePlay(dt). Fa avanzare gli schemi in corso: formazione, tagli, attesa del ricevitore previsto.
func update_play(dt: float) -> void:
	for team in [0, 1]:
		var pb: Variant = g.pb[team] if g.pb.size() > team else null
		if pb == null or not pb["active"]:
			continue
		if g.poss != team:
			pb["active"] = false   # possesso perso: finito
			continue
		if g.holder != null and g.holder.t == team and g.flight == null and g.stall_t > (PB_PREP_STALL if pb["prep"] else pb_stall(pb) + PB_END):
			pb["active"] = false   # chi ha il disco non ha passato in tempo: si torna al gioco libero, dove si continua a tagliare
			continue
		if not RegolePwa.solo_pwa and squadra_ferma(team, pb, dt):
			pb["active"] = false   # lo schema tiene tutti fermi (aspetta il passaggio all'handler centrale o i tagli sono finiti): si gioca libero
			continue
		pb["stage_t"] += dt
		var book: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]
		var ph: Dictionary = book["phases"][int(pb["phase"])]
		if pb["stage"] == "set":
			if g.walk != null or g.pull != null or pb["prep"]:
				continue   # finche' il disco non e' all'handler centrale nessuno taglia
			var ok: bool = true
			for p in t[team]:
				if not pb["follow"].get(p.id, false) or p == g.holder:
					continue
				var sp: Variant = ph["set"].get(pb["role"].get(p.id))
				if sp != null:
					var tt: Dictionary = pb_pos_p(pb, team, sp)
					if MathJs.hypot(p.x - tt["x"], p.y - tt["y"]) > 3.5:
						ok = false
			if ok or pb["stage_t"] > book.get("setT", 1.2):
				pb["stage"] = "go"
				pb["stage_t"] = 0.0   # setT: quanto si aspetta chi e' in ritardo
		elif ph.get("ready") != null:
			var rp: Variant = pb["rp"].get(ph["ready"])
			if rp == null or not pb["follow"].get(rp.id, false):
				pb["ready"] = true
			else:
				var way: Array = ph["go"][ph["ready"]]
				var w1: Array = way[way.size() - 1]
				var f: Dictionary = pb_pos_p(pb, team, w1)
				pb["ready"] = MathJs.hypot(rp.x - f["x"], rp.y - f["y"]) < ph.get("readyR", 10.0) or pb["stage_t"] > ph.get("readyT", 3.2)   # per i tagli che devono arrivare quasi in fondo
		else:
			pb["ready"] = pb["stage_t"] > 0.8
		if ph.get("auto", false) and pb["stage"] == "go" and pb["ready"] and int(pb["phase"]) + 1 < book["phases"].size():
			pb["phase"] += 1
			pb["stage_t"] = 0.0
			pb["ready"] = false
			pb["wp"] = {}   # fase senza passaggio: quando il taglio e' pronto parte la successiva


## Novita' dell'app (docs/DIFFERENZE-NOTE.md): nella PWA, finito il taglio previsto (o in attesa del passaggio all'handler centrale), i compagni restavano
## fermi fino allo stall 4-6, quando lo schema si abbandonava. Qui lo schema si abbandona quando, con il disco in mano, al massimo un compagno si muove
## per piu' di SCHEMA_FERMO_T secondi. Il tempo si conta in pb["fermi"], solo nell'app.
const SCHEMA_FERMO_T: float = 1.0
const FERMO_V: float = 0.6   # sotto questa velocita' (m/s) un giocatore conta come fermo


func squadra_ferma(team: int, pb: Dictionary, dt: float) -> bool:
	var h: GiocatoreSim = g.holder
	if h == null or h.t != team or g.flight != null or g.walk != null or g.pull != null:
		pb["fermi"] = 0.0
		return false
	var mossi: int = 0
	for p in t[team]:
		if p != h and MathJs.hypot(p.vx, p.vy) >= FERMO_V:
			mossi += 1
	pb["fermi"] = 0.0 if mossi >= 2 else float(pb.get("fermi", 0.0)) + dt
	return pb["fermi"] > SCHEMA_FERMO_T


## PWA: pbLoose(h). Lo schema non trattiene il disco all'infinito.
func pb_loose(h: GiocatoreSim) -> bool:
	if g.hold_t > PB_HOLD:
		return true
	if g.hold_t < PB_WIDE_T:
		return false
	var d: float = dir_of(h.t)
	var defs: Array = t[1 - h.t]
	var cr: float = s.gittata.throw_comf(h)
	var need: float = PB_OPEN_M if g.hold_t >= PB_OPEN_T else PB_WIDE
	for q in t[h.t]:
		if q == h:
			continue
		var dx: float = q.x - h.x
		var dist: float = MathJs.hypot(dx, q.y - h.y)
		if dist >= 8.0 and dist <= cr and dx * d >= PB_OPEN_G:
			var libero: bool = true
			for df in defs:
				if not (MathJs.hypot(df.x - q.x, df.y - q.y) >= need):
					libero = false
					break
			if libero:
				return true
	return false


## PWA: pbWait(h). Il portatore aspetta che lo schema sia pronto?
func pb_wait(h: GiocatoreSim) -> bool:
	var pb: Variant = g.pb[h.t] if g.pb.size() > h.t else null
	if pb == null or not pb["active"] or not pb["follow"].get(h.id, false):
		return false
	if not pb["prep"] and pb_loose(h):
		return false
	if pb["prep"]:
		var c: Variant = pb["rp"].get("H1")
		return c != null and pb["follow"].get(c.id, false) and g.stall_t < PB_PREP_STALL and MathJs.hypot(c.x - pb["cspot"]["x"], c.y - pb["cspot"]["y"]) > 2.5   # aspetta che l'handler centrale sia al suo posto
	return g.stall_t < pb_stall(pb) and (pb["stage"] == "set" or not pb["ready"])


## PWA: pbAllowed(th). A chi puo' lanciare chi segue lo schema (null = a chiunque).
func pb_allowed(th: GiocatoreSim) -> Variant:
	var pb: Variant = g.pb[th.t] if g.pb.size() > th.t else null
	if pb == null or not pb["active"] or not pb["follow"].get(th.id, false):
		return null
	if pb["prep"]:
		var c: Variant = pb["rp"].get("H1")
		return [c] if (c != null and pb["follow"].get(c.id, false) and g.stall_t < PB_PREP_STALL) else null   # primo passaggio: all'handler centrale
	if pb["stage"] == "set" or g.stall_t >= pb_stall(pb) or g.hold_t > PB_HOLD:
		return null
	var ph: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]["phases"][int(pb["phase"])]
	var pas: Array = ph.get("pass", [])
	if pas.is_empty():
		return null
	var al: Array = []
	for r in pas:
		var q: Variant = pb["rp"].get(r)
		if q != null and pb["follow"].get(q.id, false):
			al.append(q)
	return al if not al.is_empty() else null


## PWA: playOnCatch(team,p). Il primo passaggio dopo un pull preso dall'IA non ha ancora uno schema: lo avvia catchBy.
func play_on_catch(team: int, p: GiocatoreSim) -> void:
	var pb: Variant = g.pb[team] if g.pb.size() > team else null
	if pb == null or not pb["active"]:
		return
	if pb["prep"]:   # il primo passaggio e' arrivato al centro: da qui la formazione si completa e partono i tagli
		if pb["role"].get(p.id) != "H1":
			pb["active"] = false
			return
		var d: float = dir_of(team)
		var own: float = EZ if d > 0.0 else FIELD_L - EZ
		var u: float = (p.x - own) * d
		pb["prep"] = false
		pb["stage_t"] = 0.0
		pb["shift"] = clampf(u, -2.0, 30.0) - 0.6
		pb["hu"] = u
		pb["hy"] = p.y
		return
	var book: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]
	var ph: Dictionary = book["phases"][int(pb["phase"])]
	var has_next: bool = int(pb["phase"]) + 1 < book["phases"].size()
	var alt: Variant = ph["alt"].get(pb["role"].get(p.id)) if ph.has("alt") else null
	if alt != null:
		pb["id"] = alt[0]
		pb["phase"] = alt[1]
		pb["stage"] = "go"
		pb["stage_t"] = 0.0
		pb["ready"] = false
		pb["wp"] = {}   # il disco e' andato al ricevitore dell'altra variante: si continua con quella
	elif has_next and ph.has("pass") and not ph["pass"].is_empty() and pb["role"].get(p.id) == ph["pass"][0]:
		pb["phase"] += 1
		pb["stage"] = "go"
		pb["stage_t"] = 0.0
		pb["ready"] = false
		pb["wp"] = {}   # il ricevitore previsto ha preso: parte la fase successiva
	else:
		pb["active"] = false


## PWA: brickSet(). BRICK: il pull e' uscito e si riparte dal segno al centro: l'attacco si dispone subito e ogni difensore si mette davanti al suo uomo.
func brick_set() -> void:
	var pp: int = g.poss
	var d: float = dir_of(pp)
	var hh: GiocatoreSim = g.holder
	var sch: String = g.sch["att"] if pp == 0 else g.opp["att"]
	var side: float = 1.0 if hh.y < MID else -1.0
	var pb: Variant = g.pb[pp] if g.pb.size() > pp else null
	for p in t[pp]:
		if p == hh:
			continue
		var sp: Variant = null
		if pb != null and pb["follow"].get(p.id, false):
			sp = SchemiDati.PLAYBOOK[pb["id"]]["phases"][0]["set"].get(pb["role"].get(p.id))
		var tg: Dictionary = pb_pos_p(pb, pp, sp) if sp != null else anchor(sch, p.slot, hh, d, side)
		p.x = tg["x"]
		p.y = tg["y"]
		p.vx = 0.0
		p.vy = 0.0
		p.fl = null
		p.fl_d = 0.0
		p.boost = 0.0
	for i in t[1 - pp].size():
		var q: GiocatoreSim = t[1 - pp][i]
		var m: Variant = q.mark if q.mark != null else hh
		q.x = clampf(m.x + d * (2.6 if m == hh else 2.2), 1.0, FIELD_L - 1.0)
		q.y = m.y if q.mark != null else clampf(hh.y + (i - 3) * 4.0, 2.5, FIELD_W - 2.5)
		q.vx = 0.0
		q.vy = 0.0
		q.fl = null
		q.fl_d = 0.0
		q.boost = 0.0


## PWA: anchor(sch,slot,H,d,side). Il posto di formazione libera di uno schema (SLOTS), accorciato vicino alla meta (RZ_BACK).
func anchor(sch: String, slot: int, hold: Variant, d: float, side: float) -> Dictionary:
	var tab: Array = SchemiDati.SLOTS[sch]
	var sl: Array = tab[slot]
	var f: float = sl[0]
	if f > 0.0:
		var top: float = -INF
		for q in tab:
			top = maxf(top, q[0])
		var room: float = ((FIELD_L - RZ_BACK if d > 0.0 else RZ_BACK) - hold.x) * d
		if room < top:
			f *= maxf(room, 0.0) / top
	return {"x": clampf(hold.x + d * f, 1.0, FIELD_L - 1.0), "y": clampf(sl[2] if sl[1] == "a" else hold.y + side * sl[2], 2.5, FIELD_W - 2.5)}


## PWA: ezCheck(team,p). Dopo una presa vicino alla meta: una volta per possesso si chiama l'attacco in meta.
func ez_check(team: int, p: GiocatoreSim) -> void:
	if g.ez_used == null:
		g.ez_used = [false, false]
	var pb: Variant = g.pb[team] if g.pb.size() > team else null
	if g.ez_used[team] or (pb != null and pb["active"]) or Campo.in_ez(p, dir_of(team)):
		return
	var u: float = (p.x - (EZ if dir_of(team) > 0.0 else FIELD_L - EZ)) * dir_of(team)
	if u < EZ_LINE - 20.0 or u > EZ_LINE - 2.0:
		return
	var vicini: int = 0
	for q in t[team]:
		if q != p and MathJs.hypot(q.x - p.x, q.y - p.y) < EZ_NEAR:
			vicini += 1
	if vicini < 3:
		return   # compagni ancora lontani (lancio lungo): si gioca libero e si chiama alla presa dopo
	g.ez_used[team] = true
	start_play(team, "ez")
	var nb: Variant = g.pb[team] if g.pb.size() > team else null
	if nb != null:
		nb["stage"] = "set"
		g.st["ez"][team] += 1
