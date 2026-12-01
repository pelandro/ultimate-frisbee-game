class_name DisegnoBadge
extends RefCounted
## La pixel art dei badge (griglia 40x40): ogni campionato ha le sue forme e i colori della bandiera nel nastro; piu' il livello e' alto piu' la forma e' ricca; piu' la
## difficolta' e' alta piu' il materiale e' prezioso (bronzo, argento, oro, cristallo) e piu' ornamenti ha. PWA: badgeGrid, badgeSVG (50-schermate/34-riconoscimenti.js).

const N: int = 40
const PIENI: String = "MLDTJKW"


## La griglia dei segni di un badge.
class Griglia:
	extends RefCounted
	var g: Array = []   # N righe di N caratteri

	func _init() -> void:
		for y in N:
			var r: Array = []
			r.resize(N)
			r.fill(".")
			g.append(r)

	func metti(x: float, y: float, c: String) -> void:
		var xi: int = int(Js.arrotonda(x))
		var yi: int = int(Js.arrotonda(y))
		if xi >= 0 and yi >= 0 and xi < N and yi < N:
			g[yi][xi] = c

	func leggi(x: int, y: int) -> String:
		return g[y][x] if x >= 0 and y >= 0 and x < N and y < N else "."

	func riempi(prova: Callable, c: String) -> void:
		for y in N:
			for x in N:
				if prova.call(x + 0.5, y + 0.5):
					g[y][x] = c


static func _hypot(a: float, b: float) -> float:
	return sqrt(a * a + b * b)


## PWA: ricPoly(n,cx,cy,r,a0). Poligono regolare.
static func _poligono(n: int, cx: float, cy: float, r: float, a0: float) -> PackedFloat64Array:
	var p: PackedFloat64Array = PackedFloat64Array()
	for i in n:
		var t: float = (a0 + i * 360.0 / n) * PI / 180.0
		p.append(cx + r * cos(t))
		p.append(cy + r * sin(t))
	return p


## PWA: ricIn(x,y,P).
static func _dentro(x: float, y: float, p: PackedFloat64Array) -> bool:
	var c: bool = false
	var n: int = p.size() / 2
	var j: int = n - 1
	for i in n:
		var xi: float = p[2 * i]
		var yi: float = p[2 * i + 1]
		var xj: float = p[2 * j]
		var yj: float = p[2 * j + 1]
		if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
			c = not c
		j = i
	return c


## PWA: ricStar(cx,cy,R,r).
static func _stella(cx: float, cy: float, grande: float, piccolo: float) -> PackedFloat64Array:
	var p: PackedFloat64Array = PackedFloat64Array()
	for i in 10:
		var t: float = (-90.0 + i * 36.0) * PI / 180.0
		var q: float = piccolo if i % 2 != 0 else grande
		p.append(cx + q * cos(t))
		p.append(cy + q * sin(t))
	return p


## PWA: ricUJ. La bandiera britannica.
static func _uj(metti: Callable, x0: int, y0: int, w: int, h: int) -> void:
	for y in h:
		for x in w:
			var u: float = float(x) / (w - 1)
			var v: float = float(y) / (h - 1)
			var d1: float = absf(u - v) * w
			var d2: float = absf(u - (1.0 - v)) * w
			var cx: float = absf(x - (w - 1) / 2.0)
			var cy: float = absf(y - (h - 1) / 2.0)
			var c: String = "n"
			if d1 < 1.6 or d2 < 1.6:
				c = "w"
			if (d1 < 0.6 and u < 0.5) or (d2 < 0.6 and u > 0.5):
				c = "x"
			if cx < 2.6 or cy < 1.6:
				c = "w"
			if cx < 1.1 or cy < 0.6:
				c = "x"
			metti.call(x0 + x, y0 + y, c)


