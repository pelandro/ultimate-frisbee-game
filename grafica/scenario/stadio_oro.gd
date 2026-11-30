class_name StadioOro
extends RefCounted
## Lo stadio di chi sostiene il gioco: in carriera prende il posto del grande stadio (V.vip). Mentre si gioca e' calmo e fermo: notte, tribune blu e viola con i
## seggiolini d'oro, tetto dorato, cartelloni neri e oro, prato smeraldo con le linee dorate. SOLO quando si segna si accendono fuochi d'artificio, lampadine, cornice di
## luci, fari colorati, fontane di scintille e coriandoli. Tutto si ricava dal tempo di gioco: niente stato. Con «riduci animazioni» le luci stanno ferme.
## PWA: 20-ui/33-stadio-oro.js

const ORO_NEON: Array[String] = ["#ffd23f", "#ff4fd8", "#42e8ff", "#6dff9e", "#ff8a3d", "#a78bff"]
const ORO_STEP: Array = ["#34256b", "#2a1e58"]
const ORO_PAL: Dictionary = {"grass": "#12804c", "grass2": "#0f6c41", "dot": "#1d9a5e", "apron": "#1d1446", "apron2": "#150e34", "line": "#ffd84a", "dim": "#d9bd55", "num": "#ffe680", "turf": "#12804c"}
const BANDE_CIELO: Array[String] = ["#070920", "#0d0e33", "#171347", "#24185a", "#37206c"]
const B_ORO: Dictionary = {"bg": "#17102f", "ink": "#ffd23f", "ac": "#fff1a8", "ic": "trophy", "t": ["STADIO D'ORO", "ORO"]}
const B_GRAZIE: Dictionary = {"bg": "#e5b53a", "ink": "#17102f", "ac": "#ffffff", "ic": "heart", "t": ["GRAZIE!"]}


## «Riduci animazioni» (lo accende la partita): le luci della festa restano ferme.
static var fermo: bool = false


static func attivo(v: Dictionary) -> bool:
	return Js.vero(v.get("vip"))


## PWA: oroFesta(): una meta appena segnata.
static func festa(g: StatoPartita) -> bool:
	return g.mode == "banner" and g.banner != null and g.banner.has("team")


static func _t(sc: Scena) -> float:
	return float(sc.g.tick) if festa(sc.g) and not fermo else 0.0


static func neon(i: int) -> String:
	return ORO_NEON[posmod(i, ORO_NEON.size())]


## PWA: oroPal(o,wx). Con pioggia e neve resta la luce del tempo, ma bordo e linee restano quelli dello stadio.
static func tavolozza(o: Dictionary, wx: int) -> Dictionary:
	for k in ORO_PAL:
		var s: String = k
		if wx == 2 and (s.contains("grass") or s.contains("dot") or s.contains("turf") or s.contains("apron") or s.contains("line")):
			continue
		o[k] = Pittore.c_mix(Pittore.c_shade(ORO_PAL[k], -0.12), "#24506a", 0.1) if (wx == 1 and s != "line" and s != "num" and s != "dim") else ORO_PAL[k]
	return o


## PWA: oroSeq(s): la sequenza dei cartelloni dello stadio.
static func sequenza(s: Array) -> Array:
	return [B_ORO, s[0], B_GRAZIE, s[1], B_ORO, s[3] if s.size() > 3 else s[0], B_GRAZIE, s[5] if s.size() > 5 else s[1]]


