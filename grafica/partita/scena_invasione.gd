class_name ScenaInvasione
extends RefCounted
## Coreografia nello stesso spazio del campo. Corre con le pose di gioco e usa il tuffo originale.

const DURATA_CORSA: float = 4.65
const DURATA: float = DURATA_CORSA + 2.6
const SGOMBERO: float = 0.9
const VIA_LIBERA: float = 1.9
const AL_VOLO: float = 0.34
const TIFOSO: Dictionary = {"hair": "#71402e", "skin": "#dca87f", "style": 2, "hs": 1, "bw": 1, "hd": 1}
const GUARDIA: Dictionary = {"hair": "#201d28", "skin": "#b78867", "style": 1, "hs": 1, "bw": 1, "hd": 1}
const DIVISA_TIFOSO: Dictionary = {"shirt": "#dca87f", "shorts": "#e9c252", "socks": "#e9c252", "shoe": "#242439"}
const DIVISA_GUARDIA: Dictionary = {"shirt": "#222333", "shorts": "#20202d", "socks": "#252637", "shoe": "#13131c"}
const PERCORSO: Array[Vector2] = [Vector2(-12, -3), Vector2(-11, 4), Vector2(-5, 11), Vector2(1, 7), Vector2(10, 12)]
const PASSI: Array[float] = [0.0, 0.75, 1.53, 2.26, DURATA_CORSA]

var centro: float = 50.0
var lato: float = 1.0
var t: float = 0.0
var lancio: float = -1.0
var impatto: float = -1.0
var premio: bool = false
var origine_disco: Vector2
var _arrivo_disco: Vector2


func _init(portatore: Vector2, segno: float) -> void:
	centro = clampf(portatore.x, 16.0, Campo.FIELD_L - 16.0)
	lato = segno
	origine_disco = portatore


func punto(dx: float, y: float) -> Vector2:
	return Vector2(centro + dx, y if lato > 0 else Campo.FIELD_W - y)


func tifoso(ora: float) -> Vector2:
	for i in range(1, PASSI.size()):
		if ora < PASSI[i]:
			var v: Vector2 = PERCORSO[i - 1].lerp(PERCORSO[i], inverse_lerp(PASSI[i - 1], PASSI[i], ora))
			return punto(v.x, v.y)
	return punto(PERCORSO[-1].x, PERCORSO[-1].y)


func fine_corsa() -> float:
	return impatto if impatto >= 0.0 else DURATA_CORSA


func pronto() -> bool:
	return lancio < 0.0 and t >= VIA_LIBERA and t < DURATA_CORSA - AL_VOLO


func lancia(mira: Vector2) -> bool:
	if not pronto():
		return false
	lancio = t
	var arrivo: Vector2 = tifoso(t + AL_VOLO)
	var colpisce: bool = mira.distance_to(arrivo) <= 3.5 or mira.distance_to(tifoso(t)) <= 3.5
	impatto = t + AL_VOLO if colpisce else -1.0
	_arrivo_disco = arrivo if colpisce else mira
	return true


func bersaglio_lancio() -> Vector2:
	return _arrivo_disco


func sta_lanciando() -> bool:
	return lancio >= 0.0 and t < lancio + AL_VOLO


func finita() -> bool:
	return t >= fine_corsa() + DURATA - DURATA_CORSA