## PWA: ricUS. La bandiera americana.
static func _us(metti: Callable, x0: int, y0: int, w: int, h: int) -> void:
	var cw: int = int(Js.arrotonda(w * 0.45))
	var ch: int = int(Js.arrotonda(h * 0.55))
	for y in h:
		for x in w:
			var c: String = "w" if y % 2 != 0 else "x"
			if x < cw and y < ch:
				c = "W" if ((x + y) % 2 == 1 and x > 0 and y > 0 and x < cw - 1 and y < ch - 1) else "n"
			metti.call(x0 + x, y0 + y, c)


static func _corona(gr: Griglia, y0: float, x0: float, x1: float) -> void:
	gr.riempi(func(x: float, y: float) -> bool: return y >= y0 and y < y0 + 4 and x >= x0 and x <= x1, "M")
	for cx in [x0 + 1, (x0 + x1) / 2.0, x1 - 1]:
		gr.riempi(func(x: float, y: float) -> bool: return y >= y0 - 4.5 and y < y0 + 0.1 and absf(x - cx) <= (y - y0 + 4.5) * 0.55 + 0.3, "M")


static func _bandiera_di(c: Dictionary) -> Dictionary:
	for l in Riconoscimenti.campionati():
		if l["k"] == c["lg"]:
			return l
	if c["lg"] == "UT":
		return Riconoscimenti.ut()
	return Riconoscimenti.altro() if c["lg"] == "AL" else Riconoscimenti.eu()


## PWA: badgeGrid(comp,diff).
static func griglia(comp: String, diff: String) -> Array:
	var gr: Griglia = Griglia.new()
	var c: Dictionary = Riconoscimenti.def(comp)
	if c.is_empty():
		c = Riconoscimenti.def("C")
	var sh: String = c["sh"]
	var lv: int = int(c["lv"]) if c.has("lv") else Riconoscimenti.DIFFICOLTA.find(diff)
	var rank: int = 4 - int(str(c["ch"])) if sh == "cup" else 0   # coppe: 1 terzo, 2 secondo, 3 primo
	var lg: Dictionary = _bandiera_di(c)
	var rb: Array = lg["rb"]
	var metti: Callable = gr.metti
	# alloro dal Difficile: due rami che salgono dal basso ai lati della figura, foglie a coppie
	if lv >= 2:
		for sd in [-1, 1]:
			var a: int = 28
			while a <= 150:
				var t: float = a * PI / 180.0
				gr.metti(20 + sd * 15 * sin(t), 22 + 14 * cos(t), "g")
				a += 4
			a = 34
			while a <= 146:
				var t2: float = a * PI / 180.0
				var x: float = 20 + sd * 15 * sin(t2)
				var y: float = 22 + 14 * cos(t2)
				for f in [[sd, -1, "G"], [sd * 2, -2, "G"], [sd * 2, -1, "g"], [-sd, -1, "G"], [-sd * 2, -2, "G"]]:
					gr.metti(x + f[0], y + f[1], f[2])
				a += 14
	# bandiera in alto
	var hang: String = str(lg.get("hang", ""))
	if hang == "v":
		for y in 10:
			var x1: float = 8 + y * 0.75
			var x2: float = 31 - y * 0.75
			for i in 4:
				gr.metti(x1 + i, y, rb[i >> 1])
				gr.metti(x2 - i, y, rb[i >> 1])
	elif hang == "bar":
		for y in 11:
			for x in range(13, 27):
				gr.metti(x, y, rb[int(floorf((x - 13) / 14.0 * 3))])
	elif hang == "hbar":
		for y in 6:
			for x in range(11, 29):
				gr.metti(x, y, rb[y >> 1])
	elif hang == "uj":
		_uj(metti, 10, 0, 20, 8)
	elif hang == "us":
		_us(metti, 11, 0, 18, 10)
	var cy: int = _figura(gr, c, sh, rank, rb)
	_rifiniture(gr, c, sh, lv, rb, cy)
	return gr.g


