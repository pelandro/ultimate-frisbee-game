class_name TuffoTitolo
extends Control
## Il giocatore che prende il disco dell'insegna (PWA: 20-ui/28-titolo-tuffo.js). Entra di corsa da sinistra, si tuffa in salita e prende al volo il disco sotto l'insegna,
## poi resta fermo in quella posa, come un manifesto; le volte dopo (e con «riduci animazioni») la scena e' gia' ferma. Il giocatore e' quello delle scene laterali (Atleta).
## Questo nodo sta sopra il velo del menu; l'ombra e la luce (`Prato`) stanno sul campo, sotto il velo. Si lavora in pixel del gioco, come la PWA.

const WHO: Dictionary = {"t": 0, "look": {"hair": "#2b1b10", "skin": "#d9a57c", "style": 1, "hs": 1, "bw": 1, "hd": 1}}
## Rossa come l'omino dell'icona (non quella del campo, che e' blu).
const KIT: Dictionary = {"shirt": "#e23b3b", "shorts": "#1f2740", "socks": "#e23b3b", "shoe": "#18202e"}
const MIN_H: float = 40.0     # TD_MINH: spazio minimo tra insegna e pulsanti
const ROT: float = 1.0        # TD_ROT: inclinazione del tuffo
const LEAP: float = 0.62      # TD_LEAP: durata del volo in secondi
const TILT: float = -6.0      # TD_TILT: inclinazione del disco preso
const STK: float = 2.0        # TD_STK: bordo da adesivo
const Z: int = 4              # TD_Z: grandezza del pixel dell'omino
const DISCO_Z: int = 10       # TD_DISC: larghezza del disco in pixel grossi
## PWA: SK_FLY2 (03-stacchi.js): in volo con la mano lontana tesa avanti.
const BRACCIA_VOLO: Array = [[[-0.08, -0.48], [-0.04, -1.04], [0.0, -1.6]], [[0.08, -0.48], [0.36, -0.56], [0.6, -0.74]]]

## La scena si e' gia' vista: le volte dopo e' ferma (PWA: TDS.done resta in memoria).
static var vista: bool = false

var t: float = 0.0
var fatto: bool = false
var _dopo: float = 0.0
var _da: Variant = null      # dove fluttuava il disco quando la scena e' cominciata (pixel del gioco)
var _insegna: InsegnaTitolo
var _sotto: Control          # chi sta sotto l'insegna (la griglia dei pulsanti)
var _atleta: Atleta = Atleta.new()
var _prato: Prato
var _figura: Dictionary = {}   # la figura da disegnare in questo fotogramma


class Prato:
	extends Control
	## L'ombra a pixel del giocatore e, a presa fatta, la luce dietro il disco: stanno nel campo, sotto il velo.

	var pxs: float = 1.0
	var ombra: Variant = null     # [x, y, raggio x, raggio y]
	var luce: Variant = null      # [x, y, raggio]
	var _alone: GradientTexture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1.0, 0.97, 0.84, 0.45))
		g.set_color(1, Color(1.0, 0.97, 0.84, 0.0))
		_alone = GradientTexture2D.new()
		_alone.gradient = g
		_alone.fill = GradientTexture2D.FILL_RADIAL
		_alone.fill_from = Vector2(0.5, 0.5)
		_alone.fill_to = Vector2(1.0, 0.5)
		_alone.width = 128
		_alone.height = 128

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(pxs, pxs))
		if luce != null:
			var r: float = luce[2]
			draw_texture_rect(_alone, Rect2(luce[0] - r, luce[1] - r, r * 2.0, r * 2.0), false)
		if ombra != null:
			var ry: int = int(ombra[3])
			for riga in range(-ry, ry + 1):   # ellisse a righe, come pell
				var mezza: float = floorf(ombra[2] * sqrt(maxf(0.0, 1.0 - pow(float(riga) / (ry + 0.5), 2.0))))
				draw_rect(Rect2(ombra[0] - mezza, ombra[1] + riga, mezza * 2.0 + 1.0, 1.0), Color(20 / 255.0, 40 / 255.0, 20 / 255.0, 0.35))


func _init(insegna: InsegnaTitolo, sotto: Control) -> void:
	_insegna = insegna
	_sotto = sotto
	_atleta.z_fisso = Z
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prato = Prato.new()
	_prato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fatto = vista or Animazioni.ridotto()


## Dove va l'ombra: nello sfondo, prima del velo.
func prato() -> Control:
	return _prato


func _process(delta: float) -> void:
	avanza(minf(delta, 0.05))


static func posa_volo(tuffo: bool) -> Dictionary:
	var d: Dictionary = Atleta.SK_FLY.duplicate(true)
	d["A"] = BRACCIA_VOLO.duplicate(true)
	d["ch"] = 0
	if tuffo:
		d["dv"] = true
	return d


