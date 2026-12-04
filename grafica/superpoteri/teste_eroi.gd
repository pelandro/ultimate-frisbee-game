class_name TesteEroi
extends RefCounted
## Testa, collo, coda o tentacoli dell'eroe trasformato, con gli stessi pixel degli omini. PWA: HERO_DRAW (20-ui/20-superpoteri.js).
## `r` aggiunge un rettangolo alla sagoma (x, y, larghezza, altezza, colore); `o` ha le misure di puppet: x, by, sy, T, hx0, f, view, lean, skin, skin2, t.

const OUT: String = Pittore.OUT


static func disegna(eroe: String, r: Callable, o: Dictionary) -> bool:
	match eroe:
		"chimera":
			_lupo(r, o)
			for i in [0, 1]:
				var x: int = int(o["x"]) + (-1 if i == 0 else 1) * 5
				r.call(x, int(o["sy"]) + 1, 2, 4, "#a568b1")
				r.call(x - i, int(o["sy"]) + 5, 3, 1, "#e29cde")
		"lupo":
			_lupo(r, o)
		"giraffa":
			_giraffa(r, o)
		"polpo":
			_polpo(r, o)
		"ghiaccio":
			_ghiaccio(r, o)
		"mietitore":
			_mietitore(r, o)
		"vento":
			_vento(r, o)
		"tempo":
			_tempo(r, o)
		"tele":
			_tele(r, o)
		_:
			return false   # il clone ha la sua testa di sempre
	return true


## Testa di lato (un occhio davanti) o di fronte (due occhi): le righe comuni a diversi eroi.
static func _occhi(r: Callable, hx0: int, y: int, f: int, view: int) -> void:
	if view == 0:
		r.call(hx0 + 4 if f > 0 else hx0 + 1, y, 1, 1, OUT)
	elif view == 2:
		r.call(hx0 + 1, y, 1, 1, OUT)
		r.call(hx0 + 4, y, 1, 1, OUT)


