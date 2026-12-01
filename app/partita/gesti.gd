class_name GestiPartita
extends RefCounted
## I gesti di chi gioca sul campo, trasformati in comandi della sessione (con le coordinate in metri). PWA: i gestori pointerdown, pointermove,
## pointerup e pointercancel del campo, slMove, slDist, syncAimPoint, fingerAdd, il doppio tocco (20-ui/05-input-impostazioni.js), aimUp
## (06-diagnostica-mira.js) e la pressione lunga di frame(). Le soglie sono in pixel logici come i pixel CSS della PWA.

const SL_DEAD: float = 14.0                      # px: sotto questa lunghezza non c'e' direzione e il rilascio annulla
const SL_SENS: Array = [1.3, 1.14, 1.0, 0.86]    # sensibilita' (Impostazioni)
const CH_MAX: float = 55.0                       # metri del lancio massimo
const CH_D1: float = 20.0
const HAM_WIN: float = 0.35

var ses: SessioneMotore
var cam: CameraPartita
var sensibilita: int = 2      # SETT.ds
var altezza_logica: float = 390.0   # CH della PWA
var scala_buffer: float = 0.5       # pixel del buffer per pixel logico (DPR/PXS)
var drag: Variant = null
var ddrag: Variant = null
var aim_pid: int = -1
var ham_t: float = -9.0
var tk_pid: int = -1   # superpoteri: il dito che guida il disco del telecinetico


func _init(sessione: SessioneMotore, camera: CameraPartita) -> void:
	ses = sessione
	cam = camera


func _g() -> StatoPartita:
	return ses.sim.g


## Il gesto in corso si dimentica (ganci.azzera_input, pausa, timeout).
func azzera() -> void:
	drag = null
	ddrag = null
	aim_pid = -1
	tk_pid = -1


## PWA: tkOk(). Il telecinetico e' trasformato e il tuo disco e' in volo: il dito sul campo indica dove guidarlo.
func tk_ok() -> bool:
	var g: StatoPartita = _g()
	return g.hero_on and not g.auto and g.mode == "play" and g.flight != null and int(g.flight["team"]) == 0 and g.pull == null and ses.sim.eroi.hero_on(ses.sim.eroi.hero_of(0, "tele"), "tele")


func _tele(pos: Vector2) -> void:
	var w: Vector2 = _world(pos)
	ses.comando("tele", [w.x, w.y])


func _buf(pos: Vector2) -> Vector2:
	return pos * scala_buffer


func _world(pos: Vector2) -> Vector2:
	var b: Vector2 = _buf(pos)
	return cam.to_world(b.x, b.y)


## PWA: slFull, slDist(len).
func sl_full() -> float:
	return 0.34 * altezza_logica * SL_SENS[sensibilita]


func sl_dist(l: float) -> float:
	var u: float = clampf((l - SL_DEAD) / (sl_full() - SL_DEAD), 0.0, 1.0)
	return 3.5 + (CH_MAX - 3.5) * (0.45 * u + 0.55 * u * u)


## PWA: pointerdown sul campo.
func giu(id: int, pos: Vector2) -> void:
	var g: StatoPartita = _g()
	if tk_ok():
		tk_pid = id
		_tele(pos)
		return
	if ses.replay.on != null:
		ses.comando("salta_replay")   # un tocco salta il replay
		return
	if g.mode == "cine":
		ses.comando("stacco_tocco")
		return
	if g.mode == "ready":
		ses.comando("pull")   # pull a tempo: ogni tocco ferma un indicatore
		return
	if ses.comando("tuffo"):   # difesa automatica: durante il rallentatore basta toccare
		return
	if g.mode != "play" or g.freeze > 0.0 or g.zoom_hold == true or g.walk != null:
		return
	var sprint_now: bool = g.flight != null and Js.vero(g.flight.get("sparo")) and g.sprint != null and g.pull == null
	if sprint_now:
		ses.comando("tieni", [true])   # sparo in volo: tieni premuto per far scattare il tuo corridore
	var in_dif: bool = ses.comandi.in_defense()
	if in_dif and not g.auto and not ses.sim.defman():
		return
	if in_dif and not g.auto:   # difesa manuale: il dito guida il difensore cerchiato
		if ddrag == null:
			ddrag = {"o": pos, "f": pos, "pid": id, "t0": float(g.tick), "mv": false}
		return
	if sprint_now:
		return
	if drag != null and id != aim_pid:   # un'altra dita mentre si mira: lancio alto
		_finger_add(id)
		return
	var h: GiocatoreSim = g.holder
	if h != null and h.t == 0 and g.flight == null and drag == null:
		aim_pid = id
		drag = {"o": pos, "f": pos, "s": float(g.tick), "d": 0.0, "dir_ok": false, "ang": 0.0, "was": false, "iso": false, "multi": false,
			"tw": _world(pos), "pids": {id: true}, "x": cam.sxw(h.x), "y": cam.syw(h.y), "btn": "throw"}
		ses.comando("alto", [0])
		if float(g.tick) - ham_t < HAM_WIN:   # doppio tocco: il secondo tocco, tenuto premuto, e' un lancio alto
			ham_t = -9.0
			drag["multi"] = true
			drag["iso"] = true
			drag["btn"] = "hammer"
			ses.comando("alto", [1])