## La figura del badge; ritorna la riga del segno inciso (alto 7).
static func _figura(gr: Griglia, c: Dictionary, sh: String, rank: int, rb: Array) -> int:
	var cy: int = 17
	match sh:
		"medal":
			gr.riempi(func(x: float, y: float) -> bool: return _hypot(x - 20, y - 21) <= 9.6, "M")
			cy = 18
		"shield", "crown":
			var top: int = 11 if sh == "crown" else 9
			gr.riempi(func(x: float, y: float) -> bool:
				if x < 10.5 or x > 29.5 or y < top or y > 31.5:
					return false
				if y < 24:
					return true
				var t: float = (y - 24) / 7.5
				return absf(x - 20) <= 9.5 * (1 - t * t) + 0.4, "M")
			if sh == "crown":
				_corona(gr, 7.5, 11.5, 28.5)
			cy = 17 if sh == "crown" else 16
		"gem":
			gr.riempi(func(x: float, y: float) -> bool: return absf(x - 20) / 10.5 + absf(y - 20.5) / 13.0 <= 1, "M")
		"gemCrown":
			gr.riempi(func(x: float, y: float) -> bool: return absf(x - 20) / 10.0 + absf(y - 23) / 11.0 <= 1, "M")
			_corona(gr, 9.5, 14.5, 25.5)
			cy = 19
		"hex", "oct", "octRim", "pent":
			var p: PackedFloat64Array
			if sh == "hex":
				p = _poligono(6, 20, 20, 10, -90)
			elif sh == "oct":
				p = _poligono(8, 20, 20.5, 11.5, 22.5)
			elif sh == "octRim":
				p = _poligono(8, 20, 21, 12.6, 22.5)
			else:
				p = _poligono(5, 20, 21.5, 12, -90)
				cy = 18
			gr.riempi(func(x: float, y: float) -> bool: return _dentro(x, y, p), "M")
		"square":
			gr.riempi(func(x: float, y: float) -> bool: return _hypot(maxf(0.0, absf(x - 20) - 6.5), maxf(0.0, absf(y - 20.5) - 6.5)) <= 3.4, "M")
		"castle":   # scudo con i merli
			gr.riempi(func(x: float, y: float) -> bool:
				if x < 9.5 or x > 30.5 or y < 13 or y > 33:
					return false
				if y < 26:
					return true
				var t: float = (y - 26) / 7.0
				return absf(x - 20) <= 10.5 * (1 - t * t) + 0.4, "M")
			for x0 in [9.5, 17.0, 24.5]:
				gr.riempi(func(x: float, y: float) -> bool: return y >= 8 and y < 13.1 and x >= x0 and x <= x0 + 6, "M")
			cy = 18
		"salver":
			gr.riempi(func(x: float, y: float) -> bool: return _hypot(x - 20, y - 19.5) <= 13.2, "M")
			cy = 16
		"cocarde":   # coccarda: cerchio smerlato con le code nei colori della bandiera
			for sd in [-1, 1]:
				for y in range(22, 38):
					for i in 5:
						var x: float = 20 + sd * (2 + i + (y - 22) * 0.5)
						if not (y >= 36 and i == 2):
							gr.metti(x, y, rb[mini(2, int(floorf((i if sd < 0 else 4 - i) * 3 / 5.0)))])
			gr.riempi(func(x: float, y: float) -> bool:
				var t: float = atan2(y - 18, x - 20)
				return _hypot(x - 20, y - 18) <= 10.5 + 1.4 * cos(12 * t), "M")
			cy = 15
		"ecu":   # scudo alla francese
			gr.riempi(func(x: float, y: float) -> bool:
				if x < 10.5 or x > 29.5 or y < 8 or y > 34:
					return false
				if y < 26:
					return true
				var t: float = (y - 26) / 7.0
				return absf(x - 20) <= 9.5 * sqrt(maxf(0.0, 1 - t * t)) + 0.4 or (absf(x - 20) <= 2.2 - (y - 32) * 0.9 and y <= 34), "M")
		"ring":   # anello dei campioni
			gr.riempi(func(x: float, y: float) -> bool: return y > 15 and _hypot(x - 20, (y - 24.5) * 1.05) <= 9.4 and _hypot(x - 20, (y - 24.5) * 1.05) >= 5.6, "M")
			gr.riempi(func(x: float, y: float) -> bool: return _hypot(maxf(0.0, absf(x - 20) - 5.5), maxf(0.0, absf(y - 11.5) - 3.8)) <= 2.6, "M")
			cy = 8
		"star":
			var s: PackedFloat64Array = _stella(20, 17.5, 13.5, 6.6)
			gr.riempi(func(x: float, y: float) -> bool: return _dentro(x, y, s), "M")
			gr.riempi(func(x: float, y: float) -> bool: return y >= 27.5 and y <= 31 and absf(x - 20) <= 4.5 + (y - 27.5) * 0.6, "M")
			cy = 14
		"heart":
			gr.riempi(func(x: float, y: float) -> bool:
				var u: float = (x - 20) / 11.2
				var v: float = (19.5 - y) / 10.6
				var q: float = u * u + v * v - 1
				return q * q * q - u * u * v * v * v <= 0, "M")
			cy = 14
		"burst":   # sigillo a dodici punte
			gr.riempi(func(x: float, y: float) -> bool:
				var t: float = atan2(y - 20, x - 20)
				var r: float = _hypot(x - 20, y - 20)
				var k: float = absf(fmod(fmod(t * 6 / PI, 2.0) + 2.0, 2.0) - 1)
				return r <= 9.4 + 3.8 * k, "M")
		"disc":   # disco da ultimate visto un po' dall'alto
			gr.riempi(func(x: float, y: float) -> bool: return _hypot((x - 20) / 13.2, (y - 22) / 8.6) <= 1, "D")
			gr.riempi(func(x: float, y: float) -> bool: return _hypot((x - 20) / 13.2, (y - 20) / 8.6) <= 1, "M")
			cy = 16
			if c["k"] == "UT1":
				_corona(gr, 9.5, 13.5, 26.5)
		_:   # coppe dell'EUCF: piu' grandi salendo sul podio
			var bw: float = [0.0, 5.5, 7.0, 8.2][rank]
			var bt: float = [0.0, 13.0, 11.0, 9.0][rank]
			var bb: float = 23.0
			gr.riempi(func(x: float, y: float) -> bool:
				if y < bt or y > bb:
					return false
				var t: float = (y - bt) / (bb - bt)
				return absf(x - 20) <= bw * (1 - 0.55 * t * t) + 0.3, "M")
			gr.riempi(func(x: float, y: float) -> bool: return y > bb and y <= bb + 3.5 and absf(x - 20) <= 1.6, "M")
			var bw2: float = [0.0, 5.0, 6.0, 7.5][rank]
			gr.riempi(func(x: float, y: float) -> bool: return y > bb + 3.5 and y <= bb + 6.5 and absf(x - 20) <= bw2 - (y - bb - 3.5) * -0.4, "M")
			if rank >= 2:
				var hr: float = 4.6 if rank == 3 else 3.6
				for s in [-1, 1]:
					gr.riempi(func(x: float, y: float) -> bool:
						var d: float = _hypot(x - (20 + s * (bw + 0.8)), y - (bt + 4.5))
						return d <= hr and d >= hr - 1.7 and (x - 20) * s > bw - 0.6, "M")
			if rank == 3:
				for d in [[0, -3], [0, -2], [-1, -2], [1, -2], [-2, -2], [2, -2], [0, -1], [-1, -1], [1, -1], [-1, 0], [1, 0]]:
					gr.metti(20 + d[0], bt - 2 + d[1] + 1, "M")
			cy = [0, 15, 14, 13][rank]
	return cy