static func _lupo(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var x: int = o["x"]
	var c: String = o["skin"]
	var d: String = o["skin2"]
	var dk: String = "#1c1612"
	var ey: String = "#ff3b2f"
	var wh: String = "#f4f4f4"
	for s in [-1, 1]:   # pelo irto sulle spalle
		for k in 3:
			r.call(x - 1 + o["lean"] + s * (4 + k), o["sy"] - 1 - (2 if k == 1 else 1), 1, 2 + (1 if k == 1 else 0), d)
	r.call(hx0 - 1, t - 1, 8, 7, c)
	r.call(hx0 - 2, t + 1, 10, 4, c)
	r.call(hx0, t + 5, 6, 2, c)
	r.call(hx0 - 1, t - 4, 2, 3, d)   # orecchie alte
	r.call(hx0, t - 5, 1, 1, d)
	r.call(hx0 + 5, t - 4, 2, 3, d)
	r.call(hx0 + 6, t - 5, 1, 1, d)
	if view == 1:   # di schiena: solo pelo
		r.call(hx0 - 1, t, 8, 4, d)
		r.call(hx0 + 1, t + 4, 4, 1, d)
	elif view == 0:   # muso con le fauci aperte, naso, zanne, occhio rosso e sopracciglio
		var sx: int = hx0 + 7 if f > 0 else hx0 - 5
		r.call(sx, t + 2, 5, 2, c)
		r.call(sx, t + 5, 5, 1, c)
		r.call(sx, t + 4, 5, 1, dk)
		r.call(sx + 4 if f > 0 else sx, t + 2, 1, 1, dk)
		r.call(sx + 1 if f > 0 else sx + 3, t + 4, 1, 1, wh)
		r.call(sx + 3 if f > 0 else sx + 1, t + 4, 1, 1, wh)
		r.call(hx0 + 4 if f > 0 else hx0 + 1, t + 1, 2, 1, ey)
		r.call(hx0 + 3 if f > 0 else hx0 + 2, t, 2, 1, dk)
	else:
		r.call(hx0 + 1, t + 4, 4, 2, c)
		r.call(hx0 + 1, t + 5, 4, 1, dk)
		r.call(hx0 + 1, t + 5, 1, 1, wh)
		r.call(hx0 + 4, t + 5, 1, 1, wh)
		r.call(hx0, t + 1, 2, 1, ey)
		r.call(hx0 + 4, t + 1, 2, 1, ey)
		r.call(hx0 + 2, t + 3, 2, 1, dk)
	var tx: int = x - 7 if f > 0 else x + 5   # coda folta
	var s2: int = -1 if f > 0 else 1
	var by: int = o["by"]
	r.call(tx, by - 10, 3, 2, d)
	r.call(tx + s2, by - 9, 3, 3, d)
	r.call(tx + 2 * s2, by - 7, 3, 2, c)
	r.call(tx + 3 * s2, by - 6, 2, 2, d)


static func _giraffa(r: Callable, o: Dictionary) -> void:
	var f: int = o["f"]
	var view: int = o["view"]
	var c: String = o["skin"]
	var sp: String = "#9a5a1e"
	var nx: int = o["x"] - 1 + o["lean"] + (f if view == 0 else 0)
	var top: int = o["sy"] - 14
	r.call(nx, top, 2, 15, c)   # collo lungo a macchie
	r.call(nx, top + 3, 1, 2, sp)
	r.call(nx + 1, top + 8, 1, 2, sp)
	r.call(nx, top + 12, 1, 1, sp)
	if view == 0:
		var hx: int = nx - 1 if f > 0 else nx - 3
		r.call(hx, top - 3, 6, 3, c)
		r.call(hx + 4 if f > 0 else hx, top - 2, 2, 2, "#c98a3a")
		r.call(nx + 2 if f > 0 else nx - 1, top - 3, 1, 1, OUT)
		r.call(nx if f > 0 else nx + 1, top - 5, 1, 2, sp)
		r.call(nx + 2 if f > 0 else nx - 1, top - 5, 1, 2, sp)
	else:
		r.call(nx - 1, top - 3, 4, 3, c)
		r.call(nx - 1, top - 5, 1, 2, sp)
		r.call(nx + 2, top - 5, 1, 2, sp)
		if view == 2:
			r.call(nx - 1, top - 2, 1, 1, OUT)
			r.call(nx + 2, top - 2, 1, 1, OUT)
			r.call(nx, top - 1, 2, 1, "#c98a3a")


static func _polpo(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t_: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var c: String = o["skin"]
	var d: String = o["skin2"]
	var t: float = o["t"]
	r.call(hx0 + 1, t_ - 3, 4, 1, c)   # testa a bulbo con macchie
	r.call(hx0, t_ - 2, 6, 7, c)
	r.call(hx0 - 1, t_, 8, 4, c)
	r.call(hx0 + 1, t_ - 1, 1, 1, d)
	r.call(hx0 + 4, t_, 1, 1, d)
	r.call(hx0 + 2, t_ + 3, 1, 1, d)
	if view == 0:
		r.call(hx0 + 3 if f > 0 else hx0 + 1, t_ + 1, 2, 2, "#ffffff")
		r.call(hx0 + 4 if f > 0 else hx0 + 1, t_ + 2, 1, 1, OUT)
	elif view == 2:
		r.call(hx0, t_ + 1, 2, 2, "#ffffff")
		r.call(hx0 + 4, t_ + 1, 2, 2, "#ffffff")
		r.call(hx0 + 1, t_ + 2, 1, 1, OUT)
		r.call(hx0 + 4, t_ + 2, 1, 1, OUT)
	for i in 4:   # quattro tentacoli che ondeggiano
		var s: int = -1 if i < 2 else 1
		var y0: int = o["sy"] + 2 + (i % 2) * 3
		var x0: int = o["x"] - 1 + o["lean"] + s * 3
		for k in range(1, 7):
			r.call(int(Js.arrotonda(x0 + s * k * 1.6)), int(Js.arrotonda(y0 + sin(t * 7.0 + k * 0.9 + i * 1.7) * 1.4 + k * 0.35)), 2, 2, d if k >= 5 else c)


static func _ghiaccio(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var c: String = o["skin"]
	var hb: String = "#3d7fd6"
	var ic: String = "#bff0ff"
	var wh: String = "#f4f8ff"
	r.call(hx0 + 1, t, 4, 1, c)
	r.call(hx0, t + 1, 6, 4, c)
	r.call(hx0 + 1, t + 5, 4, 1, c)
	_occhi(r, hx0, t + 2, f, view)
	if view == 0:   # la barba
		r.call(hx0 + 2 if f > 0 else hx0, t + 3, 4, 3, wh)
		r.call(hx0 + 3 if f > 0 else hx0 + 1, t + 6, 2, 2, wh)
	elif view == 2:
		r.call(hx0 + 1, t + 3, 4, 3, wh)
		r.call(hx0 + 2, t + 6, 2, 3, wh)
	r.call(hx0 - 2, t - 1, 10, 2, hb)   # cappello a punta con le stelline
	r.call(hx0, t - 3, 6, 2, hb)
	r.call(hx0 + 1, t - 5, 4, 2, hb)
	r.call(hx0 + 2, t - 7, 2, 2, hb)
	r.call(hx0 + 1 if f > 0 else hx0 + 3, t - 8, 2, 1, hb)
	r.call(hx0 + 1, t - 3, 1, 1, ic)
	r.call(hx0 + 4, t - 4, 1, 1, ic)
	r.call(hx0 + 2, t - 6, 1, 1, ic)
	var sx: int = o["x"] + f * 6 + o["lean"]   # bastone e cristallo
	r.call(sx, t - 2, 1, o["by"] - t + 1, "#8a6a4a")
	r.call(sx - 1, t - 6, 3, 4, "#7fd0ff")
	r.call(sx, t - 7, 1, 1, wh)
	r.call(sx, t - 5, 1, 1, wh)


static func _mietitore(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var x: int = o["x"]
	var sy: int = o["sy"]
	var lean: int = o["lean"]
	var hd: String = "#1e1629"
	var hd2: String = "#3a2c4f"
	var bn: String = "#e9e4d2"
	var ey: String = "#c45cff"
	var bl: String = "#c9d1db"
	var so: String = "#120c18"
	var sx: int = x - f * 5 + lean
	r.call(sx, t - 7, 1, o["by"] - t + 6, "#6b4a2e")   # il manico della falce, dietro la schiena
	for p in [[0, 0], [1, -1], [2, -1], [3, -1], [4, -1], [5, 0], [6, 0], [7, 1], [8, 2], [9, 3]]:
		r.call(sx + f * p[0], t - 7 + p[1], 1, 2 if p[0] < 7 else 1, bl)
	for i in range(2, 6):
		r.call(sx + f * i, t - 8 + (1 if i > 4 else 0), 1, 1, "#ffffff")
	r.call(x - 4 + lean, sy, 2, 4, hd)   # il mantello sulle spalle
	r.call(x + 2 + lean, sy, 2, 4, hd)
	r.call(hx0, t - 3, 6, 1, hd)   # il cappuccio
	r.call(hx0 - 1, t - 2, 8, 2, hd)
	r.call(hx0 - 2, t, 10, 6, hd)
	r.call(hx0 - 1, t + 6, 8, 1, hd)
	if view == 1:
		r.call(hx0 + 1, t - 1, 4, 4, hd2)
		return
	var fx: int = (hx0 + 2 if f > 0 else hx0) if view == 0 else hx0 + 1
	r.call(fx, t, 4, 5, bn)   # il teschio
	if view == 0:
		var ex: int = fx + 2 if f > 0 else fx + 1
		r.call(ex, t + 1, 1, 2, so)
		r.call(ex, t + 1, 1, 1, ey)
	else:
		r.call(fx, t + 1, 1, 2, so)
		r.call(fx + 3, t + 1, 1, 2, so)
		r.call(fx, t + 1, 1, 1, ey)
		r.call(fx + 3, t + 1, 1, 1, ey)
	r.call(fx + 1, t + 3, 2, 1, so)
	r.call(fx + 1, t + 4, 1, 1, so)


static func _vento(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t_: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var x: int = o["x"]
	var sy: int = o["sy"]
	var c: String = o["skin"]
	var hr: String = "#eef8ff"
	var cp: String = "#2fb5a5"
	var cd: String = "#1f7f74"
	var t: float = o["t"]
	for k in 8:   # il mantello che sventola
		var w: int = int(Js.arrotonda(sin(t * 12.0 - k * 0.9) * 1.2))
		r.call(x - 1 + o["lean"] - f * (3 + k), sy + int(Js.arrotonda(k * 0.35)) + w, 1, maxi(2, 7 - int(Js.arrotonda(k * 0.6))), cd if k % 3 == 2 else cp)
	r.call(hx0 + 1, t_, 4, 1, c)
	r.call(hx0, t_ + 1, 6, 4, c)
	r.call(hx0 + 1, t_ + 5, 4, 1, c)
	r.call(hx0, t_ - 1, 6, 2, hr)
	if view != 2:
		r.call(hx0 if f > 0 else hx0 + 4, t_ + 1, 2, 2, hr)
	for k in range(1, 6):   # i capelli al vento
		var w2: int = int(Js.arrotonda(sin(t * 14.0 - k) * 0.8))
		r.call((hx0 if f > 0 else hx0 + 5) - f * k, t_ + k % 2 + w2, 1, 2, hr)
	_occhi(r, hx0, t_ + 2, f, view)
	for i in 3:   # piccoli vortici che gli girano intorno
		var a: float = t * 5.0 + i * 2.1
		var px0: int = int(Js.arrotonda(x + cos(a) * 10.0))
		var py0: int = int(Js.arrotonda(sy + 2 + sin(a) * 5.0))
		r.call(px0, py0, 2, 1, "#dff6ff")
		r.call(px0 + (2 if sin(a) > 0.0 else -1), py0 - 1, 1, 1, "#dff6ff")


static func _tempo(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t_: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var c: String = o["skin"]
	var wh: String = "#f2f2f2"
	var au: String = "#ffd23f"
	var ad: String = "#b8860b"
	var t: float = o["t"]
	var cx: int = hx0 + 3
	var cy: int = t_ + 2
	for i in 12:   # il quadrante: dodici tacche
		var a: float = i / 12.0 * PI * 2.0
		r.call(int(Js.arrotonda(cx + cos(a) * 7.0)), int(Js.arrotonda(cy + sin(a) * 6.0)), 1, 1, ad if i % 3 != 0 else au)
	for lancetta in [[6, t * 1.2], [4, t * 0.15]]:
		for k in range(1, lancetta[0] + 1):
			var v: float = lancetta[1] - PI / 2.0
			r.call(int(Js.arrotonda(cx + cos(v) * k)), int(Js.arrotonda(cy + sin(v) * k * 0.9)), 1, 1, au)
	r.call(hx0 + 1, t_, 4, 1, c)
	r.call(hx0, t_ + 1, 6, 4, c)
	r.call(hx0 + 1, t_ + 5, 4, 1, c)
	r.call(hx0, t_ - 1, 6, 2, wh)
	if view == 0:
		r.call(hx0 if f > 0 else hx0 + 4, t_ + 1, 2, 2, wh)
		r.call(hx0 + 4 if f > 0 else hx0 + 1, t_ + 2, 1, 1, OUT)
		r.call(hx0 + 2 if f > 0 else hx0, t_ + 4, 4, 3, wh)
		r.call(hx0 + 3 if f > 0 else hx0 + 1, t_ + 7, 2, 1, wh)
	elif view == 2:
		r.call(hx0 + 1, t_ + 2, 1, 1, OUT)
		r.call(hx0 + 4, t_ + 2, 1, 1, OUT)
		r.call(hx0 + 1, t_ + 4, 4, 3, wh)
		r.call(hx0 + 2, t_ + 7, 2, 1, wh)
	var gx: int = o["x"] + f * 5 + o["lean"]   # la clessidra
	var gy: int = o["sy"] + 1
	r.call(gx - 1, gy, 3, 1, ad)
	r.call(gx, gy + 1, 1, 1, "#bfe6ff")
	r.call(gx - 1, gy + 1, 1, 1, "#bfe6ff")
	r.call(gx + 1, gy + 1, 1, 1, "#bfe6ff")
	r.call(gx, gy + 2, 1, 1, au)
	r.call(gx - 1, gy + 3, 3, 1, au)
	r.call(gx - 1, gy + 4, 3, 1, ad)


static func _tele(r: Callable, o: Dictionary) -> void:
	var hx0: int = o["hx0"]
	var t: int = o["T"]
	var f: int = o["f"]
	var view: int = o["view"]
	var c: String = o["skin"]
	var pk: String = "#f29ac0"
	var pd: String = "#c8608f"
	r.call(hx0 + 1, t + 2, 4, 4, c)   # il viso, piccolo sotto il cervello
	r.call(hx0, t + 3, 6, 2, c)
	_occhi(r, hx0, t + 3, f, view)
	r.call(hx0 - 2, t - 5, 10, 7, pk)   # il cervello
	r.call(hx0 - 3, t - 3, 12, 4, pk)
	r.call(hx0 - 1, t - 6, 8, 1, pk)
	for p in [[2, -5, 1, 6], [-1, -3, 2, 1], [4, -4, 2, 1], [5, -2, 2, 1], [-2, -1, 2, 1], [7, -3, 1, 2]]:   # le pieghe
		r.call(hx0 + p[0], t + p[1], p[2], p[3], pd)


const TINTE_COSTUMI: Dictionary = {"alieno": "#8cd55b", "drago": "#e05c42", "robot": "#9ba8b5", "scheletro": "#f0e2b9", "astronauta": "#edf4fa"}


static func tinta_costume(id: String, pelle: String) -> String:
	return str(TINTE_COSTUMI.get(id, pelle))


## Maschere cosmetiche di Ultimate Team, con gli stessi pixel della posa in campo.
static func costume(id: String, r: Callable, hx: int, testa: int, x: int, bacino: int, verso: int, vista: int, tinta: String, ombra: String) -> bool:
	if not TINTE_COSTUMI.has(id) and id != "pirata":
		return false
	r.call(hx + 1, testa - 1, 4, 1, ombra)
	r.call(hx, testa, 6, 5, tinta)
	r.call(hx + 1, testa + 5, 4, 1, ombra)
	if id == "alieno":
		if vista != 1:
			r.call(hx + 1, testa + 2, 2, 2, OUT)
			r.call(hx + 4, testa + 2, 2, 2, OUT)
	elif id == "drago":
		r.call(hx, testa - 3, 1, 3, "#ffda8b")
		r.call(hx + 5, testa - 3, 1, 3, "#ffda8b")
		var coda: int = x - verso * 5
		r.call(coda - 1, bacino - 8, 3, 2, ombra)
		r.call(coda - verso * 2, bacino - 10, 2, 3, tinta)
		if vista != 1:
			r.call(hx + (4 if verso > 0 else 1), testa + 2, 1, 1, OUT)
	elif id != "alieno":
		match id:
			"robot", "astronauta":
				if vista != 1:
					var visiera: String = "#56c6ed" if id == "robot" else "#e8ac36"
					r.call(hx, testa + 1, 6, 3, OUT)
					r.call(hx + 1, testa + 2, 4, 1, visiera)
			"scheletro":
				if vista != 1:
					r.call(hx + 1, testa + 2, 1, 2, OUT)
					r.call(hx + 4, testa + 2, 1, 2, OUT)
					r.call(hx + 2, testa + 5, 2, 1, ombra)
			"pirata":
				r.call(hx, testa, 6, 2, "#c74439")
				r.call(hx + (0 if verso > 0 else 5), testa + 2, 1, 2, "#c74439")
				if vista != 1:
					r.call(hx + (4 if verso > 0 else 1), testa + 2, 2, 2, OUT)
	return true
