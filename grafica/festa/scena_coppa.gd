class_name ScenaCoppa
extends RefCounted
## La festa del titolo, un fotogramma alla volta: stadio di sera con torri faro, tifosi, striscioni, cartelloni, palco, squadra, coriandoli, fotografi.
## Disegno alto ALTO pixel e largo quanto serve alla finestra (LARGO_MIN..LARGO_MAX). PWA: 50-schermate/32-alza-coppa.js (cupDraw e i disegni della scena).
## `dati`: {kind, team, fem, kit, cap, lifters, mates, spon, land, ev}: li prepara chi apre la festa (app/modalita/festa_titolo.gd).

const ALTO: int = 144
const LARGO_MIN: int = 200
const LARGO_MAX: int = 320
const ROOF: int = 24   # tetto, gradoni del pubblico, cartelloni, inizio del prato
const STAND: int = 30
const ROWS: int = 5
const RISE: int = 7
const BRD: int = 69
const BH: int = 11
const GY: int = BRD + BH
const HW: int = 64   # mezza larghezza del palco

var dati: Dictionary
var p: Pittore
var sc: Scena
var pubblico: Pubblico
var cartelloni: Cartelloni
var squadra: SquadraCoppa
var coriandoli: Array = []
var cartelli: Array = []
var _evento: Dictionary = {}


func _init(quali: Dictionary, tela: CanvasItem) -> void:
	dati = quali
	p = Pittore.new(tela)
	var festa: Dictionary = SquadraCoppa.FESTE[dati["kind"]]
	var kit: Dictionary = dati["kit"]
	var maglia: String = kit["shirt"]
	var calzoni: String = "#ffffff" if kit["shorts"] == maglia else kit["shorts"]
	sc = Scena.new()
	sc.p = p
	sc.uni = [kit, Stadio.UNI_BASE[1]]
	sc.v = {"v": "N", "home": null, "tier": 2, "lv": 5, "n": 0, "cap": 0, "fill": 0.94, "my": 0.88, "big": true, "ev": "", "spon": "", "comp": "", "care": -1, "land": dati["land"]}
	sc.lv = 5
	sc.land = dati["land"]
	pubblico = Pubblico.new(sc)
	cartelloni = Cartelloni.new(sc)
	squadra = SquadraCoppa.new(p)
	squadra.festa = festa
	squadra.dati = {"kit": kit, "cap": dati["cap"], "lifters": dati["lifters"], "mates": dati["mates"], "rib": [maglia, calzoni]}
	if festa["back"] == "petto":
		SquadraCoppa.coppie(dati["mates"])
	_evento = {"bg": "#1d2b53", "ink": "#ffd23f", "ac": "#f4f4f4", "ic": "trophy", "t": [Cartelloni.upc(dati["ev"]), "CAMPIONESSE" if dati["fem"] else "CAMPIONI"]}
	var club: Dictionary = cartelloni.b_club(dati["team"], 0)
	club["bg"] = maglia
	var sponsor: Dictionary = cartelloni.b_sponsor(dati["spon"]) if str(dati["spon"]) != "" else Cartelloni.B_UF
	cartelli = [_evento, club, sponsor, _evento, club, Cartelloni.B_SPIRIT]
	match str(dati["kind"]):
		"eu":
			coriandoli = ["#ffd23f", "#2f6fd6", "#ffffff", "#9cc3ff"]
		"us":
			coriandoli = [maglia, "#ffffff", "#ff4b4b", "#3a63d8", "#ffd23f"]
		_:
			coriandoli = [maglia, "#ffd23f", "#ffffff", calzoni]


## La larghezza del disegno segue la forma della finestra: niente bande. PWA: cupFit().
static func larghezza(w: float, h: float) -> int:
	return clampi(int(Js.arrotonda(ALTO * w / h)), LARGO_MIN, LARGO_MAX) if h > 0.0 else 256


static func ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func in_alto(t: float) -> bool:
	return t >= SquadraCoppa.LIFT - 0.05