## Quante unita' dell'interfaccia e' grande un pixel del gioco (PWA: tdK = PXS / DPR). L'ingrandimento intero si decide sui pixel veri dello schermo, non sulle unita' logiche:
## altrimenti sui telefoni il giocatore e il disco vengono piu' grandi e il disco gli copre la testa.
func pixel_di_gioco() -> float:
	if size.y < 1.0:
		return 1.0
	var scala: float = get_viewport().get_final_transform().get_scale().y if is_inside_tree() else 1.0
	if scala <= 0.0:
		scala = 1.0
	return float(SchermoPixel.calcola(int(size.x * scala), int(size.y * scala))["pxs"]) / scala


## PWA: drawTitleDive(dt). Un passo della scena: calcola dove stanno giocatore e disco.
func avanza(dt: float) -> void:
	var pxs: float = pixel_di_gioco()
	_prato.pxs = pxs
	var y0: float = (_insegna.global_position.y + _insegna.fondo_targa()) / pxs
	var y1: float = _sotto.global_position.y / pxs
	var banda: float = y1 - y0
	if banda < MIN_H:   # non c'e' spazio: il disco continua a fluttuare sotto l'insegna
		_figura = {}
		_prato.ombra = null
		_prato.luce = null
		_insegna.lascia_disco()
		_ridisegna()
		return
	var largo_disco: float = DISCO_Z * Z
	if _da == null:
		_da = _insegna.centro_disco() / pxs
	var riposo: Vector2 = Vector2((_insegna.global_position.x + _insegna.size.x / 2.0) / pxs, y0 + 8.0 / pxs + largo_disco / 4.0)
	# posa finale (tdFinal): la mano sul bordo del disco, il resto del corpo scende verso sinistra
	var hu: float = Js.arrotonda(clampf(banda * 0.46, 24.0, 52.0))
	var w: float = largo_disco / 2.0
	var presa: Vector2 = Vector2(riposo.x + w * 0.4, riposo.y)
	var h: Dictionary = Atleta.hand_pos(0.0, 0.0, 0.0, 1, ROT, hu, posa_volo(false))
	var asse: Vector2 = Vector2(sin(ROT), -cos(ROT))
	var e: float = 1.0 / Vector2(asse.x / w, asse.y / (w * 0.4)).length()
	var anca: Vector2 = presa - Vector2(h["x"], h["y"]) - asse * e
	var terra: float = Js.arrotonda(y1 - 2.0)
	var fx: float = anca.x
	var fhip: float = (terra - anca.y) / hu
	if not fatto:
		t += dt
	var larghezza: float = size.x / pxs
	var xr: float = fx - hu * 1.7
	var x0: float = -hu * 1.5
	var corsa: float = clampf((xr - x0) / (larghezza * 0.36), 1.0, 2.0)
	if t >= corsa + LEAP and not fatto:
		fatto = true
		_dopo = 0.0
	if fatto:
		_dopo += dt
		vista = true
	var adesivo: float = 0.0
	if fatto:
		adesivo = 1.0 if (t < 0.01 or Animazioni.ridotto()) else clampf(_dopo / 0.18, 0.0, 1.0)
	var x: float = fx
	var hip: float = fhip
	var posa: Variant = posa_volo(true)
	var rot: float = ROT
	var disco: Vector2 = presa
	var linee: bool = false
	if not fatto:
		var kd: float = Atleta.ease_io(clampf(t / (corsa + LEAP), 0.0, 1.0))
		disco = (_da as Vector2).lerp(presa, kd) - Vector2(0.0, sin(PI * kd) * hu * 0.25)
		if t < corsa:
			x = x0 + (xr - x0) * (t / corsa)
			hip = 0.92
			posa = "run"
			rot = 0.15
		else:   # stacco come nel tuffo laterale (diveMo): carica sul ginocchio, spinta e volo verso il disco
			var v: float = t - corsa
			var kx: float = clampf(v / LEAP, 0.0, 1.0)
			x = xr + (fx - xr) * (1.0 - (1.0 - kx) * (1.0 - kx))
			if v < Atleta.DV_LOAD:
				var a: float = Atleta.ease_io(v / Atleta.DV_LOAD)
				posa = Atleta.sk_mix(Atleta.skel_of("run", t * 13.0), Atleta.SK_LOAD, a)
				hip = 0.92 - 0.24 * a
				rot = 0.15 + 0.17 * a
			elif v < Atleta.DV_PUSH:
				var b: float = Atleta.ease_io((v - Atleta.DV_LOAD) / (Atleta.DV_PUSH - Atleta.DV_LOAD))
				posa = Atleta.sk_mix(Atleta.SK_LOAD, Atleta.SK_PUSH, b)
				hip = 0.68 + 0.12 * b
				rot = 0.32 + 0.5 * b
			else:
				var c: float = Atleta.ease_io(clampf((v - Atleta.DV_PUSH) / (LEAP - Atleta.DV_PUSH), 0.0, 1.0))
				posa = Atleta.sk_mix(Atleta.SK_PUSH, posa_volo(false), c)
				hip = 0.8 + (fhip - 0.8) * c
				rot = 0.82 + (ROT - 0.82) * c
				linee = true
	_prato.ombra = [Js.arrotonda(x + hu * 0.1), terra, Js.arrotonda(hu * (0.55 if (posa is String) else (1.1 if fatto else 1.0))), maxf(2.0, Js.arrotonda(hu * 0.1))]
	_prato.luce = [presa.x, presa.y, hu * 3.2] if fatto else null
	var chiave: Array = [x, hip, rot, hu, adesivo, 0.0 if fatto else t]
	if _figura.get("chiave") != chiave or _figura.get("pxs") != pxs:
		var passi: float = 0.0 if fatto else t * 13.0   # passi piu' fitti: la corsa e' lenta ma le gambe non rallentano
		var im: Dictionary = _atleta.rasterizza([KIT, KIT], 1, posa, rot, passi, hu, false, WHO)
		var img: Image = im["img"]
		var c0: int = im["c0"]
		var n: int = im["n"]
		_figura = {"chiave": chiave, "pxs": pxs, "tex": ImageTexture.create_from_image(img), "sagoma": ImageTexture.create_from_image(_sagoma(img)) if adesivo > 0.0 else null,
			"rect": Rect2(Js.arrotonda(x) - c0 * Z, Js.arrotonda(terra - hip * hu) - c0 * Z, n * Z, n * Z), "adesivo": adesivo,
			"a_terra": null if adesivo > 0.0 else [x, terra, hip, hu],
			"linee": [x - Js.arrotonda(hu * 0.8), terra - hip * hu, hu] if linee else null}
	_insegna.tieni_disco(disco * pxs, largo_disco * pxs, TILT, maxf(1.0, Js.arrotonda(STK * adesivo)) * pxs if adesivo > 0.0 else 0.0)
	_ridisegna()