## PWA: oroBurst(x,y,t,c,r). Un fuoco d'artificio: nasce in basso come scia, poi si apre in cerchio e cade.
static func scoppio(sc: Scena, x: float, y: float, t: float, c: String, r: float) -> void:
	if t < 0.18:
		sc.px(x - 1, y + Scena.ri((0.18 - t) * r * 5.0), 2, 5, "#fff6c4")
		return
	var u: float = (t - 0.18) / 0.82
	var d: float = r * sqrt(u)
	var cade: int = Scena.ri(u * u * r * 0.45)
	var a: String = c if u < 0.55 else (c if int(floor(u * 30.0)) % 2 != 0 else "#ffffff")
	var sz: int = (3 if u < 0.7 else 2) if r > 16.0 else (2 if u < 0.4 else 1)
	var piccolo: int = maxi(1, sz - 1)
	for i in 18:
		var an: float = i * PI / 9.0
		var vx: float = cos(an)
		var vy: float = sin(an)
		sc.px(x + Scena.ri(vx * d), y + Scena.ri(vy * d) + cade, sz, sz, a)
		sc.px(x + Scena.ri(vx * d * 0.78), y + Scena.ri(vy * d * 0.78) + cade, piccolo, piccolo, c)
		if i % 2 == 0:
			sc.px(x + Scena.ri(vx * d * 0.5), y + Scena.ri(vy * d * 0.5) + cade, piccolo, piccolo, "#ffffff" if u < 0.7 else c)
	if u < 0.14:
		sc.pell(x, y, 5, 5, c)
		sc.pell(x, y, 3, 3, "#ffffff")


## PWA: oroSky(top,bottom,w). Cielo di notte tra top e bottom (pixel): fasce e stelle; alle mete i fuochi. `x0` = bordo sinistro (lo strato della scenografia e' piu' largo dello schermo).
static func cielo(sc: Scena, top: int, bottom: int, w: int, x0: int = 0) -> void:
	var h: int = bottom - top
	if h <= 0:
		return
	for i in BANDE_CIELO.size():
		var a: int = top + Scena.ri(float(h * i) / BANDE_CIELO.size())
		var b: int = top + Scena.ri(float(h * (i + 1)) / BANDE_CIELO.size())
		sc.px(x0, a, w, b - a + 1, BANDE_CIELO[i])
	var t: float = _t(sc)
	for i in 46:
		var k: int = sc.ihash(i, 911)
		var x: int = k % (w + 1)
		var y: int = top + ((k >> 10) % maxi(1, h))
		if sin(t * 2.0 + i) > -0.3:
			sc.px(x0 + x, y, 1, 1, "#cfd6ff" if i % 5 != 0 else "#ffe9a0")
	if festa(sc.g):
		for i in 5:
			var tt: float = t * 0.62 + i * 0.37
			var n: int = int(floor(tt))
			var k: int = sc.ihash(n * 7 + i, 617)
			scoppio(sc, x0 + Scena.ri(w * (0.06 + fmod(i * 0.2 + (k % 17) / 100.0, 0.9))), top + Scena.ri(h * (0.2 + ((k >> 6) % 45) / 100.0)), tt - n, neon(k >> 3), clampi(Scena.ri(h * 0.34), 9, 34))


## PWA: oroLamps(y,w,shift,step,sz,speed). Una fila di lampadine: spente, si rincorrono solo alle mete.
static func lampadine(sc: Scena, y: int, w: int, shift: int, step: int, sz: int, speed: float) -> void:
	var t: int = int(floor(_t(sc) * speed))
	var s: int = posmod(shift, step)
	var k0: int = int(floor(float(shift) / step))
	var accese: bool = festa(sc.g)
	var i: int = -1
	var x: int = -s - step
	while x < w + step:
		var on: int = posmod(k0 + i + t, 3) if accese else 2
		sc.px(x, y, sz, sz, "#ffffff" if on == 0 else ("#ffd23f" if on == 1 else "#8a6a14"))
		i += 1
		x += step