## Ombreggiatura, bordi incisi, segno al centro, gemma, cartiglio, contorno e scintille.
static func _rifiniture(gr: Griglia, c: Dictionary, sh: String, lv: int, rb: Array, cy: int) -> void:
	var g: Array = gr.g
	# luce in alto a sinistra, ombra in basso a destra
	for y in N:
		for x in N:
			if g[y][x] == "M":
				var su: bool = not PIENI.contains(gr.leggi(x, y - 1)) or not PIENI.contains(gr.leggi(x - 1, y))
				var giu: bool = not PIENI.contains(gr.leggi(x, y + 1)) or not PIENI.contains(gr.leggi(x + 1, y))
				if su and not giu:
					g[y][x] = "L"
				elif giu and not su:
					g[y][x] = "D"
	if sh == "salver":
		for y in N:
			for x in N:
				var d: float = _hypot(x + 0.5 - 20, y + 0.5 - 19.5)
				var t: float = atan2(y + 0.5 - 19.5, x + 0.5 - 20)
				if d >= 8.6 and d < 9.6:
					g[y][x] = "D"
				elif d >= 9.6 and d < 10.4:
					g[y][x] = "L"
				elif d >= 11.2 and d < 12.4 and cos(16 * t) > 0.3:
					g[y][x] = "L"
	if sh == "octRim":
		var a: PackedFloat64Array = _poligono(8, 20, 21, 9.6, 22.5)
		var b: PackedFloat64Array = _poligono(8, 20, 21, 8.6, 22.5)
		for y in N:
			for x in N:
				if _dentro(x + 0.5, y + 0.5, a) and not _dentro(x + 0.5, y + 0.5, b):
					g[y][x] = "D" if y < 21 else "L"
	if sh == "ring":   # la bandiera copre tutto il castone, poi l'attacco alla fascia
		_us(func(x: int, y: int, col: String) -> void:
			if _hypot(maxf(0.0, absf(x + 0.5 - 20) - 5.5), maxf(0.0, absf(y + 0.5 - 11.5) - 3.8)) <= 2.6:
				gr.metti(x, y, col), 11, 5, 18, 11)
		for x in range(15, 26):
			gr.metti(x, 16, "D")
			gr.metti(x, 17, "L")
	if sh == "disc":
		for y in N:
			for x in N:
				var e: float = _hypot((x + 0.5 - 20) / 13.2, (y + 0.5 - 20) / 8.6)
				if g[y][x] == "M" and e >= 0.72 and e < 0.82:
					g[y][x] = "D"
	if sh == "cocarde":   # blu, bianco e rosso
		for y in N:
			for x in N:
				var d: float = _hypot(x + 0.5 - 20, y + 0.5 - 18)
				if d < 4.7:
					g[y][x] = "b"
				elif d < 6.7:
					g[y][x] = "w"
				elif d < 8.6:
					g[y][x] = "x"
	if sh == "ecu":
		for y in range(9, 13):
			for x in range(11, 30):
				gr.metti(x, y, rb[mini(2, int(floorf((x - 11) / 19.0 * 3)))])
	# il segno inciso al centro: uno o due caratteri da 5 colonne, centrati
	var tc: String = "w" if sh == "cocarde" else ("o" if sh == "disc" else "T")
	var segno: String = str(c.get("ch", ""))
	var x0: int = int(Js.arrotonda(20 - (segno.length() * 6 - 1) / 2.0))
	if sh == "heart":   # il simbolo dell'euro
		_blocchi(gr, ["..111", ".1...", "1111.", ".1...", "1111.", ".1...", "..111"], 18, cy, tc)
	var font: Dictionary = Dati.tabella("grafica")["club_font"]
	for k in segno.length():
		if font.has(segno[k]):
			_blocchi(gr, font[segno[k]], x0 + k * 6, cy, tc)
	if lv >= 3:   # gemma sotto il segno (nell'anello, sulla fascia in basso)
		var gy: int = 26 if sh == "ring" else cy + 8
		for p in [[0, 0, "J"], [-1, 1, "J"], [0, 1, "W"], [1, 1, "K"], [0, 2, "K"]]:
			gr.metti(20 + p[0], gy + p[1], p[2])
	if lv >= 1:   # cartiglio dal Medio
		var y0: int = 32
		for x in range(10, 31):
			gr.metti(x, y0, "R")
			gr.metti(x, y0 + 1, "R")
			gr.metti(x, y0 + 2, "r")
		for sd in [-1, 1]:
			var xe: int = 20 + sd * 11
			for p in [[0, 1, "r"], [0, 2, "r"], [sd, 1, "R"], [sd, 2, "R"], [sd, 3, "R"], [sd * 2, 1, "R"], [sd * 2, 3, "R"], [sd * 2, 4, "R"], [sd * 3, 2, "R"], [sd * 3, 4, "R"]]:
				gr.metti(xe + p[0], y0 + p[1], p[2])
	# contorno attorno a tutto cio' che e' pieno
	for y in N:
		for x in N:
			if g[y][x] == ".":
				for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var v: String = gr.leggi(x + d[0], y + d[1])
					if v != "." and v != "o":
						g[y][x] = "o"
						break
	if lv == 3:   # scintille di Estrema
		for s in [[5, 7, 2], [34, 5, 1], [36, 24, 2], [3, 26, 1]]:
			gr.metti(s[0], s[1], "s")
			for i in range(1, s[2] + 1):
				gr.metti(s[0] - i, s[1], "s")
				gr.metti(s[0] + i, s[1], "s")
				gr.metti(s[0], s[1] - i, "s")
				gr.metti(s[0], s[1] + i, "s")