## PWA: cupDraw(t), nell'ordine in cui si disegna.
func disegna(w: int, t: float) -> void:
	sc.tick = t
	_cielo(w, t)
	_tribuna(w, t)
	_cartelloni(w, t)
	_prato(w)
	_palco(w, t)
	_fasci(w, t)
	squadra.disegna(w, t)
	_coriandoli(w, t)
	squadra.grido(w, t)
	_fotografi(w, t)


static func torri(w: int) -> Array:
	return [ri(w * 0.1), w - 1 - ri(w * 0.1)]


func _cielo(w: int, t: float) -> void:
	var fasce: Array = ["#0b1430", "#0e1836", "#111d3d", "#152245", "#19284e", "#1e2f58"]
	for i in fasce.size():
		p.px(0, i * 4, w, 4, fasce[i])
	for i in 30:   # stelle
		var h: int = Pittore.ihash(i, 77)
		var x: int = h % w
		var y: int = 1 + ((h >> 9) % 20)
		if ((h >> 4) & 3) == 0 and sin(t * 3.0 + i) > 0.5:
			continue
		p.px(x, y, 1, 1, "#8ea3cc" if (h >> 13) % 3 else "#ffffff")
	if squadra.festa["fire"]:
		_fuochi(w, t)
	for x in torri(w):   # torri faro dietro il tetto
		p.px(x - 1, 9, 3, ROOF - 9, "#2c3446")
		p.px(x - 1, 9, 1, ROOF - 9, "#58637c")
		var y: int = 12
		while y < ROOF:
			p.px(x - 2, y, 5, 1, "#3c4559")
			y += 4
		p.px(x - 12, -1, 25, 13, "rgba(255,240,190,.07)")
		p.px(x - 10, 0, 21, 11, "rgba(255,240,190,.09)")
		p.px(x - 8, 1, 17, 8, Pittore.OUT)
		p.px(x - 7, 2, 15, 6, "#2a3244")
		for r in 2:
			for k in 4:
				p.px(x - 6 + k * 4, 3 + r * 3, 3, 2, "#fff6d4")


## PWA: cupFireworks (Nationals).
func _fuochi(w: int, t: float) -> void:
	var periodo: float = 0.55
	var a0: float = t - SquadraCoppa.LIFT + 0.3
	if a0 < 0.0:
		return
	var colori: Array = ["#ff4b4b", "#ffffff", "#5b8cff", "#ffd23f", dati["kit"]["shirt"]]
	var ultimo: int = int(floorf(a0 / periodo))
	for k in range(maxi(0, ultimo - 3), ultimo + 1):
		var a: float = a0 - k * periodo
		if a < 0.0 or a > 1.35:
			continue
		var h: int = Pittore.ihash(k, 911)
		var sd: int = 1 if (k & 1) else -1
		var x: int = ri(w / 2.0 + sd * (w * 0.22 + (h % ri(w * 0.2))))
		var y: int = 7 + ((h >> 8) % 9)
		var c: String = colori[(h >> 12) % colori.size()]
		if a < 0.25:
			p.px(x, ri(ROOF - (ROOF - y) * a / 0.25), 1, 2, "#fff3c4")
			continue
		var b: float = a - 0.25
		var r: float = 2.0 + 11.0 * (1.0 - pow(1.0 - minf(1.0, b / 0.55), 2.0))
		for i in 16:
			var an: float = i / 16.0 * 6.283 + (h & 7) * 0.3
			var dx: int = ri(cos(an) * r)
			var dy: int = ri(sin(an) * r * 0.8 + b * b * 9.0)
			p.px(x + dx, y + dy, 1, 1, "#ffffff" if b < 0.1 else (Pittore.c_shade(c, -0.45) if b > 0.8 else c))
			if b < 0.5:
				p.px(x + ri(dx * 0.7), y + ri(dy * 0.7), 1, 1, Pittore.c_shade(c, -0.25))