## PWA: oroRibbon(y,h,w,shift). Nastro LED: dorato e fermo; alle mete diventa arcobaleno e scorre.
static func nastro(sc: Scena, y: int, h: int, w: int, shift: int) -> void:
	if not festa(sc.g):
		sc.px(0, y, w, h, "#8a6a14")
		sc.px(0, y, w, 1, "#c99a2a")
		return
	var t: int = int(floor(_t(sc) * 40.0))
	var s: int = posmod(shift + t, 12)
	var k0: int = int(floor(float(shift + t) / 12.0))
	var i: int = -1
	var x: int = -s - 12
	while x < w + 12:
		sc.px(x, y, 12, h, neon(k0 + i))
		sc.px(x, y, 12, 1, "rgba(255,255,255,.55)")
		i += 1
		x += 12


## Il primo e l'ultimo corridoio (o striscione) del tratto da disegnare.
static func _tratto(sc: Scena, passo: float, origine: float) -> Vector2i:
	return Vector2i(int(floor((sc.x_lo - origine) / passo)) - 1, int(ceil((sc.x_hi - origine) / passo)) + 1)


## PWA: oroRoof(roofT,roofB,front). Dietro i cartelloni, gli ornamenti della tribuna.
static func tetto(sc: Scena, roof_t: int, roof_b: int, front: int) -> void:
	if roof_b < sc.bar() - 2:
		return
	var k: Vector2i = _tratto(sc, Tribune.AISLE_STEP, Tribune.AISLE_OFF)
	var t: float = _t(sc)
	var accese: bool = festa(sc.g)
	var vw: int = sc.vw()
	for i in range(k.x, k.y + 1):
		var x: int = sc.sxw(Tribune.AISLE_OFF + i * Tribune.AISLE_STEP)
		if x < -8 or x > vw + 8:
			continue
		var y0: int = maxi(sc.bar(), roof_b)
		sc.px(x - 2, y0, 4, front - y0, "#c99a2a")   # pilastri dorati
		sc.px(x - 2, y0, 1, front - y0, "#ffe27a")
		sc.px(x + 1, y0, 1, front - y0, "#7d5c12")
		if accese:
			var y: int = y0 + 3
			while y < front - 2:
				sc.px(x - 1, y, 2, 2, "#ffffff" if int(floor(t * 5.0 + i + y / 6.0)) % 3 == 0 else neon(i + int(floor(y / 6.0))))
				y += 6
	sc.px(0, roof_t, vw, 4, "#e5b53a")
	sc.px(0, roof_t, vw, 1, "#fff1a8")
	sc.px(0, roof_t + 4, vw, roof_b - roof_t - 4, "#191233")
	sc.px(0, roof_b - 1, vw, 1, "#e5b53a")
	lampadine(sc, roof_t + 5, vw, sc.cx(), 8, 2, 5.0)
	var i2: int = k.x
	while i2 <= k.y:   # pennoni con le stelle sopra il tetto
		var x: int = sc.sxw(Tribune.AISLE_OFF + i2 * Tribune.AISLE_STEP)
		var y: int = roof_t
		if not (x < -10 or x > vw + 10 or y - 14 < sc.bar() - 6):
			sc.px(x, y - 9, 1, 9, "#ffe27a")
			var on: bool = accese and sin(t * 3.0 + i2) > 0.0
			sc.px(x - 2, y - 12, 5, 1, "#ffd23f")
			sc.px(x, y - 14, 1, 5, "#ffd23f")
			sc.px(x - 1, y - 13, 3, 3, "#ffffff" if on else "#ffe27a")
		i2 += 2


