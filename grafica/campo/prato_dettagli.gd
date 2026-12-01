class_name PratoDettagli
extends RefCounted
## I dettagli del prato: erba secca, zolle di terra, fango e pozzanghere, disegnati a pixel. PWA: 20-ui/25-prato-dettagli.js. Ogni chiazza e' uno sprite fatto una volta sola
## (per campo e per tempo): un contorno irregolare (rumore sul raggio, pulito dai pixel isolati), il bordo che sfuma nell'erba, la luce da sinistra in alto, i dettagli (sassolini,
## crepe, fili d'erba, tacchetti) e, per le pozzanghere, riva bagnata, acqua a due toni, riflessi e cerchi delle gocce. Gli sprite non si ingrandiscono con lo zoom, come i giocatori.
## Quanto e' rovinato il campo lo dicono fieldKind e fieldWear (Stadio). Qui anche l'ombra della tribuna (standShadow, 22-campo-retro.js) e lo stemma dipinto a centrocampo
## (drawCenterMark, 17-stadi-pubblico.js; crestPaint, 25b-scritte-dipinte.js). Le forme usano sin e atan2 di Godot (non MathJs, troppo lenti per un seno a pixel): la prova con la PWA
## (test_prato) confronta ogni pixel di 300 sprite e dice se un valore al limite dovesse mai cambiare.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const SOIL_DRY: Array = ["#c4aa76", "#a88d5c", "#88714b", "#5f4f36"]
const SOIL_MUD: Array = ["#7d5f3e", "#5e4930", "#43331f", "#2c2216"]
const CREST_RIM_MAX: int = 2   # pezzi al massimo perche' lo stemma abbia il bordo bianco

var p: Pittore
var cam: CameraPartita
var pal: Dictionary = {}
var _spr: Dictionary = {}
var _usura_chiave: String = ""
var _usura_lista: Array = []
var _pozze_chiave: String = ""
var _pozze_lista: Array = []
var _stemma_chiave: String = ""
var _stemma: Dictionary = {}
## Lo strato del campo e' in uno zoom: lo stemma non si rifa' a ogni misura (costa qualche millisecondo), si ridimensiona quello che c'e' finche' lo zoom non si ferma.
var zoom_in_corso: bool = false


func _init(pittore: Pittore, camera: CameraPartita) -> void:
	p = pittore
	cam = camera


# ---------------------------------------------------------------- sagome

## PWA: blobMask(W,H,M,seed,rough,lobes). Sagoma irregolare in una griglia con un margine: l'unione di qualche lobo ovale, con il bordo mosso dal rumore. {m (1 dentro, 0 fuori), TW, TH}.
static func blob_mask(W: int, H: int, M: int, seed: int, rough: float, lobes: int) -> Dictionary:
	var TW: int = W + 2 * M
	var TH: int = H + 2 * M
	var m: PackedByteArray = PackedByteArray()
	m.resize(TW * TH)
	var L: Array = []
	L.append([(TW - 1) / 2.0, (TH - 1) / 2.0, W / 2.0 * 0.78, H / 2.0 * 0.8])
	for i in range(1, lobes):
		var rx: float = W / 2.0 * (0.4 + 0.3 * _r01(seed, 10 + i))
		var ry: float = H / 2.0 * (0.45 + 0.35 * _r01(seed, 20 + i))
		L.append([clampf((TW - 1) / 2.0 + (_r01(seed, 30 + i) - 0.5) * W * 0.6, M + rx, TW - 1 - M - rx), clampf((TH - 1) / 2.0 + (_r01(seed, 40 + i) - 0.5) * H * 0.5, M + ry, TH - 1 - M - ry), rx, ry])
	var f0: int = 3 + Pittore.ihash(seed, 1) % 3
	var f1: int = 6 + Pittore.ihash(seed, 2) % 4
	var ph0: float = _r01(seed, 5) * 6.28
	var ph1: float = _r01(seed, 6) * 6.28
	for y in TH:
		for x in TW:
			var j: float = ((Pittore.ihash(x + seed * 7, y * 13 + seed) % 100) / 100.0 - 0.5) * 0.22 * rough
			for l in L:
				var dx: float = (x - l[0]) / l[2]
				var dy: float = (y - l[1]) / l[3]
				var t: float = atan2(dy, dx)
				var R: float = 1.0 - rough * (0.12 * (0.5 + 0.5 * sin(t * f0 + ph0)) + 0.07 * (0.5 + 0.5 * sin(t * f1 + ph1)))
				if dx * dx + dy * dy < (R + j) * (R + j):
					m[y * TW + x] = 1
					break
	for pass_n in 2:   # via i pixel isolati, chiusi i buchi
		for y in range(1, TH - 1):
			for x in range(1, TW - 1):
				var i: int = y * TW + x
				var n: int = m[i - 1] + m[i + 1] + m[i - TW] + m[i + TW]
				if m[i] == 1 and n <= 1:
					m[i] = 0
				elif m[i] == 0 and n >= 3:
					m[i] = 1
	return {"m": m, "TW": TW, "TH": TH}