static func _blocchi(gr: Griglia, righe: Array, x0: int, y0: int, colore: String) -> void:
	for j in righe.size():
		var r: String = righe[j]
		for i in r.length():
			if r[i] == "1":
				gr.metti(x0 + i, y0 + j, colore)


## I colori dei segni (PWA: la tavolozza di badgeSVG).
static func _tavolozza(diff: String, spento: bool) -> Dictionary:
	if spento:
		return {"M": "#3a4a63", "L": "#4a5d7a", "D": "#2c3a50", "o": "#1a2332", "T": "#2c3a50", "v": "#3a4a63", "w": "#4a5d7a", "x": "#2c3a50", "b": "#3a4a63", "y": "#4a5d7a",
			"k": "#2c3a50", "n": "#33445c", "G": "#33445c", "g": "#2c3a50", "R": "#3a4a63", "r": "#2c3a50", "J": "#4a5d7a", "K": "#2c3a50", "W": "#4a5d7a"}
	var m: Dictionary = Riconoscimenti.materiali()[diff]
	var xtr: bool = diff == "xtr"
	return {"M": m["M"], "L": m["L"], "D": m["D"], "o": m["O"], "T": m["D"], "v": "#1f9a4e", "w": "#f4f5f0", "x": "#d8323c", "b": "#2a55c8", "y": "#ffd23f", "k": "#22252b", "n": "#1c2f7a",
		"G": "#c9f3ff" if xtr else "#3fae4a", "g": "#7a62e0" if xtr else "#1f6b2a", "W": "#ffffff", "R": "#c04bd8" if xtr else ("#d8323c" if diff == "hard" else "#2a55c8"), "r": "#1a2332",
		"J": "#ff5fd2", "K": "#8a2be2", "s": "#ffffff"}


## PWA: badgeSVG, i rettangoli [x, y, larghezza, colore] alti una riga. I badge di Ultimate Team e quelli speciali hanno un materiale fisso.
static func rettangoli(comp: String, diff: String, spento: bool) -> Array:
	var c: Dictionary = Riconoscimenti.def(comp)
	var d: String = str(c["mat"]) if c.has("mat") else diff
	var g: Array = griglia(comp, d)
	var p: Dictionary = _tavolozza(d, spento)
	var out: Array = []
	for y in N:
		var r: Array = g[y]
		var x: int = 0
		while x < N:
			var s: String = r[x]
			var e: int = x + 1
			while e < N and r[e] == s:
				e += 1
			if s != "." and p.has(s):
				out.append([x, y, e - x, p[s]])
			x = e
	return out


## L'immagine 40x40 del badge (si ingrandisce a pixel pieni).
static func immagine(comp: String, diff: String, spento: bool) -> Image:
	var img: Image = Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for r in rettangoli(comp, diff, spento):
		img.fill_rect(Rect2i(r[0], r[1], r[2], 1), Color(str(r[3])))
	return img