## PWA: oroFront(y0). Il nastro tra le prime file e i cartelloni, con gli striscioni di tifo (alle mete si colorano e sventolano).
static func fronte(sc: Scena, y0: int) -> void:
	var top: int = y0 - 11
	if top < sc.bar():
		return
	var vw: int = sc.vw()
	lampadine(sc, top - 1, vw, sc.cx(), 6, 2, 5.0)
	var k: Vector2i = _tratto(sc, 17.0, 0.0)
	var t: float = _t(sc)
	var accese: bool = festa(sc.g)
	for i in range(k.x, k.y + 1):
		var x: int = sc.sxw(i * 17.0 + 4.0)
		var w: int = 1 if (accese and sin(t * 5.0 + i) > 0.0) else 0
		var c: String = neon(i) if accese else ("#c99a2a" if i % 2 != 0 else "#4a2f95")
		if x < -12 or x > vw + 12:
			continue
		sc.px(x, top - 15, 1, 15, "#ffe27a")
		sc.px(x + 1, top - 15 + w, 9, 7, Pittore.OUT)
		sc.px(x + 1, top - 14 + w, 8, 5, c)
		sc.px(x + 1, top - 12 + w, 8, 1, "#ffffff" if accese else "#e5b53a")


## PWA: oroFrame(a,b,y,k). La cornice di un cartellone: un filo d'oro; alle mete arcobaleno.
static func cornice(sc: Scena, a: int, b: int, y: int, k: int) -> void:
	if not festa(sc.g):
		sc.px(a, y - 1, b - a, 1, "#c99a2a")
		sc.px(a, y + Cartelloni.BOARD_H, b - a, 1, "#8a6a14")
		return
	var t: int = int(floor(_t(sc) * 10.0))
	var x: int = a
	while x < b:
		var i: int = (x - a) / 4
		sc.px(x, y - 1, mini(3, b - x), 1, neon(i + t + k))
		sc.px(x, y + Cartelloni.BOARD_H, mini(3, b - x), 1, neon(i - t + k))
		x += 4


## PWA: oroFountain(x,y,h,seed). Fontana di scintille da (x, y): h = altezza in pixel.
static func fontana(sc: Scena, x: int, y: int, h: float, seme: float) -> void:
	if x < -20 or x > sc.vw() + 20:
		return
	var t: float = _t(sc)
	sc.px(x - 4, y - 1, 9, 4, Pittore.OUT)
	sc.px(x - 3, y - 1, 7, 3, "#e5b53a")
	sc.px(x - 3, y - 1, 7, 1, "#fff1a8")
	for i in 30:
		var u: float = fmod(t * 1.7 + i / 30.0 + seme, 1.0)
		var k: int = sc.ihash(i, Scena.ri(seme * 31.0) + 7)
		var sp: float = ((k % 21) - 10) / 10.0
		var su: float = 1.5 * u - u * u * 1.15
		var x2: int = x + Scena.ri(sp * h * 0.3 * u)
		var y2: int = y - Scena.ri(su * h * 1.8)
		var sz: int = 3 if u < 0.6 else 2
		sc.px(x2, y2, sz, sz, "#ffffff" if i % 4 == 0 else ("#ff8a3d" if i % 4 == 1 else "#ffd23f"))
		if u < 0.5:
			sc.px(x2, y2 + sz, 1, 3, "rgba(255,210,63,.65)")


## PWA: oroConfetti(N,top,w,bottom). Coriandoli d'oro e colorati che cadono piano.
static func coriandoli(sc: Scena, n: int, top: int, w: int, bottom: int) -> void:
	var t: float = _t(sc)
	for i in n:
		var k: int = sc.ihash(i, 419)
		var sp: int = 10 + (k % 14)
		var x: float = fposmod(fmod(float((k >> 4) % (w + 20)) + sin(t * 2.0 + i) * 5.0 - sc.cx() * 0.2, float(w + 20)), float(w + 20)) - 10.0
		var y: float = top + fmod(t * sp + float(k >> 12), float(maxi(1, bottom - top)))
		sc.px(x, y, 2, 2 + (k & 1), "#ffd23f" if i % 3 != 0 else neon(i))


## PWA: oroField(x0,x1,y0,y1): la parte che c'e' sempre, i due fili d'oro ai lati.
static func campo_fermo(sc: Scena, x0: int, x1: int, y0: int, y1: int) -> void:
	sc.px(x0 - 2, y0, 1, y1 - y0, "#ffd84a")
	sc.px(x1 + 1, y0, 1, y1 - y0, "#ffd84a")