func _ridisegna() -> void:
	queue_redraw()
	_prato.queue_redraw()


static func _sagoma(img: Image) -> Image:
	var out: Image = img.duplicate()
	for y in out.get_height():
		for x in out.get_width():
			var c: Color = out.get_pixel(x, y)
			out.set_pixel(x, y, Color(1, 1, 1, c.a))
	return out


func _draw() -> void:
	if _figura.is_empty():
		return
	var pxs: float = _figura["pxs"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pxs, pxs))
	var linee: Variant = _figura["linee"]
	if linee != null:   # linee di velocita' dietro al giocatore (tdLines)
		var hu: float = linee[2]
		for i in 5:
			var lungo: float = Js.arrotonda(hu * 1.3 * (0.5 + ((i * 37) % 10) / 14.0))
			draw_rect(Rect2(linee[0] - lungo, Js.arrotonda(linee[1] - hu * 0.5 + i * hu * 0.22), lungo, 1), Color(1, 1, 1, 0.45))
	var a_terra: Variant = _figura["a_terra"]
	if a_terra != null:   # l'ombra dell'omino in corsa (PWA: athlete senza noSh)
		var k: float = clampf(1.0 - (a_terra[2] - 0.9) * 0.25, 0.45, 1.0)
		var cx: float = Js.arrotonda(a_terra[0])
		var cy: float = Js.arrotonda(a_terra[1] + a_terra[3] * 0.04)
		var rx: float = Js.arrotonda(a_terra[3] * 0.6 * k)
		var ry: int = maxi(2, int(Js.arrotonda(a_terra[3] * 0.1 * k)))
		for riga in range(-ry, ry + 1):
			var mezza: float = floorf(rx * sqrt(maxf(0.0, 1.0 - pow(float(riga) / (ry + 0.5), 2.0))))
			draw_rect(Rect2(cx - mezza, cy + riga, mezza * 2.0 + 1.0, 1.0), Color(40 / 255.0, 70 / 255.0, 30 / 255.0, 0.38))
	var r: Rect2 = _figura["rect"]
	if _figura["sagoma"] != null:   # adesivo: ombra spostata e bordo bianco
		var s: Texture2D = _figura["sagoma"]
		var raggio: int = maxi(1, int(Js.arrotonda(STK * float(_figura["adesivo"]))))
		draw_texture_rect(s, Rect2(r.position + Vector2(raggio + 2, raggio + 2), r.size), false, Color(10 / 255.0, 20 / 255.0, 40 / 255.0, 0.45))
		for a in range(-raggio, raggio + 1):
			for b in range(-raggio, raggio + 1):
				if (a != 0 or b != 0) and a * a + b * b <= raggio * raggio + 1:
					draw_texture_rect(s, Rect2(r.position + Vector2(a, b), r.size), false)
	draw_texture_rect(_figura["tex"], r, false)