## PWA: cupStand (tribuna, striscioni, parapetto).
func _tribuna(w: int, t: float) -> void:
	var lit: bool = in_alto(t)
	var c: int = w >> 1
	var corridoi: Array = [c - 44, c + 44, c - 108, c + 108]
	var maglia: String = dati["kit"]["shirt"]
	p.px(-1, ROOF, w + 2, STAND - ROOF, Pittore.OUT)
	p.px(-1, ROOF + 1, w + 2, 3, Pittore.c_shade(maglia, -0.5))
	p.px(-1, ROOF + 1, w + 2, 1, "#56627c")
	var x: int = -(ri(t * 30.0) % 8)
	while x < w:
		p.px(x, ROOF + 3, 3, 1, "#ffd23f" if lit else "#7f93bb")
		x += 8
	for r in ROWS:
		var y0: int = STAND + r * RISE
		var base: String = "#4b546b" if r % 2 else "#444d63"
		var col: String = Pittore.c_shade(base, -0.25) if r < 2 else base
		p.px(-1, y0, w + 2, RISE, col)
		p.px(-1, y0 + RISE - 1, w + 2, 1, Pittore.c_shade(col, 0.3))
	for ax in corridoi:
		p.px(ax - 4, STAND, 9, ROWS * RISE, "#59627a")
		var y: int = STAND + 3
		while y < STAND + ROWS * RISE:
			p.px(ax - 4, y, 9, 1, "#6e778e")
			y += 4
		p.px(ax - 4, STAND, 1, ROWS * RISE, "#3a4256")
	var striscioni: Dictionary = _striscioni(w)
	for r in ROWS:
		var yb: int = STAND + (r + 1) * RISE - 1
		var posto: int = (5 if r % 2 else 0) + 3
		while posto < w:
			if not corridoi.any(func(a: int) -> bool: return absi(posto - a) < 7):
				var h: int = Pittore.ihash(posto, r * 97 + 13)
				if (h % 1000) / 1000.0 >= float(sc.v["fill"]):
					p.px(posto - 2, yb - 3, 5, 3, Pittore.OUT)
					p.px(posto - 1, yb - 2, 3, 2, Pittore.c_shade(maglia, -0.35))
				else:
					var tm: int = pubblico.fan_team(clampf(float(posto) / w, 0.0, 1.0) * Campo.FIELD_L, h)
					var mio: bool = tm == 0 or (tm < 0 and h % 3 == 0)
					var hop: int = 0
					if lit and mio and sin(t * (9 + h % 5) + h) > 0.1:
						hop = 2
					elif not lit and mio and sin(t * 4.0 + h) > 0.93:
						hop = 1
					pubblico.fan_figure(posto, yb - hop, h, tm, false, {"dark": -0.42 if r < 2 else (-0.26 if r < 4 else -0.12), "far": r < 3, "arms": hop != 0 and lit})
					if lit and Pittore.ihash(h, int(floorf(t * 10.0))) % 53 == 0:   # flash delle macchine fotografiche
						p.px(posto - 1, yb - hop - 7, 3, 2, "#ffffff")
					if r == striscioni["row"] and h % 3 == 0 and (striscioni["at"] as Array).any(func(b: Dictionary) -> bool: return posto >= b["x"] - 2 and posto < b["x"] + b["w"] + 2):
						p.px(posto - 2, striscioni["y"] - 2, 1, 2, Pubblico.FAN_S[h % 4])
						p.px(posto + 2, striscioni["y"] - 2, 1, 2, Pubblico.FAN_S[h % 4])
			posto += 9
		if r == striscioni["row"]:
			_disegna_striscioni(striscioni, t)
	p.px(-1, BRD - 4, w + 2, 4, Pittore.OUT)   # parapetto con la striscia di LED
	p.px(-1, BRD - 3, w + 2, 1, "#5c6780")
	var led: int = (ri(t * 18.0) % 5) - 5
	while led < w:
		p.px(led, BRD - 2, 2, 1, squadra.festa["trim"] if lit else "#56688f")
		led += 5