## PWA: oroField(x0,x1,y0,y1), la festa alle mete: luci, fari, scintille e coriandoli (mentre si gioca il campo resta pulito).
static func campo_festa(sc: Scena, x0: int, x1: int, y0: int, y1: int) -> void:
	if not festa(sc.g):
		return
	var t: float = _t(sc)
	var alto: int = y1 - y0
	var vw: int = sc.vw()
	var n: int = int(floor(t * 6.0))
	var l: int = x0 - 6
	var r: int = x1 + 4
	var su: int = y0 - 2
	var giu: int = y1 + 1
	var x: int = l
	var i: int = 0
	while x < r:   # la cornice di LED arcobaleno che gira attorno al campo
		var w: int = mini(5, r - x)
		sc.px(x, su, w, 2, neon(i + n))
		sc.px(x, giu, w, 2, neon(i - n))
		x += 6
		i += 1
	var y: int = su
	i = 0
	while y < giu:
		var h: int = mini(5, giu - y)
		sc.px(l, y, 3, h, neon(i - n))
		sc.px(r, y, 3, h, neon(i + n))
		y += 6
		i += 1
	# le mete: un riflesso d'oro che le attraversa e le stelle che si accendono
	for m in [[x0, sc.sxw(Campo.EZ), 1], [sc.sxw(Campo.FIELD_L - Campo.EZ), x1, -1]]:
		var a: int = m[0]
		var b: int = m[1]
		var verso: int = m[2]
		var largo: int = b - a
		var u: float = fmod(t * 0.45, 1.6) * (1.0 if verso > 0 else -1.0) + (0.0 if verso > 0 else 1.0)
		var bx: float = a + u * (largo + alto * 0.4)
		sc.p.poligono(PackedVector2Array([Vector2(bx, y0), Vector2(bx + 7, y0), Vector2(bx + 7 - alto * 0.4, y1), Vector2(bx - alto * 0.4, y1)]), "#fff1a8", 0.28, Rect2(a, y0, largo, alto))
		for j in 14:
			var k: int = sc.ihash(j, 53 + (0 if verso > 0 else 7))
			var sx: int = a + 4 + (k % maxi(1, largo - 8))
			var sy: int = y0 + 4 + ((k >> 9) % maxi(1, alto - 8))
			var on: bool = sin(t * 3.0 + j * 1.7) > 0.2
			var c: String = "#fff1a8" if on else "rgba(255,216,74,.7)"
			sc.px(sx - 2, sy, 5, 1, c)
			sc.px(sx, sy - 2, 1, 5, c)
			if on:
				sc.px(sx - 1, sy - 1, 3, 3, "#ffd23f")
				sc.px(sx, sy, 1, 1, "#ffffff")
	# l'anello di luci attorno allo stemma di centrocampo
	var cx: int = sc.sxw(Campo.FIELD_L / 2.0)
	var cy: int = Scena.ri(y0 + alto / 2.0)
	var raggio: int = Scena.ri(7.5 * sc.s())
	for j in 36:
		var an: float = j * PI / 18.0
		var c: String = "#ffffff" if (j + n) % 4 == 0 else ("#fff1a8" if (j + n) % 4 == 1 else "#ffd23f")
		sc.px(cx + Scena.ri(cos(an) * raggio) - 1, cy + Scena.ri(sin(an) * raggio) - 1, 2, 2, c)
	# luci incassate nel bordo campo
	var passo: int = Scena.ri(2.5 * sc.s())
	if passo == 0:
		passo = 10
	var m4: int = int(floor(t * 4.0))
	i = 0
	y = y0
	while y <= y1:
		var c: String = "#ffffff" if (i + m4) % 3 == 0 else neon(i + int(floor(t * 2.0)))
		sc.px(x0 - 12, y - 1, 3, 4, c)
		sc.px(x1 + 9, y - 1, 3, 4, c)
		i += 1
		y += passo
	# fari colorati che spazzano il campo
	for j in 5:
		var ox: int = Scena.ri(vw * (0.03 + j * 0.235))
		var tx: int = Scena.ri(vw * (0.5 + 0.46 * sin(t * (0.55 + j * 0.11) + j * 1.9)))
		var ty: int = Scena.ri(y0 + alto * (0.5 + 0.38 * cos(t * 0.7 + j * 2.4)))
		sc.p.fascio(ox, maxi(sc.bar(), y0 - 30), tx, ty, Scena.ri(4.2 * sc.s()), neon(j), 0.2)
	# fontane di scintille sulle linee di meta e agli angoli
	var hi: int = Scena.ri(9.0 * sc.s())
	var punti: Array = [x0 - 8, sc.sxw(Campo.EZ), sc.sxw(Campo.FIELD_L - Campo.EZ), x1 + 8]
	for j in punti.size():
		fontana(sc, punti[j], y0 - 4, hi, j * 0.23 + 0.05)
		fontana(sc, punti[j], y1 + 5, hi, j * 0.19 + 0.4)
	# i fuochi d'artificio scoppiano sopra il campo
	for j in 7:
		var t2: float = t * 0.8 + j * 0.29
		var q: int = int(floor(t2))
		var k: int = sc.ihash(q * 11 + j, 733)
		scoppio(sc, Scena.ri(vw * (0.08 + (k % 85) / 100.0)), Scena.ri(y0 + alto * (0.12 + ((k >> 8) % 70) / 100.0)), t2 - q, neon(k >> 4), Scena.ri((9 + (k >> 12) % 5) * sc.s()))
	coriandoli(sc, 110, sc.bar(), vw, sc.vh())


