class_name SquadraCoppa
extends RefCounted
## La squadra della festa del titolo: i trofei, il capitano che alza la coppa, le tre esultanze di chi sta dietro e il grido «Ehi!».
## PWA: 50-schermate/32-alza-coppa.js (CUP_TR, CUP_FEST, cupTeam, cupTrophy, cupCap, cupCapLift, cupLifter, CUP_DO, cupShout, cupBubble, cupPairs).
## Tutto dipende dal tempo e da ihash: nessun caso.

const BEAT: float = 0.24   # un passo del balletto (PWA: CUP_BEAT)
const LIFT: float = 1.05   # coppa in alto
const DANCE: float = LIFT + 2.0 * BEAT   # inizio del balletto
const STILL: float = DANCE + 6.5 * BEAT   # il fotogramma fisso con «riduci animazioni»
const BACK: int = 99   # piedi: fila sul gradino alto
const MID: int = 111   # fila sul gradino basso
const FRONT: int = 129   # capitano sul tappeto

const ORO: Dictionary = {"o": Pittore.OUT, "W": "#ffffff", "L": "#fff1a8", "G": "#ffcf3a", "D": "#c4851c", "B": "#4a2f1e", "b": "#6e4a2e", "P": "#ffe680"}
const ARGENTO: Dictionary = {"o": Pittore.OUT, "W": "#ffffff", "L": "#eef3f9", "G": "#c3cedb", "D": "#7a889e", "B": "#1f3566", "b": "#2f5296", "P": "#ffd23f"}
## hold: righe dalla base alla presa con la coppa al petto; chest: altezza delle mani al petto; spread: mani alle anse; rib: dove sono legati i nastri; shine: dove brilla.
const TROFEI: Dictionary = {
	"coppa": {"pal": ORO, "hold": 8, "chest": 3, "spread": 5, "rib": [[-5, -6], [5, -6]], "shine": [-3, -11], "rows": [
		"...ooooooo...", "..oWLLGGGDo..", "oooLGGGGGDooo", "oGoLGGGGGDoGo", "oGooLGGGDooGo", "oDGooLGDooGDo", ".ooooLGDoooo.", "....oLGDo....", ".....oGo.....", "....oLGDo....", "..ooooooooo..", "..oBbbPbbBo..", "..ooooooooo.."]},
	"europa": {"pal": ARGENTO, "hold": 10, "chest": 4, "spread": 6, "rib": [[-5, -8], [5, -8]], "shine": [-3, -14], "rows": [
		"....ooooooo....", "...oWLLGGGDo...", "ooooLGGGGGDoooo", "oGGoLGGGGGDoGGo", "oGooLGGGGGDooGo", "oGo.oLGGGDo.oGo", "oGDooLGGGDooDGo", ".oGDooLGDooDGo.", "..ooooLGDoooo..", ".....oLGDo.....", "......oGo......", "......oDo......", ".....oLGDo.....", "...ooooooooo...", "...oBbbPbbBo...", "...ooooooooo..."]},
	"disco": {"pal": ORO, "hold": 6, "chest": 6, "spread": 2, "rib": [[-3, -10], [3, -10]], "shine": [-3, -12], "rows": [
		"..ooooooo..", ".oWWLLGGGo.", "oLLGGGGGGDo", ".ooDDDDDDo.", "...ooooo...", "....oGo....", "...oLGDo...", "..oLGWGDo..", "...oLGDo...", "....oGo....", "...oLGDo...", ".ooooooooo.", ".oBbbPbbBo.", ".ooooooooo."]},
}
## Le tre feste: trofeo, esultanza della squadra dietro, colori del palco e posti [x dal centro, fila 0 dietro / 1 in mezzo], dal piu' vicino al capitano.
const FESTE: Dictionary = {
	"camp": {"tr": "coppa", "back": "ballo", "carpet": "#9b2335", "trim": "#ffd23f", "lift": false, "fire": false,
		"slots": [[-16, 1], [16, 1], [-10, 0], [10, 0], [-32, 1], [32, 1], [-25, 0], [25, 0], [-48, 1], [48, 1], [-40, 0], [40, 0]]},
	"eu": {"tr": "europa", "back": "onda", "carpet": "#1d3f8a", "trim": "#9cc3ff", "lift": true, "fire": false,
		"slots": [[-18, 1], [18, 1], [-10, 0], [10, 0], [-34, 1], [34, 1], [-25, 0], [25, 0], [-50, 1], [50, 1], [-40, 0], [40, 0]]},
	"us": {"tr": "disco", "back": "petto", "carpet": "#8e1f2c", "trim": "#f4f4f4", "lift": false, "fire": true,
		"slots": [[-15, 1], [-26, 1], [15, 1], [26, 1], [-25, 0], [-36, 0], [25, 0], [36, 0], [-41, 1], [-52, 1], [41, 1], [52, 1]]},
}
const EHI: Array = ["####.#..#.###.#", "#....#..#..#..#", "###..####..#..#", "#....#..#..#...", "####.#..#.###.#"]