static func _r01(seed: int, k: int) -> float:
	return (Pittore.ihash(seed, k) % 1000) / 1000.0


## PWA: blobDist(B,side). Distanza (in passi a croce) dal confine: dentro (side=1) dai pixel fuori, fuori (side=0) dai pixel dentro.
static func blob_dist(B: Dictionary, side: int) -> PackedByteArray:
	var m: PackedByteArray = B["m"]
	var TW: int = B["TW"]
	var TH: int = B["TH"]
	var d: PackedByteArray = PackedByteArray()
	d.resize(TW * TH)
	d.fill(255)
	var q: Array = []
	for y in TH:
		for x in TW:
			var i: int = y * TW + x
			if m[i] != side:
				continue
			var o: bool = side == 1
			var bordo: bool = (o if x == 0 else m[i - 1] != side) or (o if x == TW - 1 else m[i + 1] != side) or (o if y == 0 else m[i - TW] != side) or (o if y == TH - 1 else m[i + TW] != side)   # il bordo della griglia conta solo per chi sta dentro
			if bordo:
				d[i] = 1
				q.append(i)
	var k: int = 0
	while k < q.size():
		var i: int = q[k]
		var x: int = i % TW
		var y: int = i / TW
		for j in [i - 1 if x > 0 else -1, i + 1 if x < TW - 1 else -1, i - TW if y > 0 else -1, i + TW if y < TH - 1 else -1]:
			if j >= 0 and m[j] == side and d[j] > d[i] + 1:
				d[j] = d[i] + 1
				q.append(j)
		k += 1
	return d


# ---------------------------------------------------------------- sprite

## Uno sprite in costruzione: l'immagine e il «put» (un pixel con un colore CSS; fuori dall'immagine non fa niente, come fillRect su un canvas).
class Tela:
	var img: Image
	var TW: int
	var TH: int

	func _init(w: int, h: int) -> void:
		TW = w
		TH = h
		img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	func put(x: int, y: int, col: String) -> void:
		if x < 0 or y < 0 or x >= TW or y >= TH:
			return
		img.set_pixel(x, y, Pittore.colore(col))

	func rett(x: int, y: int, w: int, h: int, col: String) -> void:
		var r: Rect2i = Rect2i(x, y, w, h).intersection(Rect2i(0, 0, TW, TH))
		if r.size.x > 0 and r.size.y > 0:
			img.fill_rect(r, Pittore.colore(col))