func disegna(omini: DisegnoOmini, cam: CameraPartita) -> void:
	var p: Pittore = omini.p
	var fermata: float = fine_corsa()
	var dopo: float = maxf(0.0, t - fermata)
	var a_terra: bool = t >= fermata
	var fine: Vector2 = tifoso(fermata)
	var uscita: Vector2 = Vector2(fine.x + 2.0, punto(0, -4.0).y)
	var rimozione: float = clampf((dopo - SGOMBERO) / 1.45, 0.0, 1.0)
	var pos: Vector2 = fine.lerp(uscita, rimozione) if a_terra else tifoso(t)
	var primo: Vector2 = punto(-14, -4).lerp(punto(-6.5, 8), clampf((t - 0.22) / 1.16, 0.0, 1.0))
	if t > 1.38:
		primo = punto(-6.5, 8).lerp(punto(-2.2, 8.6), clampf((t - 1.38) / 0.37, 0.0, 1.0))
	if t > 1.9:
		primo = primo.lerp(pos + Vector2(-3.0, 0.0), clampf((t - 1.9) / (maxf(0.8, fermata - 1.9) + 0.3), 0.0, 1.0))
	var arresto: Vector2 = tifoso(DURATA_CORSA)
	var secondo: Vector2 = punto(19, -5).lerp(arresto + Vector2(1.0, -0.5 * lato), clampf((minf(t, fermata) - 1.05) / (DURATA_CORSA - 1.05), 0.0, 1.0))
	var terzo: Vector2 = punto(-9, -5).lerp(arresto + Vector2(0, -1.8 * lato), clampf((minf(t, fermata) - 1.15) / (DURATA_CORSA - 0.65), 0.0, 1.0))
	if a_terra:
		secondo = secondo.lerp(fine + Vector2(1.0, -0.5 * lato), clampf(dopo / 0.46, 0.0, 1.0))
		terzo = terzo.lerp(fine + Vector2(0, -1.8 * lato), clampf(dopo / 0.65, 0.0, 1.0))
	_figura(omini, cam, primo, DIVISA_GUARDIA, GUARDIA, 1, t < 1.38 or t > 1.9, "run", t >= 1.38 and t < 1.9, 2.0)
	_figura(omini, cam, secondo.lerp(uscita + Vector2(1, 0), rimozione), DIVISA_GUARDIA, GUARDIA, -1, not a_terra or dopo < 0.46 or rimozione > 0, "run", impatto < 0 and t >= fermata - 0.22 and dopo < 0.42, 2.0)
	_figura(omini, cam, pos, DIVISA_TIFOSO, TIFOSO, 1 if a_terra or t >= 1.25 else -1, not a_terra, "reach" if impatto >= 0 else "run", a_terra, 5.0 if rimozione > 0 else 0.0)
	if t >= 0.9:
		_figura(omini, cam, terzo.lerp(uscita + Vector2(-0.9, 1.0), rimozione), DIVISA_GUARDIA, GUARDIA, 1, not a_terra or dopo < 0.65 or rimozione > 0, "run", false)
	if lancio >= 0.0 and t < lancio + AL_VOLO + 0.45:
		var u: float = clampf((t - lancio) / AL_VOLO, 0.0, 1.0)
		var d: Vector2 = origine_disco.lerp(_arrivo_disco, u)
		var altezza: float = lerpf(11.0, 17.0, u) + 7.0 * sin(u * PI)
		var atterraggio: float = maxf(0.0, t - lancio - AL_VOLO)
		if atterraggio > 0.0:
			d += Vector2(4.0, 1.2) * atterraggio
			altezza = maxf(0.0, 17.0 - 57.0 * atterraggio)
		omini.pdisc_sprite(cam.sxw(d.x), cam.syw(d.y) - altezza, t * 10.0, 1, 0, false)
		if impatto >= 0.0 and a_terra and dopo < 0.3:
			var ix: int = cam.sxw(fine.x)
			var iy: int = cam.syw(fine.y) - 17
			p.pline(ix - 5, iy, ix + 5, iy, "#ffd23f")
			p.pline(ix, iy - 4, ix, iy + 4, "#fff5c3")

	if pronto():
		Esultanze.fumetto(p, cam, "Passa!", cam.sxw(pos.x), cam.syw(pos.y) - 24, t - VIA_LIBERA)


static func disegna_premio(p: Pittore, cam: CameraPartita) -> void:
	var testo: String = "Skin Tifoso sbloccata!"
	var font: String = "P" if Pittore.ptw(testo, "P") + 24 <= cam.vw else "p"
	var w: int = Pittore.ptw(testo, font) + 20
	var h: int = int(Pittore.FONT_PX[font]) + 12
	var x: int = roundi((cam.vw - w) / 2.0)
	var y: int = cam.bar + 5
	p.px(x, y, w, h, "#ffd23f")
	p.px(x + 2, y + 2, w - 4, h - 4, "#161a2b")
	p.ptext(testo, cam.vw / 2.0, y + 6, {"f": font, "c": "#ffd23f"})


func _figura(omini: DisegnoOmini, cam: CameraPartita, pos: Vector2, divisa: Dictionary, aspetto: Dictionary, verso: int, corre: bool, posa: String, tuffo: bool, altezza: float = 0.0) -> void:
	var x: int = cam.sxw(pos.x)
	var y: int = cam.syw(pos.y)
	omini.p.px(x - 5, y, 10, 2, "rgba(12,21,32,0.28)")
	if tuffo:
		omini.puppet_dive(x, y, divisa, aspetto, verso, altezza)
	else:
		omini.puppet(x, y, divisa, aspetto, verso, posa, t * 23.0, 0.95 if corre else 0.0, 0.0, {})