## PWA: cupBanners. «GRAZIE RAGAZZI!» e la sigla della squadra tra due stelle.
func _striscioni(w: int) -> Dictionary:
	var row: int = ROWS - 1
	var y: int = STAND + (row + 1) * RISE - 7
	var a: String = "GRAZIE RAGAZZE!" if dati["fem"] else "GRAZIE RAGAZZI!"
	var b: String = "* " + Cartelloni.upc(IdentitaClub.sigla(dati["team"])) + " *"
	var wa: int = Pittore.ptw(a, "t") + 10
	var wb: int = Pittore.ptw(b, "t") + 10
	return {"row": row, "y": y, "at": [{"x": ri(w * 0.27 - wa / 2.0), "w": wa, "txt": a, "bg": dati["kit"]["shirt"], "ink": "#ffffff"}, {"x": ri(w * 0.76 - wb / 2.0), "w": wb, "txt": b, "bg": "#f4f4f4", "ink": dati["kit"]["shirt"]}]}


func _disegna_striscioni(striscioni: Dictionary, t: float) -> void:
	for b in striscioni["at"]:
		var y: int = int(striscioni["y"]) + (1 if sin(t * 2.2 + b["x"]) > 0.6 else 0)
		p.px(b["x"] - 1, y - 1, b["w"] + 2, 10, Pittore.OUT)
		p.px(b["x"], y, b["w"], 8, b["bg"])
		p.px(b["x"], y, b["w"], 1, Pittore.c_shade(b["bg"], 0.25))
		p.px(b["x"], y + 7, b["w"], 1, Pittore.c_shade(b["bg"], -0.25))
		p.ptext(b["txt"], b["x"] + 5, y + 1, {"f": "t", "c": b["ink"], "a": "l", "o": false})


## PWA: cupBoards. I LED cambiano ogni 1,6 s; quando la coppa arriva in alto lampeggiano.
func _cartelloni(w: int, t: float) -> void:
	var bw: int = 64
	var cx: int = w >> 1
	var passo: int = int(floorf(t / 1.6))
	var lampo: bool = t >= SquadraCoppa.LIFT and t < SquadraCoppa.LIFT + 1.2
	p.px(-1, BRD, w + 2, BH, Pittore.OUT)
	for k in range(-3, 4):
		var x: int = cx - bw / 2 + k * bw
		if x > w or x + bw < 0:
			continue
		var it: Dictionary = cartelli[posmod(k + passo, cartelli.size())]
		if lampo:
			it = _evento
			if int(floorf(t * 7.0)) & 1:
				it = _evento.duplicate()
				it.merge({"bg": "#ffd23f", "ink": "#1d2b53", "ac": "#1d2b53"}, true)
		cartelloni.cartellone_primo_piano(x, BRD, bw - 1, BH, it)


func _prato(w: int) -> void:
	p.px(-1, GY, w + 2, ALTO - GY, "#3f8a3c")
	var x: int = -((w >> 1) % 24) - 12
	while x < w:
		p.px(x, GY, 12, ALTO - GY, "#397e37")
		x += 24
	for i in 70:
		var h: int = Pittore.ihash(i, 303)
		p.px(h % w, GY + 2 + ((h >> 10) % (ALTO - GY - 2)), 1, 1, "#4f9a4a")
	p.px(-1, GY, w + 2, 1, Pittore.OUT)


func _gradino(x0: int, w: int, y0: int, y1: int, fronte: String) -> void:
	p.px(x0 - 1, y0 - 1, w + 2, y1 - y0 + 2, Pittore.OUT)
	p.px(x0, y0, w, 5, "#2b3c6b")
	p.px(x0, y0, w, 1, "#3d5288")
	p.px(x0, y0 + 5, w, 1, squadra.festa["trim"])
	p.px(x0, y0 + 6, w, y1 - y0 - 6, fronte)