var p: Pittore
var omini: DisegnoOmini
var festa: Dictionary = {}   # FESTE[kind]
var dati: Dictionary = {}    # {kit, cap, lifters, mates, rib}


func _init(pittore: Pittore) -> void:
	p = pittore
	omini = DisegnoOmini.new(pittore, CameraPartita.new(), Effetti.new())
	omini.pal = Stadio.PAL_BASE


static func ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func morbido(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## PWA: cupPairs(mates). Petto contro petto: compagni vicini nella stessa fila fanno coppia (pi = quale coppia; side -1 a sinistra).
static func coppie(mates: Array) -> void:
	var pi: int = 0
	for row in [0, 1]:
		var r: Array = Js.ordina_stabile(mates.filter(func(m: Dictionary) -> bool: return m["row"] == row), func(a: Dictionary, b: Dictionary) -> float: return a["x"] - b["x"])
		var i: int = 0
		while i + 1 < r.size():
			if r[i + 1]["x"] - r[i]["x"] <= 12:
				r[i]["pair"] = true
				r[i + 1]["pair"] = true
				r[i]["side"] = -1
				r[i + 1]["side"] = 1
				r[i]["pi"] = pi
				r[i + 1]["pi"] = pi
				pi += 1
				i += 1
			i += 1


func _omino(look: Dictionary, x: float, y: float, f: int, cp: Dictionary) -> void:
	omini.puppet(x, y, dati["kit"], look, f, "cel", 0.0, 0.0, 0.0, {"cp": cp, "ca": -1.0})


## PWA: cupStar(x,y,c,r). Stellina a quattro punte.
func stella(x: float, y: float, c: String, r: int = 2) -> void:
	p.px(x - r, y, 2 * r + 1, 1, c)
	p.px(x, y - r, 1, 2 * r + 1, c)
	if r > 1:
		for d in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			p.px(x + d[0], y + d[1], 1, 1, c)


# ---------------------------------------------------------------- le esultanze di chi sta dietro

func _applaude(m: Dictionary, t: float) -> Dictionary:
	return {"f": 1 if m["x"] < 0 else -1, "cp": {"view": 0, "h": [[4, 1], [3, 2]] if (int(floorf(t * 7.0 + (int(m["x"]) & 3))) & 1) else [[6, 0], [1, 3]]}}


func _gioia(t: float) -> Dictionary:
	var u: float = (t - LIFT + 0.05) / (DANCE - LIFT + 0.05)
	return {"f": 1, "cp": {"view": 2, "ab": 1, "hop": ri(4.0 * absf(sin(PI * u * 2.0))), "h": [[4, -9], [-4, -9]], "lg": [[-2, 1], [2, 1]]}}


## PWA: CUP_DO.ballo. Il balletto dell'esultanza in campo, a tempo per tutti e lungo due battute.
func _ballo(m: Dictionary, t: float) -> Dictionary:
	if t < LIFT - 0.05:
		return _applaude(m, t)
	if t < DANCE:
		return _gioia(t)
	var a: float = (t - DANCE) / BEAT
	var n: int = int(floorf(a)) % 16
	var w: float = a - floorf(a)
	if n < 4 or (n >= 8 and n < 12):   # passo laterale
		var sd: int = 1 if (n & 1) else -1
		return {"f": 1, "cp": {"view": 2, "ab": 1, "crouch": 1 if w < 0.4 else 0, "h": [[4, -8], [-3, 5]] if sd > 0 else [[3, 5], [-4, -8]], "lg": [[-1, 2], [3, 0]] if sd > 0 else [[-3, 0], [1, 2]]}, "ox": sd * 2}
	if n < 6:   # giro su se stessi
		var u: float = (n - 4 + w) * 2.0
		var q: int = mini(3, int(floorf(u)))
		return {"f": -1 if q == 3 else 1, "cp": {"view": [2, 0, 1, 0][q], "ab": 1, "hop": ri(2.0 * sin(PI * (u - q))), "h": [[3, -7], [-3, -7]]}}
	if n < 14:   # un braccio in alto in diagonale, l'altro in basso
		var sd2: int = -1 if (n & 1) else 1
		return {"f": 1, "cp": {"view": 2, "ab": 1, "h": [[5, -9], [-3, 6]] if sd2 > 0 else [[3, 6], [-5, -9]], "lg": [[-2, 0], [2, 0]]}, "ox": sd2}
	return {"f": 1, "cp": {"view": 2, "ab": 1, "hop": ri(3.0 * sin(PI * w)), "h": [[4, -8], [-4, -8]], "lg": [[-2, 0], [2, 0]]}}


## PWA: CUP_DO.onda. Salti a onda da sinistra a destra; tra un'onda e l'altra salutano la curva.
func _onda(m: Dictionary, t: float) -> Dictionary:
	if t < LIFT - 0.05:
		return _applaude(m, t)
	if t < DANCE:
		return _gioia(t)
	var ph: float = (t - DANCE) / (8.0 * BEAT) - (m["x"] + 60) / 150.0
	var fr: float = ph - floorf(ph)
	if fr < 0.28:
		var u: float = fr / 0.28
		return {"f": 1, "cp": {"view": 2, "ab": 1, "hop": ri(6.0 * sin(PI * u)), "h": [[4, -9], [-4, -9]], "lg": [[-2, 2], [2, 2]]}}
	var k: int = int(floorf(t * 5.0 + m["x"] * 0.13)) & 1
	return {"f": 1, "cp": {"view": 2, "ab": 1, "h": [[5, -8], [-3, 5]] if k else [[3, 5], [-5, -8]]}}


## PWA: CUP_DO.petto. Petto contro petto a coppie, sfalsate; chi resta senza compagno salta a braccia alzate.
func _petto(m: Dictionary, t: float) -> Dictionary:
	if t < LIFT - 0.05:
		return _applaude(m, t)
	var l0: float = t - DANCE + 0.06 - (int(m.get("pi", 0)) % 4) * 2.0 * BEAT
	if not m.get("pair", false) or l0 < 0.0:
		return _gioia(LIFT + fmod(t - LIFT, 2.0 * BEAT))
	var periodo: float = 8.0 * BEAT
	var l: float = fmod(l0, periodo)
	var f: int = 1 if m["side"] < 0 else -1
	if l < 0.12:
		return {"f": f, "cp": {"crouch": 2, "lean": -1, "h": [[-4, 3], [-3, 5]]}}
	if l < 0.52:
		var u: float = (l - 0.12) / 0.4
		var inn: float = u / 0.45 if u < 0.45 else lerpf(1.0, -1.5, (u - 0.45) / 0.55)
		return {"f": f, "cp": {"hop": ri(11.0 * sin(PI * u)), "lean": 1 if u < 0.45 else 0, "h": [[-4, -1], [-3, 0]] if u < 0.45 else [[-4, -8], [-3, -7]], "lg": [[-1, 2], [1, 3]]}, "ox": ri(f * inn * 2.0), "star": u >= 0.45 and u < 0.62}
	if l < 0.64:
		return {"f": f, "cp": {"crouch": 2, "h": [[3, 4], [-2, 5]]}, "ox": -f}
	if l < 1.1:
		return {"f": f, "cp": {"h": [[6, -1], [-2, 5]]}, "ox": -f}   # si indicano
	return {"f": 1, "cp": {"view": 2, "ab": 1, "hop": ri(2.0 * absf(sin(PI * l / BEAT))), "h": [[3, -7], [-3, -7]]}}


func _posa(m: Dictionary, t: float) -> Dictionary:
	match str(festa["back"]):
		"onda":
			return _onda(m, t)
		"petto":
			return _petto(m, t)
	return _ballo(m, t)


# ---------------------------------------------------------------- il capitano

## PWA: cupCap(t). In piedi: coppa al petto, si carica, la alza; poi saltella a tempo e la rilancia quando saltano tutti.
static func capitano_in_piedi(t: float) -> Dictionary:
	var u: float = 0.0
	var crouch: int = 0
	var hop: int = 0
	if t < 0.5:
		pass
	elif t < 0.74:
		crouch = ri(2.0 * morbido((t - 0.5) / 0.14))
	elif t < LIFT:
		var k: float = morbido((t - 0.74) / (LIFT - 0.74))
		u = k
		crouch = ri(2.0 * (1.0 - k))
		hop = ri(3.0 * sin(PI * k))
	else:
		u = 1.0
		hop = ri(2.0 * absf(sin(PI * (t - LIFT) / BEAT)))
		if t >= DANCE:
			var a: float = (t - DANCE) / BEAT
			if int(floorf(a)) % 16 >= 14:
				u = 1.0 - 0.3 * sin(PI * (a - floorf(a)))
				hop += 1
	return {"u": u, "crouch": crouch, "hop": hop, "lg": null}


## PWA: cupCapLift(t). EUCF: sale sulle spalle di due compagni e alza la coppa mentre sale.
static func capitano_in_spalla(t: float) -> Dictionary:
	var u: float = 0.0
	var crouch: int = 0
	var hop: int = 0
	var lg: Variant = null
	if t < 0.5:
		pass
	elif t < 0.74:
		crouch = ri(morbido((t - 0.5) / 0.14))
	else:
		var k: float = morbido((t - 0.74) / (LIFT - 0.74))
		hop = ri(13.0 * k)
		u = morbido((t - 0.84) / (LIFT - 0.74))
		if t >= LIFT + 0.25:
			hop += 1 if sin((t - LIFT) * 11.0) > 0.0 else 0
		if hop > 4:
			lg = [[-3, 2], [3, 2]]
	return {"u": u, "crouch": crouch, "hop": hop, "lg": lg}


## PWA: cupLifter(m,t). Chi porta in spalla (m = verso il capitano).
static func portatore(m: int, t: float) -> Dictionary:
	if t < 0.5:
		return {"f": m, "cp": {"view": 0, "h": [[4, 1], [3, 2]] if (int(floorf(t * 7.0)) & 1) else [[6, 0], [1, 3]]}}
	if t < 0.74:
		return {"f": m, "cp": {"view": 2, "ab": 1, "crouch": 2, "h": [[2, 4], [-2, 4]]}}
	var bo: int = 1 if (t > LIFT + 0.25 and sin((t - LIFT) * 11.0) > 0.0) else 0
	return {"f": m, "cp": {"view": 2, "ab": 1, "hop": bo, "h": [[2, -5], [-4, -9]] if m > 0 else [[4, -9], [-2, -5]]}}


## PWA: cupTrophy. Il trofeo con i nastri nei colori della squadra e un riflesso ogni tanto.
func trofeo(tr: Dictionary, x: float, y: float, t: float) -> void:
	var nastri: Array = dati["rib"]
	for k in (tr["rib"] as Array).size():
		var d: Array = tr["rib"][k]
		for i in 6:
			var sw: int = ri(sin(t * 6.0 + i * 0.7 + k * 1.7) * mini(i, 4) * 0.35)
			var xx: float = x + d[0] + sw - (0 if k else 1)
			var yy: float = y + d[1] + i
			p.px(xx - 1, yy, 4, 1, Pittore.OUT)
			p.px(xx, yy, 1, 1, nastri[0])
			p.px(xx + 1, yy, 1, 1, nastri[1])
	p.spr_draw(x, y, tr["rows"], tr["pal"])
	var ph: float = fmod(t * 0.7, 1.0)
	if ph < 0.16:
		stella(x + tr["shine"][0], y + tr["shine"][1], "#ffffff", 2 if ph < 0.08 else 1)


## PWA: cupBurst(x,y,k). Il lampo a scatti quando la coppa arriva in alto.
func _lampo(x: float, y: float, k: float) -> void:
	var st: int = mini(3, int(floorf(k * 4.0)))
	var r: int = 6 + st * 4
	var c: String = "#ffffff" if st < 2 else "#fff1a8"
	for i in 8:
		var an: float = i * PI / 4.0
		p.pline(x + cos(an) * r, y + sin(an) * r, x + cos(an) * (r + 3), y + sin(an) * (r + 3), c, 1)
	if st < 2:
		p.pring(x, y, r - 2, r - 2, c, 1)


## PWA: cupTeam. La squadra dietro, poi il capitano con la coppa.
func disegna(w: int, t: float) -> void:
	var cx: int = w >> 1
	omini._tick = t
	var stelle: Array = []
	for row in [0, 1]:
		for m in dati["mates"]:
			if m["row"] != row:
				continue
			var posa: Dictionary = _posa(m, t)
			var y: int = MID if row else BACK
			_omino(m["look"], cx + m["x"] + int(posa.get("ox", 0)), y, int(posa["f"]), posa["cp"])
			if posa.get("star", false) and m["side"] < 0:
				stelle.append([cx + m["x"] + 5, y - 25 - int(posa["cp"].get("hop", 0))])
	for s in stelle:
		stella(s[0], s[1], "#ffffff")
	if dati["cap"] == null:
		return
	var C: Dictionary = capitano_in_spalla(t) if festa["lift"] else capitano_in_piedi(t)
	if festa["lift"]:
		var portatori: Array = dati["lifters"]
		for i in portatori.size():
			var posa2: Dictionary = portatore(-1 if i else 1, t)
			_omino(portatori[i], cx + (5 if i else -5), FRONT - 1, int(posa2["f"]), posa2["cp"])
	var tr: Dictionary = TROFEI[festa["tr"]]
	var u: float = C["u"]
	var hx: int = ri(lerpf(tr["spread"], 3.0, u))
	var hy: int = ri(lerpf(tr["chest"], -11.0, u))
	var cp: Dictionary = {"view": 2, "ab": 1, "hop": C["hop"], "crouch": C["crouch"], "h": [[hx, hy], [-hx, hy]]}
	if C["lg"] != null:
		cp["lg"] = C["lg"]
	var capo: Dictionary = dati["cap"]
	_omino(capo, cx, FRONT, 1, cp)
	var sy: int = FRONT - int(C["hop"]) + int(C["crouch"]) - 14
	var by: int = sy + hy + ri(lerpf(tr["hold"], -1.0, u))   # riga piu' bassa del trofeo
	var alto: int = (tr["rows"] as Array).size()
	if u > 0.8:   # alone della coppa in alto
		var r: int = 8 + (1 if sin(t * 5.0) > 0.0 else 0)
		var cy: int = by - ri(alto / 2.0)
		p.pell(cx - 1, cy, r + 3, r + 2, "rgba(255,224,130,.10)")
		p.pell(cx - 1, cy, r, r - 1, "rgba(255,232,150,.14)")
	trofeo(tr, cx - 1, by, t)
	if u < 0.6:   # al petto le mani stringono le anse, davanti al trofeo
		for s2 in [1, -1]:
			var q: int = cx - 1 + s2 * hx
			p.px(q - 1, sy + hy - 1, 4, 4, Pittore.OUT)
			p.px(q, sy + hy, 2, 2, capo["skin"])
	if t >= LIFT and t < LIFT + 0.45:
		_lampo(cx - 1, by - ri(alto / 2.0), (t - LIFT) / 0.45)


## PWA: cupShout. Il grido «Ehi!» ogni due battute: due fumetti, uno per parte.
func grido(w: int, t: float) -> void:
	if t < DANCE or (dati["mates"] as Array).is_empty():
		return
	var a: float = (t - DANCE) / BEAT
	var n: float = fmod(a, 16.0)
	if n < 14.0:
		return
	var giro: int = int(floorf(a / 16.0))
	var l: float = (n - 14.0) * BEAT
	var cx: int = w >> 1
	for sd in [-1, 1]:
		var parte: Array = (dati["mates"] as Array).filter(func(m: Dictionary) -> bool: return m["x"] * sd > 0)
		if parte.is_empty():
			continue
		var m: Dictionary = parte[Pittore.ihash(giro, sd + 40) % parte.size()]
		var y: int = (MID if m["row"] else BACK) - 25
		_fumetto(cx + m["x"], y - ri(3.0 * sin(PI * minf(1.0, l / BEAT))), l, w)


## PWA: cupBubble.
func _fumetto(x: float, y: float, l: float, w_scena: int) -> void:
	var largo: int = (EHI[0] as String).length()
	var w: int = largo + 8
	var h: int = 11
	var bx: int = clampi(ri(x - w / 2.0), 2, w_scena - w - 2)
	var by: int = ri(y - h - 3) - (2 if l < 0.07 else 0)
	var tx: int = clampi(ri(x), bx + 3, bx + w - 4)
	p.pbox(bx - 1, by - 1, w + 2, h + 2, Pittore.OUT)
	p.pbox(bx, by, w, h, "#ffffff")
	p.px(tx - 2, by + h, 5, 1, Pittore.OUT)
	p.px(tx - 1, by + h, 3, 1, "#ffffff")
	p.px(tx - 1, by + h + 1, 3, 1, Pittore.OUT)
	p.px(tx, by + h + 1, 1, 1, "#ffffff")
	p.px(tx, by + h + 2, 1, 1, Pittore.OUT)
	p.spr_draw(bx + 4 + (largo >> 1), by + 7, EHI, {"#": "#1b2a55"})