## PWA: oroCineRoof(w,top,roofH,front,shift). Il tetto dei primi piani di salti e tuffi (il cielo e' `cielo(sc, -5, max(30, top), w + 5)`).
static func tetto_primo_piano(sc: Scena, w: int, top: int, roof_h: int, front: int, shift: float) -> void:
	sc.px(-5, top, w + 10, roof_h, "#191233")
	sc.px(-5, top, w + 10, 3, "#e5b53a")
	sc.px(-5, top, w + 10, 1, "#fff1a8")
	sc.px(-5, top + roof_h - 2, w + 10, 2, "#e5b53a")
	lampadine(sc, top + 5, w, Scena.ri(shift * 0.75), 11, 3, 5.0)
	var y: int = maxi(0, top - 3)
	nastro(sc, top + roof_h, 4, w, Scena.ri(shift * 1.1))
	sc.px(-5, front - 5, w + 10, 5, "#191233")
	sc.px(-5, front - 5, w + 10, 1, "#e5b53a")
	lampadine(sc, front - 3, w, Scena.ri(shift), 9, 2, 5.0)
	if not festa(sc.g):
		return
	var t: float = _t(sc)
	for i in 5:
		sc.p.fascio(Scena.ri(w * (0.05 + i * 0.23)), y, Scena.ri(w * (0.5 + 0.42 * sin(t * (0.6 + i * 0.1) + i * 2.0))), front, Scena.ri(w * 0.06), neon(i), 0.17)
	var a: int = top + roof_h + 8
	var h: int = maxi(1, front - a - 12)
	for i in 4:
		var tt: float = t * 0.6 + i * 0.31
		var n: int = int(floor(tt))
		var k: int = sc.ihash(n * 13 + i, 887)
		scoppio(sc, Scena.ri(w * (0.08 + (k % 84) / 100.0)), a + Scena.ri(h * (0.1 + ((k >> 7) % 55) / 100.0)), tt - n, neon(k >> 5), clampi(Scena.ri(h * 0.32), 10, 30))
	coriandoli(sc, 46, maxi(0, top), w, front)