## PWA: cupStage. Tappeto, due gradini, stelle e stemmi sul fronte, coriandoli caduti, ombre.
func _palco(w: int, t: float) -> void:
	var cx: int = w >> 1
	var trim: String = squadra.festa["trim"]
	var top0: int = SquadraCoppa.BACK - 4
	var top1: int = SquadraCoppa.MID - 4
	var bot: int = SquadraCoppa.FRONT - 8
	var lit: bool = in_alto(t)
	for y in range(bot, ALTO):
		var mezzo: int = ri(11.0 + (y - bot) * 0.45)
		p.px(cx - mezzo - 1, y, 2 * mezzo + 2, 1, Pittore.OUT)
		p.px(cx - mezzo, y, 2 * mezzo, 1, squadra.festa["carpet"])
		p.px(cx - mezzo + 1, y, 1, 1, trim)
		p.px(cx + mezzo - 2, y, 1, 1, trim)
	_gradino(cx - HW + 8, 2 * (HW - 8), top0, top1 - 1, "#17213d")
	var x: int = cx - HW + 12
	while x < cx + HW - 10:
		p.px(x, top0 + 8, 1, 1, "#ffffff" if (lit and ((x >> 1) + int(floorf(t * 8.0))) % 4 == 0) else "#4a5f95")
		x += 6
	_gradino(cx - HW, 2 * HW, top1, bot, "#111933")
	var s: int = cx - HW + 6
	var i: int = 0
	while s < cx + HW - 4:
		if not (absi(s - cx) < 12 or absi(absi(s - cx) - 40) < 7):
			var on: bool = lit and (i + int(floorf(t * 6.0))) % 5 < 2
			squadra.stella(s, top1 + 10, trim if on else Pittore.c_shade(trim, -0.55), 1)
		s += 8
		i += 1
	for sd in [-1, 1]:
		p.stemma(cx + sd * 40, top1 + 10, 7, dati["team"], 1.0)
	if t > SquadraCoppa.LIFT + 0.8:   # coriandoli caduti: sempre di piu'
		var n: int = mini(110, int(floorf((t - SquadraCoppa.LIFT - 0.8) * 16.0)))
		for k in n:
			var h: int = Pittore.ihash(k, 707)
			p.px(h % w, GY + 3 + ((h >> 9) % (ALTO - GY - 3)), 2 if ((h >> 5) & 1) else 1, 1, coriandoli[k % coriandoli.size()])
	for m in dati["mates"]:
		p.pell(cx + m["x"], (SquadraCoppa.MID if m["row"] else SquadraCoppa.BACK) + 1, 4, 1, "rgba(5,10,25,.45)")
	p.pell(cx, SquadraCoppa.FRONT + 1, 9 if squadra.festa["lift"] else 5, 1, "rgba(5,10,25,.45)")


## PWA: cupBeams. Due fasci di luce dalle torri faro sulla squadra.
func _fasci(w: int, t: float) -> void:
	if not in_alto(t):
		return
	var cx: int = w >> 1
	var x_torri: Array = torri(w)
	for i in x_torri.size():
		var x0: int = x_torri[i]
		var tx: float = cx + (1 if i else -1) * (10.0 + 12.0 * sin(t * 0.9 + i * 2))
		var y1: int = SquadraCoppa.FRONT + 2
		for y in range(8, y1):
			var k: float = float(y - 8) / (y1 - 8)
			var c: int = ri(lerpf(x0, tx, k))
			var mezzo: int = ri(1.0 + k * 16.0)
			p.px(c - mezzo, y, 2 * mezzo + 1, 1, "rgba(255,244,214,.045)")


func _pezzo(x: int, y: int, i: int, a: float) -> void:
	var s: int = int(floorf(a * 9.0 + i)) % 3
	p.px(x, y, 2 if s == 0 else 1, 2 if s == 1 else 1, coriandoli[i % coriandoli.size()])