func _fine(t: Tela, M: int, extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = {"img": t.img, "tex": ImageTexture.create_from_image(t.img), "M": M, "TW": t.TW, "TH": t.TH}
	o.merge(extra, true)
	return o


## PWA: soilSprite(W,H,seed,o). Zolla di terra (o di fango con la pioggia). o: {studs: tacchetti, dry: crepe, mud, snow, rough}.
func sprite_terra(W: int, H: int, seed: int, o: Dictionary) -> Dictionary:
	var M: int = 3
	var B: Dictionary = blob_mask(W, H, M, seed, float(o.get("rough", 1.1)), 3)
	var m: PackedByteArray = B["m"]
	var TW: int = B["TW"]
	var TH: int = B["TH"]
	var din: PackedByteArray = blob_dist(B, 1)
	var dout: PackedByteArray = blob_dist(B, 0)
	var t: Tela = Tela.new(TW, TH)
	var mud: bool = o.get("mud", false)
	var D: Array = []
	for k in (SOIL_MUD if mud else SOIL_DRY):
		D.append(Pittore.c_mix(k, "#e6eeea", 0.3) if o.get("snow", false) else k)
	var T: String = Pittore.c_mix(pal["grass"], D[1], 0.42)
	var Y: String = Pittore.c_mix(pal["grass"], "#b8aa66", 0.45)
	var blade: String = Pittore.c_shade(pal["grass"], -0.25)
	var at: Callable = func(x: int, y: int) -> int: return 0 if (x < 0 or y < 0 or x >= TW or y >= TH) else m[y * TW + x]
	var d_in: Callable = func(x: int, y: int) -> int: return 0 if (x < 0 or y < 0 or x >= TW or y >= TH) else (din[y * TW + x] if m[y * TW + x] == 1 else 0)
	for y in TH:
		for x in TW:
			var i: int = y * TW + x
			var h: int = Pittore.ihash(x + seed * 31, y + seed * 17) % 100
			if m[i] == 0:   # fuori: l'erba vicino alla terra e' consumata o ingiallita, a pixel sparsi
				if dout[i] == 1 and h < 48:
					t.put(x, y, T)
				elif dout[i] == 2 and h < 22:
					t.put(x, y, Y)
				continue
			var col: String
			if din[i] == 1:
				col = T if ((x + y) & 1) == 1 else D[0]   # il bordo: erba consumata e terra a pixel alterni
			elif d_in.call(x, y - 1) == 1 or (d_in.call(x - 1, y) == 1 and y < TH / 2.0):
				col = D[0]   # luce da sinistra in alto
			elif d_in.call(x, y + 1) == 1 or (d_in.call(x + 1, y) == 1 and y > TH / 2.0):
				col = D[2]   # ombra sotto e a destra
			else:
				col = D[1]
			if din[i] >= 2:
				if h < 6:
					col = D[3]   # puntini scuri
				elif mud and din[i] >= 3 and h < 14:
					col = "#3d4b55" if h < 10 else "#55636d"   # acqua ferma nel fango
				elif not mud and h < 9 and at.call(x, y + 1) == 1:
					col = "#ddd2b6"   # sassolino (l'ombra sotto si mette dopo)
				elif not mud and h < 12:
					col = pal["dot"]   # un ciuffo d'erba sopravvissuto
			t.put(x, y, col)
	for y in range(1, TH - 1):   # ombre dei sassolini e fili d'erba che entrano nella terra dai bordi alto e basso
		for x in TW:
			var i: int = y * TW + x
			var h: int = Pittore.ihash(x + seed * 11, y + seed * 5) % 100
			var hh: int = Pittore.ihash(x + seed * 31, y + seed * 17) % 100
			if m[i] == 1 and din[i] >= 2 and not mud and hh >= 6 and hh < 9:
				t.put(x, y + 1, D[3])
			if m[i] == 0 and m[i + TW] == 1 and h < 24:
				t.put(x, y, blade)
				t.put(x, y + 1, pal["dot"])
			if m[i] == 0 and m[i - TW] == 1 and h < 16:
				t.put(x, y, blade)
				t.put(x, y - 1, blade)
	if o.get("dry", false) and not mud:   # crepe della terra secca
		for k in 2:
			var x: int = M + 2 + Pittore.ihash(seed, 40 + k) % maxi(1, W - 4)
			var y: int = M + 1 + Pittore.ihash(seed, 50 + k) % maxi(1, H - 2)
			for s in 5:
				if d_in.call(x, y) >= 2:
					t.put(x, y, D[3])
				x += 1
				y += Pittore.ihash(seed + s, 60 + k) % 3 - 1
	if o.get("studs", false):   # i tacchetti: coppie di buchetti dove si gira e si scatta
		for k in int(floor(W * H / 22.0)):
			var x2: int = Pittore.ihash(seed, 70 + k) % TW
			var y2: int = Pittore.ihash(seed, 90 + k) % TH
			if d_in.call(x2, y2) >= 2 and d_in.call(x2 + 2, y2) >= 2:
				t.put(x2, y2, D[2])
				t.put(x2 + 2, y2, D[2])
				if mud:
					t.put(x2 + 1, y2 + 1, D[3])
	return _fine(t, M)


## PWA: drySprite(W,H,seed,cols). Zona d'erba secca: ciuffi gialli (due pixel, la punta piu' chiara) fitti nel mezzo e sempre piu' radi verso fuori, a grumi: niente bordo netto.
func sprite_secco(W: int, H: int, seed: int, cols: Variant = null) -> Dictionary:
	var M: int = 1
	var B: Dictionary = blob_mask(W, H, M, seed, 1.3, 4)
	var m: PackedByteArray = B["m"]
	var TW: int = B["TW"]
	var TH: int = B["TH"]
	var din: PackedByteArray = blob_dist(B, 1)
	var t: Tela = Tela.new(TW, TH)
	var c: Array = cols if cols != null else [Pittore.c_mix(pal["grass"], "#b4a862", 0.48), Pittore.c_mix(pal["grass"], "#d2c785", 0.55), Pittore.c_mix(pal["grass"], "#a39857", 0.32)]
	for y in TH - 1:
		for x in TW:
			var i: int = y * TW + x
			if m[i] == 0:
				continue
			var d: int = din[i]
			var grumo: float = 0.5 + 0.5 * sin(x * 0.7 + seed) * sin(y * 1.1 + seed * 0.3)
			var pr: float = minf(1.0, d / 5.0) * (0.35 + 0.65 * grumo)
			var h: float = (Pittore.ihash(x + seed * 3, y + seed * 9) % 1000) / 1000.0
			if h < pr * 0.55:
				t.put(x, y, c[1] if h < pr * 0.2 else c[0])
				t.put(x, y + 1, c[2])
	return _fine(t, M)


## PWA: scuffSprite(W,H,seed,mud). Terra calpestata: piu' scura a grumi, con i segni dei tacchetti; con la pioggia e' fango con qualche riflesso.
func sprite_calpestato(W: int, H: int, seed: int, mud: bool) -> Dictionary:
	var cols: Array = ["#5c4731", "#6e5639", "#4a3826"] if mud else [Pittore.c_shade(pal["grass"], -0.13), Pittore.c_shade(pal["grass"], -0.06), Pittore.c_shade(pal["grass"], -0.2)]
	var s: Dictionary = sprite_secco(W, H, seed, cols)
	var im: Image = s["img"]
	var TW: int = s["TW"]
	var TH: int = s["TH"]
	var t: Tela = Tela.new(TW, TH)
	t.img = im
	for k in int(floor(W * H / 26.0)):
		var x: int = 1 + Pittore.ihash(seed, 70 + k) % maxi(1, TW - 4)
		var y: int = 1 + Pittore.ihash(seed, 90 + k) % maxi(1, TH - 2)
		t.rett(x, y, 1, 1, cols[2])
		t.rett(x + 2, y, 1, 1, cols[2])
	if mud:
		for k in 3:
			var x2: int = 2 + Pittore.ihash(seed, 120 + k) % maxi(1, TW - 5)
			var y2: int = 2 + Pittore.ihash(seed, 130 + k) % maxi(1, TH - 4)
			t.rett(x2, y2, 3, 1, "#4b5c68")
			t.rett(x2, y2, 1, 1, "#9fb6c8")
	s["tex"] = ImageTexture.create_from_image(im)
	return s


## PWA: puddleSprite(W,H,seed,muddy). Pozzanghera: riva bagnata, ombra della riva, acqua a due toni, riflessi a trattini, fili d'erba nell'acqua.
func sprite_pozzanghera(W: int, H: int, seed: int, muddy: bool) -> Dictionary:
	var M: int = 2
	var B: Dictionary = blob_mask(W, H, M, seed, 1.2, 3)
	var m: PackedByteArray = B["m"]
	var TW: int = B["TW"]
	var TH: int = B["TH"]
	var din: PackedByteArray = blob_dist(B, 1)
	var dout: PackedByteArray = blob_dist(B, 0)
	var t: Tela = Tela.new(TW, TH)
	var mx: Callable = func(k: String) -> String: return Pittore.c_mix(k, "#6b5636", 0.18) if muddy else k
	var SH: String = mx.call("#2a4d74")
	var WA: String = mx.call("#3f74ab")
	var W2: String = mx.call("#5a8fc4")
	var SL: String = mx.call("#8fc0e6")
	var HI: String = "#e4f3ff"
	var bank1: String = Pittore.c_shade(pal["grass"], -0.38)
	var bank2: String = Pittore.c_shade(pal["grass"], -0.2)
	var blade: String = Pittore.c_shade(pal["grass"], -0.1)
	var inside: Callable = func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < TW and y < TH and m[y * TW + x] == 1
	for y in TH:
		for x in TW:
			var i: int = y * TW + x
			var h: int = Pittore.ihash(x + seed * 13, y + seed * 29) % 100
			if m[i] == 0:
				if dout[i] == 1 and (h < 75 or inside.call(x, y - 1)):
					t.put(x, y, bank1)
				elif dout[i] == 2 and h < 35:
					t.put(x, y, bank2)   # riva: erba fradicia
				continue
			var col: String = WA
			if not inside.call(x, y - 1) or (din[i] == 2 and not inside.call(x, y - 2)):
				col = SH   # l'ombra della riva in alto
			elif not inside.call(x, y + 1):
				col = SL   # in basso l'acqua bassa prende la luce
			elif din[i] >= 2 and (y % 3 == 1) and h < 30:
				col = W2   # increspature
			t.put(x, y, col)
	for k in (3 if W > 26 else 2):   # riflessi del cielo: trattini chiari nella parte alta (il primo piu' lungo)
		for tt in 16:
			var x: int = M + 1 + Pittore.ihash(seed, 100 + k * 20 + tt) % maxi(1, W - 4)
			var y: int = M + 1 + Pittore.ihash(seed, 140 + k * 20 + tt) % maxi(1, Scena.ri(H * 0.6))
			if din[y * TW + x] >= 2 and inside.call(x + 3, y) and din[y * TW + x + 3] >= 2:
				t.put(x, y, HI)
				t.put(x + 1, y, HI)
				if k == 0:
					t.put(x + 2, y, HI)
					t.put(x + 3, y, SL)
				else:
					t.put(x + 2, y, SL)
				break
	for k in 3:   # fili d'erba che spuntano dall'acqua vicino alla riva
		for tt in 10:
			var x2: int = Pittore.ihash(seed, 200 + k * 10 + tt) % TW
			var y2: int = Pittore.ihash(seed, 240 + k * 10 + tt) % TH
			if inside.call(x2, y2) and din[y2 * TW + x2] == 2:
				t.put(x2, y2, bank1)
				t.put(x2, y2 - 1, blade)
				break
	return _fine(t, M, {"m": m, "din": din})


# ---------------------------------------------------------------- quali chiazze ha un campo

## PWA: wearSpots(V,w). Le chiazze di un campo con un po' d'erba: dipende dal club di casa e da quanto e' consumato.
func chiazze_usura(v: Dictionary, w: float) -> Array:
	var h: int = Js.hash_str("usura|" + _nome(v))
	var k: float = 0.55 + 0.75 * w
	var out: Array = []
	var add: Callable = func(kind: String, x: float, y: float, W: float, H: float, o: Dictionary = {}) -> void:
		out.append({"kind": kind, "x": x, "y": y, "W": maxi(4, Scena.ri(W * k)), "H": maxi(3, Scena.ri(H * k)), "seed": Pittore.ihash(h, out.size() + 1), "o": o})
	var j: Callable = func(i: int) -> float: return ((Pittore.ihash(h, i) % 100) / 100.0 - 0.5) * 1.6
	# zone secche nel corridoio tra le mete e davanti alle mete, poi la terra dove si gioca di piu'
	if w >= 0.3:
		add.call("dry", FIELD_L / 2.0 + j.call(1), MID + j.call(2), 64, 24)
		add.call("dry", EZ + 4.0 + j.call(3), MID + j.call(4), 30, 36)
		add.call("dry", FIELD_L - EZ - 4.0 + j.call(5), MID + j.call(6), 30, 36)
		for i in Scena.ri(4.0 * w):
			var q: int = Pittore.ihash(h, 300 + i)
			add.call("dry", EZ + 6.0 + (q % 520) / 10.0, 3.0 + ((q >> 10) % 310) / 10.0, 26 + (q >> 20) % 18, 12 + (q >> 24) % 8)
	add.call("soil", FIELD_L / 2.0 + j.call(7), MID + j.call(8), 30, 14, {"studs": 1, "dry": 1})
	add.call("soil", EZ + 2.2 + j.call(9) * 0.4, MID + j.call(10), 14, 30, {"studs": 1})
	add.call("soil", FIELD_L - EZ - 2.2 + j.call(11) * 0.4, MID + j.call(12), 14, 30, {"studs": 1})
	add.call("soil", EZ + 18.0 + j.call(13) * 0.5, MID + j.call(14) * 0.5, 14, 8, {"dry": 1})
	add.call("soil", FIELD_L - EZ - 18.0 + j.call(15) * 0.5, MID + j.call(16) * 0.5, 14, 8, {"dry": 1})
	for i in Scena.ri(10.0 * w):
		var q2: int = Pittore.ihash(h, i + 50)
		add.call("soil", EZ + 2.0 + (q2 % 600) / 10.0, 2.0 + ((q2 >> 10) % 330) / 10.0, 5 + (q2 >> 4) % 8, 3 + (q2 >> 20) % 4, {"dry": (q2 >> 8) & 1})
	return out


## PWA: dirtSpots(V,cover). Campo di terra: zone calpestate dove si gioca di piu' (corridoio centrale, davanti alle mete, sui brick).
func chiazze_terra(v: Dictionary) -> Array:
	var h: int = Js.hash_str("terra|" + _nome(v))
	var out: Array = []
	var add: Callable = func(x: float, y: float, W: int, H: int) -> void:
		out.append({"kind": "scuff", "x": x, "y": y, "W": W, "H": H, "seed": Pittore.ihash(h, out.size() + 1), "o": {}})
	add.call(FIELD_L / 2.0, MID, 70, 26)
	add.call(EZ + 3.0, MID, 26, 40)
	add.call(FIELD_L - EZ - 3.0, MID, 26, 40)
	add.call(EZ + 18.0, MID, 24, 12)
	add.call(FIELD_L - EZ - 18.0, MID, 24, 12)
	for i in 5:
		var q: int = Pittore.ihash(h, 400 + i)
		add.call(EZ + 8.0 + (q % 480) / 10.0, MID + ((q >> 10) % 160) / 10.0 - 8.0, 22 + (q >> 20) % 20, 10 + (q >> 25) % 6)
	return out


static func _nome(v: Dictionary) -> String:
	if Js.vero(v.get("home")):
		return str(v["home"])
	return str(v["ev"]) if Js.vero(v.get("ev")) else ""


## PWA: pradoSprite(sp,wx). Lo sprite di una chiazza (con memoria).
func sprite_prato(sp: Dictionary, wx: int) -> Dictionary:
	var o: Dictionary = sp["o"]
	# la chiave della PWA non ha «muddy» ne' il colore dei ciuffi: la stessa pozzanghera restava fangosa (o no) se si cambiava campo con lo stesso club (difetto P-02, docs/DIFFERENZE-NOTE.md)
	var chiave: String = "%s|%d|%d|%d|%s|%s|%d|%d|%d" % [sp["kind"], sp["W"], sp["H"], sp["seed"], pal["grass"], pal["dot"], wx, 1 if Js.vero(o.get("studs")) else 0, 1 if Js.vero(o.get("muddy")) else 0]
	var s: Variant = _spr.get(chiave)
	if s != null:
		return s
	match sp["kind"]:
		"dry":
			s = sprite_secco(sp["W"], sp["H"], sp["seed"])
		"pud":
			s = sprite_pozzanghera(sp["W"], sp["H"], sp["seed"], Js.vero(o.get("muddy")))
		"scuff":
			s = sprite_calpestato(sp["W"], sp["H"], sp["seed"], wx == 1)
		_:
			s = sprite_terra(sp["W"], sp["H"], sp["seed"], {"studs": o.get("studs"), "dry": Js.vero(o.get("dry")) and wx != 1, "mud": wx == 1, "snow": wx == 2})
	if _spr.size() > 160:
		_spr.clear()
	_spr[chiave] = s
	return s


# ---------------------------------------------------------------- disegno

func _blit(s: Dictionary, x: float, y: float) -> void:
	p.immagine(s["tex"], Scena.ri(x - s["TW"] / 2.0), Scena.ri(y - s["TH"] / 2.0))


## PWA: drawWear(). Prato consumato: zone secche, zolle e fango (con la neve si vede tutto, solo piu' chiaro).
func usura(g: StatoPartita, v: Dictionary) -> void:
	var w: float = Stadio.field_wear(g, v)
	var wx: int = int(g.wx)
	var fk: int = Stadio.field_kind(g, v)
	if w < 0.2:
		return
	var chiave: String = "%s|%s|%d|%d|%d" % [_nome_o_vuoto(v, "home"), _nome_o_vuoto(v, "ev"), Scena.ri(w * 20.0), fk, Scena.ri(Stadio.turf_cover(v) * 20.0)]
	if chiave != _usura_chiave:
		_usura_chiave = chiave
		_usura_lista = chiazze_terra(v) if fk == 0 else chiazze_usura(v, w)
	for sp in _usura_lista:
		var x: int = cam.sxw(sp["x"])
		if x < -60 or x > cam.vw + 60:
			continue
		_blit(sprite_prato(sp, wx), x, cam.syw(sp["y"]))
	if w >= 0.6 and wx != 2:
		erbacce(v)


static func _nome_o_vuoto(v: Dictionary, k: String) -> String:
	return str(v[k]) if Js.vero(v.get(k)) else ""


## PWA: drawWeeds(). Campi comunali: margherite e trifoglio lungo i bordi, dove si corre poco.
func erbacce(v: Dictionary) -> void:
	var h0: int = Js.hash_str("fiori|" + (str(v["home"]) if Js.vero(v.get("home")) else ""))
	for i in 34:
		var q: int = Pittore.ihash(h0, i)
		var side: int = q & 1
		var wxm: float = EZ + ((q >> 1) % 640) / 10.0
		var wy: float = FIELD_W - 0.4 - ((q >> 12) % 25) / 10.0 if side == 1 else 0.4 + ((q >> 12) % 25) / 10.0
		var x: int = cam.sxw(wxm)
		var y: int = cam.syw(wy)
		if x < -3 or x > cam.vw + 3:
			continue
		if (q >> 20) % 3 != 0:   # margherita
			p.px(x, y - 1, 1, 1, "#f6f6ee")
			p.px(x - 1, y, 3, 1, "#f6f6ee")
			p.px(x, y + 1, 1, 1, "#f6f6ee")
			p.px(x, y, 1, 1, "#f2c230" if ((q >> 22) & 1) == 1 else "#e8b52a")
		else:   # trifoglio
			var c: String = Pittore.c_shade(pal["grass"], -0.22)
			p.px(x - 1, y, 2, 1, c)
			p.px(x, y - 1, 2, 1, c)


## PWA: drawPuddles(). Pioggia: le pozzanghere. parte: 0 tutto, 1 solo le pozzanghere, 2 solo i cerchi delle gocce (che cambiano a ogni fotogramma: li disegna un nodo a parte).
func pozzanghere(g: StatoPartita, v: Dictionary, parte: int = 0) -> void:
	var lv: int = Stadio.vn_lv(v)
	var w: float = Stadio.field_wear(g, v)
	var chiave: String = "%s|%s|%d" % [_nome_o_vuoto(v, "home"), _nome_o_vuoto(v, "ev"), lv]
	if chiave != _pozze_chiave:
		_pozze_chiave = chiave
		var h0: int = Js.hash_str("pozze|" + _nome(v))
		_pozze_lista = []
		var n: int = [6, 5, 4, 3, 2, 2][lv] + (h0 % 2)   # i campi comunali drenano peggio
		for i in n:
			var h: int = Pittore.ihash(h0, i)
			_pozze_lista.append({"kind": "pud", "x": 6.0 + (h % 880) / 10.0, "y": 4.0 + ((h >> 11) % 290) / 10.0, "W": 20 + (h >> 5) % 22, "H": 8 + (h >> 17) % 7, "seed": h, "o": {"muddy": w > 0.5}})
	for i in _pozze_lista.size():
		var pz: Dictionary = _pozze_lista[i]
		var x: int = cam.sxw(pz["x"])
		var y: int = cam.syw(pz["y"])
		if x < -30 or x > cam.vw + 30:
			continue
		var s: Dictionary = sprite_prato(pz, 1)
		var ox: int = Scena.ri(x - s["TW"] / 2.0)
		var oy: int = Scena.ri(y - s["TH"] / 2.0)
		if parte != 2:
			p.immagine(s["tex"], ox, oy)
		if parte == 1:
			continue
		for r in 2:   # cerchi delle gocce: un punto, una crocetta, un anello, solo dentro l'acqua
			var t: float = float(g.tick) * 1.4 + i * 0.37 + r * 0.53
			var cyc: int = int(floor(t))
			var f: float = t - cyc
			if f > 0.6:
				continue
			var cx: int = -1
			var cy: int = -1
			for k in 8:
				var q: int = Pittore.ihash(i * 17 + r + k * 3, cyc)
				var qx: int = q % int(s["TW"])
				var qy: int = (q >> 10) % int(s["TH"])
				var jj: int = qy * int(s["TW"]) + qx
				if (s["m"] as PackedByteArray)[jj] == 1 and (s["din"] as PackedByteArray)[jj] >= 3:
					cx = qx
					cy = qy
					break
			if cx < 0:
				continue
			var dots: Array = [[0, 0]] if f < 0.18 else ([[-1, 0], [1, 0], [0, -1], [0, 1]] if f < 0.38 else [[-2, 0], [2, 0], [-1, -1], [1, -1], [-1, 1], [1, 1]])
			var col: String = "#d8edff" if f < 0.38 else "#a9cdeb"
			for d in dots:
				var a: int = cx + d[0]
				var b: int = cy + d[1]
				if a >= 0 and b >= 0 and a < int(s["TW"]) and b < int(s["TH"]) and (s["m"] as PackedByteArray)[b * int(s["TW"]) + a] == 1:
					p.px(ox + a, oy + b, 1, 1, col)


## PWA: standShadow(y0,x0,x1). Con il sole, l'ombra della tribuna sul bordo lontano del campo.
func ombra_tribuna(g: StatoPartita, v: Dictionary, y0: int) -> void:
	var lv: int = Stadio.vn_lv(v)
	if int(g.wx) != 0 or lv < 3:
		return
	var d: int = Scena.ri((2.4 if lv >= 5 else (1.8 if lv >= 4 else 1.1)) * cam.s)
	p.px(0, y0, cam.vw, d, "rgba(16,28,52,.13)")
	var x: int = -posmod(cam.cx, 6)
	while x < cam.vw:
		p.px(x + (Pittore.ihash(int(floor((x + cam.cx) / 6.0)), 1) % 3), y0 + d, 3, 1, "rgba(16,28,52,.08)")   # bordo dell'ombra sfrangiato: il profilo della tribuna
		x += 6


# ---------------------------------------------------------------- centrocampo

## PWA: drawCenterMark(). A centrocampo lo stemma della squadra di casa (in campo neutro il nome della manifestazione).
func centro_campo(g: StatoPartita, v: Dictionary) -> void:
	if not g.in_match or g.drill != null:
		return
	var cx: int = cam.sxw(FIELD_L / 2.0)
	var cy: int = cam.syw(MID)
	if Js.vero(v.get("ev")):   # campo neutro: disco con il nome della manifestazione
		var r: int = Scena.ri(6.0 * cam.s)
		p.pell(cx, cy, r, r, "rgba(255,210,63,.16)")
		p.pring(cx, cy, r, r, "rgba(246,248,242,.45)", 1)
		p.pring(cx, cy, r - 3, r - 3, "rgba(246,248,242,.25)", 1)
		p.ptext(str(v["ev"]), cx, cy - 4, {"f": "p", "c": "rgba(255,255,255,.6)", "o": false})
		return
	if Js.vero(v.get("home")):
		var fk: int = Stadio.field_kind(g, v)
		var a: float = (0.66 if fk == 0 else (0.72 if fk == 1 else 0.78)) * (0.75 if int(g.wx) == 2 else 1.0)
		stemma_dipinto(cx, cy, Scena.ri(10.0 * cam.s), v["home"], a, false)   # largo 10 m, a colori su ogni tipo di campo (sui campi poveri un po' sbiadito)


## PWA: crestPieces(cv). Pezzi staccati dello stemma (pixel pieni collegati in croce; i granelli sotto i 6 pixel non contano).
static func pezzi_stemma(img: Image) -> int:
	var W: int = img.get_width()
	var d: PackedByteArray = img.get_data()
	var visto: PackedByteArray = PackedByteArray()
	visto.resize(W * W)
	var n: int = 0
	for q in W * W:
		if visto[q] == 1 or d[q * 4 + 3] < 128:
			continue
		var sz: int = 0
		var st: Array = [q]
		visto[q] = 1
		while not st.is_empty():
			var k: int = st.pop_back()
			var i: int = k % W
			var j: int = k / W
			sz += 1
			for m in [k - 1 if i > 0 else -1, k + 1 if i < W - 1 else -1, k - W if j > 0 else -1, k + W if j < W - 1 else -1]:
				if m >= 0 and visto[m] == 0 and d[m * 4 + 3] >= 128:
					visto[m] = 1
					st.append(m)
		if sz >= 6:
			n += 1
	return n


## PWA: crestPaint(cx,cy,w,name,a,chalk). Stemma dipinto: pieno, a colori su ogni tipo di campo (chalk: solo la sagoma chiara, non usato in partita). Il bordo di vernice bianca va
## solo attorno agli stemmi fatti di un pezzo (il tridente, la testa di cavallo, il sole): attorno a quelli fatti di pezzi staccati (stelle e strisce di una bandiera, lettere) appesantiva.
func stemma_dipinto(cx: float, cy: float, w: float, nome: Variant, alfa: float, chalk: bool) -> void:
	var size: int = maxi(4, int(Js.arrotonda(w)))
	var chiave: String = "%s|%d|%d|%s|-1" % [str(nome), size, 1 if chalk else 0, pal["line"]]
	if chiave != _stemma_chiave and zoom_in_corso and not _stemma.is_empty():
		var tw: int = size + 4
		p.immagine_scalata(_stemma["tex"], Scena.ri(cx) - (tw >> 1), Scena.ri(cy) - (tw >> 1), tw, tw, alfa)
		return
	if chiave != _stemma_chiave:
		_stemma_chiave = chiave
		var W: int = size + 4
		var reg: RegistroDisegno = RegistroDisegno.new()
		IdentitaClub.disegna(Pittore.new(reg), W / 2.0, W / 2.0, size, nome, 1.0)
		var base: Image = Image.create_empty(W, W, false, Image.FORMAT_RGBA8)
		for i in reg.rett.size():
			var r: Rect2 = reg.rett[i]
			var ri_: Rect2i = Rect2i(int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)).intersection(Rect2i(0, 0, W, W))
			if ri_.size.x > 0 and ri_.size.y > 0:
				base.fill_rect(ri_, reg.colori[i])
		var parti: int = pezzi_stemma(base)
		var o: Image = Image.create_empty(W, W, false, Image.FORMAT_RGBA8)
		var tutto: Rect2i = Rect2i(0, 0, W, W)
		if not chalk and parti <= CREST_RIM_MAX:   # bordo di vernice bianca: la sagoma dello stemma spostata di un pixel nelle quattro direzioni
			var sagoma: Image = Image.create_empty(W, W, false, Image.FORMAT_RGBA8)
			sagoma.fill(Pittore.colore(pal["line"]))
			for dxy in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				o.blit_rect_mask(sagoma, base, tutto, dxy)
		if chalk:
			var gesso: Image = Image.create_empty(W, W, false, Image.FORMAT_RGBA8)
			gesso.fill(Pittore.colore(Pittore.c_mix(pal["line"], pal["grass"], 0.35)))
			var solo: Image = Image.create_empty(W, W, false, Image.FORMAT_RGBA8)
			solo.blit_rect_mask(gesso, base, tutto, Vector2i.ZERO)
			base = solo
		o.blit_rect_mask(base, base, tutto, Vector2i.ZERO)   # lo stemma sopra il bordo
		_stemma = {"img": o, "tex": ImageTexture.create_from_image(o), "W": W}
	var tex: Texture2D = _stemma["tex"]
	p.immagine(tex, Scena.ri(cx) - (int(_stemma["W"]) >> 1), Scena.ri(cy) - (int(_stemma["W"]) >> 1), alfa)