## PWA: fingerAdd(id). Una seconda dita sul campo durante la mira: lancio alto (il tipo non scende mai).
func _finger_add(id: int) -> void:
	drag["pids"][id] = true
	drag["multi"] = true
	var st: int = 1 if drag["pids"].size() >= 2 else 0
	var g: StatoPartita = _g()
	if st > (int(g.high) if (g.high is int or g.high is float) else (1 if g.high == true else 0)):
		ses.comando("alto", [st])
		drag["btn"] = "hammer"


## PWA: pointermove.
func muovi(id: int, pos: Vector2) -> void:
	if id == tk_pid:
		if tk_ok():
			_tele(pos)
		else:
			tk_pid = -1
			ses.comando("tele", [null])
		return
	if ddrag != null and id == ddrag["pid"]:
		ddrag["f"] = pos
		var v: Vector2 = pos - ddrag["o"]
		var l: float = v.length()
		if l > 12.0:
			ddrag["mv"] = true
			ses.comando("dir_difesa", [v.x / l, v.y / l])
		elif ddrag["mv"]:
			ses.comando("dir_difesa", [null])
		return
	if id != aim_pid or drag == null:
		return
	var vv: Vector2 = pos - drag["o"]   # slMove
	var ln: float = vv.length()
	drag["f"] = pos
	if ln >= SL_DEAD:
		drag["dir_ok"] = true
		drag["was"] = true
		drag["ang"] = atan2(-vv.y, -vv.x)
		drag["d"] = sl_dist(ln)
	else:
		drag["dir_ok"] = false
		drag["d"] = 0.0


## PWA: pointerup (e aimUp).
func su(id: int, pos: Vector2) -> void:
	var g: StatoPartita = _g()
	if id == tk_pid:
		tk_pid = -1
		ses.comando("tele", [null])
		return
	if drag != null and id != aim_pid:
		drag["pids"].erase(id)
	ses.comando("tieni", [false])
	if ddrag != null and id == ddrag["pid"]:
		if not ddrag["mv"] and float(g.tick) - ddrag["t0"] < 0.35:
			var w: Vector2 = _world(pos)
			ses.comando("prendi", [w.x, w.y])
		ddrag = null
		ses.comando("dir_difesa", [null])
		return
	if id == aim_pid and drag != null:
		sync_aim_point()
		var d: Dictionary = drag
		var w2: Vector2 = cam.to_world(d["x"], d["y"])
		var exq: float = 1.18 if float(g.tick) - d["s"] < 0.22 else 1.0
		var tap_w: Variant = null
		if not d["was"] and not d["iso"] and not d["multi"] and float(g.tick) - d["s"] < 0.35:
			tap_w = [d["tw"].x, d["tw"].y]
		drag = null
		aim_pid = -1
		var esito: String = ses.comando("rilascia", [w2.x, w2.y, d["dir_ok"], exq, tap_w])
		if esito == "doppio":
			ham_t = float(g.tick)   # tocco sul campo libero: arma il doppio tocco del lancio alto


## PWA: pointercancel.
func annulla(id: int) -> void:
	if id == tk_pid:
		tk_pid = -1
		ses.comando("tele", [null])
		return
	if drag != null and id != aim_pid:
		drag["pids"].erase(id)
	ddrag = null
	ses.comando("dir_difesa", [null])
	ses.comando("tieni", [false])
	if id == aim_pid and drag != null:
		drag = null
		aim_pid = -1
		ses.comando("alto", [false])


## PWA: syncAimPoint(). Il punto mirato sul campo, agganciato ai pixel del buffer (la camera lo segue).
func sync_aim_point() -> void:
	var g: StatoPartita = _g()
	var h: GiocatoreSim = g.holder
	if drag == null or h == null:
		return
	var d: float = drag["d"]
	if drag["dir_ok"]:
		var wx: float = clampf(h.x + cos(drag["ang"]) * d, 0.5, Campo.FIELD_L - 0.5)
		var wy: float = clampf(h.y + sin(drag["ang"]) * d, 0.5, Campo.FIELD_W - 0.5)
		drag["x"] = cam.sxw(wx)
		drag["y"] = cam.syw(wy)
		drag["wx"] = wx
		drag["wy"] = wy
	else:
		drag["x"] = cam.sxw(h.x)
		drag["y"] = cam.syw(h.y)


## La fase 2 del fotogramma: pressione lunga su un compagno = isolamento.
func fase2() -> void:
	var g: StatoPartita = _g()
	if drag != null and not drag["was"] and not drag["iso"] and float(g.tick) - drag["s"] > 0.5:
		drag["iso"] = true
		ses.comando("chiamata", [drag["tw"].x, drag["tw"].y, true])


## Il punto mirato per la chiamata dei compagni (syncCall): null se non si sta mirando.
func mira() -> Variant:
	if drag == null:
		return null
	sync_aim_point()
	var w: Vector2 = cam.to_world(drag["x"], drag["y"])
	return [w.x, w.y]


## Per la camera e il disegno: {wx, wy} del punto mirato con una direzione, o null.
func mira_camera() -> Variant:
	if drag == null or not drag["dir_ok"] or not drag.has("wx"):
		return null
	return {"wx": drag["wx"], "wy": drag["wy"]}