## PWA: cupConfetti. Due cannoni, le stelle filanti e poi una pioggia che non finisce.
func _coriandoli(w: int, t: float) -> void:
	var a0: float = t - SquadraCoppa.LIFT
	var cx: int = w >> 1
	if a0 < 0.0:
		return
	var y0: float = SquadraCoppa.MID - 3
	var g: float = 230.0
	for i in 84:
		var h: int = Pittore.ihash(i, 501)
		var sd: int = 1 if (i & 1) else -1
		var a: float = a0 - ((h >> 3) % 10) * 0.02
		if a < 0.0:
			continue
		var v0: float = 105 + (h % 55)
		var vx: float = -sd * (6 + ((h >> 7) % 34))
		var vf: float = 11 + ((h >> 12) % 9)
		var ta: float = (v0 + vf) / g
		var x0: float = cx + sd * (HW - 2)
		var x: float = x0 + vx * a if a < ta else x0 + vx * ta + 3.0 * sin((a - ta) * 3.0 + i)
		var y: float = y0 - v0 * a + g * a * a / 2.0 if a < ta else y0 - v0 * ta + g * ta * ta / 2.0 + vf * (a - ta)
		if y > ALTO + 2:
			continue
		_pezzo(ri(x), ri(y), i, a)
	for i in 10:   # stelle filanti
		var h: int = Pittore.ihash(i, 555)
		var sd: int = 1 if (i & 1) else -1
		var a: float = a0 - 0.05 * (i >> 1)
		if a < 0.0:
			continue
		var v0: float = 120 + (h % 40)
		var vx: float = -sd * (10 + ((h >> 6) % 30))
		var vf: float = 8 + ((h >> 11) % 5)
		var ta: float = (v0 + vf) / g
		var x0: float = cx + sd * (HW - 2)
		var hx: float = x0 + vx * a if a < ta else x0 + vx * ta + 4.0 * sin((a - ta) * 2.0 + i)
		var hy: float = y0 - v0 * a + g * a * a / 2.0 if a < ta else y0 - v0 * ta + g * ta * ta / 2.0 + vf * (a - ta)
		if hy - 12.0 > ALTO:
			continue
		var colore: String = dati["kit"]["shirt"] if i % 2 else "#ffd23f"
		for j in 10:
			p.px(ri(hx + 2.0 * sin(j * 0.45 + a * 4.0 + i)), ri(hy - j * (0.6 if a < ta else 1.0)), 1, 1, Pittore.c_shade(colore, -0.3) if j % 4 == 3 else colore)
	for i in ri(w * 0.22):
		var h: int = Pittore.ihash(i, 621)
		var s: float = 0.6 + ((h % 1000) / 1000.0) * 3.6
		var periodo: float = 3.6 + ((h >> 10) % 10) * 0.12
		var vf: float = 26 + ((h >> 14) % 12)
		if a0 < s:
			continue
		var a: float = fmod(a0 - s, periodo)
		var x: float = (h >> 4) % w + 4.0 * sin(a * 2.4 + i)
		var y: float = -4.0 + a * vf * 1.6
		if y > ALTO:
			continue
		_pezzo(ri(x), ri(y), i, a)


## PWA: cupPhoto. I fotografi in primo piano, di spalle, con il flash (a sinistra: a destra c'e' «Continua»).
func _fotografi(w: int, t: float) -> void:
	var divisa: Dictionary = {"shirt": "#262d3d", "shorts": "#1b2030", "socks": "#1b2030", "shoe": "#111522", "pat": "", "shirtB": ""}
	var foto: Array = [[17, 1, {"hair": "#6b4a2b", "skin": "#f0c9a4", "style": 1}], [ri(w * 0.3), -1, {"hair": "#1f1712", "skin": "#a56e45", "style": 0, "band": "#c23b3b"}]]
	for i in foto.size():
		var x: int = foto[i][0]
		var y: int = ALTO + 9 + i * 3
		var top: int = y - 20
		p.px(x - 6, top + 1, 13, 6, Pittore.OUT)
		p.px(x - 5, top + 2, 11, 4, "#1c2029")
		p.px(x - 5, top + 2, 11, 1, "#3a4152")
		var aspetto: Dictionary = DisegnoOmini.DEF_LOOK.duplicate()
		aspetto.merge(foto[i][2], true)
		squadra.omini.puppet(x, y, divisa, aspetto, foto[i][1], "cel", 0.0, 0.0, 0.0, {"cp": {"view": 1, "h": [[5, -5], [-5, -5]]}, "ca": -1.0})
		p.px(x - 2, top - 4, 5, 4, Pittore.OUT)
		p.px(x - 1, top - 3, 3, 2, "#d8dde6")
		var ph: float = fmod(t + i * 0.37, 0.9 if in_alto(t) else 2.1)
		if ph < 0.09:
			squadra.stella(x, top - 3, "#ffffff", 3)
			p.px(x - 6, top - 9, 13, 13, "rgba(255,255,255,.12)")
