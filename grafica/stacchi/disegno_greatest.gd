class_name DisegnoGreatest
extends RefCounted
## Il disegno del «Greatest» (novita' dell'app). La presa (prima barra) e' la scena del tuffo o del salto normale, IDENTICA: la disegna DisegnoStacco con le sue animazioni.
## Qui c'e' solo quello che il Greatest aggiunge: la vista «come una scena normale» (`vista`), il volo sospeso dopo la presa, la bracciata del lancio (`ritocca`),
## il disco rilanciato (`volo`), la linea bianca e il muro di cartelloni del fuori campo (`fuori_campo`) e i testi.
## Lo stato (tempi, barre, esito) lo tiene Stacco (`stage`, `bar0`, `out`); qui si legge soltanto.

const T_LANCIO: float = 0.9   # secondi di volo del disco rilanciato

## Posa «carica»: il braccio che prende viene portato davanti al corpo, pronto alla bracciata.
const SK_CARICA: Dictionary = {"L": [[[-0.05, 0.0], [-0.13, 0.42], [-0.42, 0.66]], [[0.06, 0.0], [-0.03, 0.45], [-0.3, 0.74]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [0.04, -0.95], [-0.1, -1.3]]], "sh": [0.0, -0.52], "dv": true}
## Posa «bracciata»: il braccio spazza all'indietro, verso il campo (a sinistra), il busto resta girato verso fuori.
const SK_BRACCIATA: Dictionary = {"L": [[[-0.05, 0.0], [-0.2, 0.4], [-0.52, 0.55]], [[0.06, 0.0], [-0.08, 0.46], [-0.4, 0.66]]],
	"A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.9]], [[0.1, -0.48], [-0.3, -0.72], [-0.78, -0.8]]], "sh": [-0.04, -0.52], "dv": true}


## Le stesse pose per il tuffo: il corpo resta in orizzontale, la bracciata va all'indietro in diagonale, sopra il busto (verso il campo).
const SK_CARICA_T: Dictionary = {"L": [[[-0.03, 0.0], [-0.06, 0.5], [-0.03, 0.96]], [[0.04, 0.0], [0.1, 0.52], [0.22, 0.94]]],
	"A": [[[-0.08, -0.48], [-0.06, -0.95], [-0.03, -1.4]], [[0.1, -0.48], [0.04, -0.95], [-0.1, -1.3]]], "sh": [0.0, -0.52], "dv": true}
const SK_BRACCIATA_T: Dictionary = {"L": [[[-0.03, 0.0], [-0.06, 0.5], [-0.03, 0.96]], [[0.04, 0.0], [0.1, 0.52], [0.22, 0.94]]],
	"A": [[[-0.08, -0.48], [-0.06, -0.95], [-0.03, -1.4]], [[0.1, -0.48], [-0.28, -0.1], [-0.55, 0.38]]], "sh": [0.0, -0.52], "dv": true}


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func _agevola(t: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## La scena com'e' per le animazioni normali: prima della presa e' la fase «mira» (corsa e barra); dopo la presa (seconda barra) e' la fase «risultato»
## con il tempo che parte dalla fine della prima barra; se la presa e' mancata e' il risultato negativo della scena normale (tuffo o salto mancato).
static func vista(c: Dictionary) -> Dictionary:
	var cs: Dictionary = c.duplicate()
	var salto: bool = bool(c["spec"]["jump"])
	if int(c["stage"]) == 2:
		cs["phase"] = "res"
		cs["rt"] = float(c["t"]) - float(c["bar0"])
		cs["res_t0"] = float(c["bar0"])
		cs["out"] = "att" if salto else true
	elif c["phase"] == "res":
		cs["out"] = "def" if salto else false
	else:
		cs["out"] = null
	return cs


## Il tempo che muove il corpo: dopo la presa il giocatore non atterra, resta al picco e deriva appena (la scena va al rallentatore fino al lancio).
static func tempo_posa(c: Dictionary, vtn: float, ct: float) -> float:
	if int(c["stage"]) == 2 and vtn > ct:
		return ct + 0.04 * (1.0 - exp(-(vtn - ct) / 0.6))
	return vtn


## Dopo la presa: il braccio che ha preso si porta davanti al corpo (carica), poi la bracciata all'indietro quando si tocca la seconda barra;
## dopo il lancio il giocatore scende piano. z = {pose, hip, ...} del giocatore, ritorna una copia ritoccata.
static func ritocca(z: Dictionary, c: Dictionary, salto: bool, vtn: float, ct: float) -> Dictionary:
	if int(c["stage"]) != 2 or vtn <= ct:
		return z
	var r: Dictionary = z.duplicate()
	var t: float = float(c["t"])
	var carica: float = _agevola((vtn - ct) / 0.9)
	var p_car: Dictionary = SK_CARICA if salto else SK_CARICA_T
	var p_br: Dictionary = SK_BRACCIATA if salto else SK_BRACCIATA_T
	var pose: Variant = Atleta.sk_mix(Atleta.sk_of(z["pose"], 0.0), p_car, carica)
	var ril: float = rilascio(c)
	if ril >= 0.0:
		var t_lock: float = ril - 0.2
		if t >= t_lock:
			pose = Atleta.sk_mix(p_car, p_br, _agevola((t - t_lock) / 0.2))
		if t > ril + 0.2:
			var giu: float = minf(1.0, (t - ril - 0.2) / 1.0)
			r["hip"] = maxf(0.9 if salto else 0.27, float(z["hip"]) - (0.6 if salto else 0.55) * giu)   # dopo il lancio scende piano
	r["pose"] = pose
	return r


## L'istante in cui il disco lascia la mano (la seconda barra toccata + 0,2 s di bracciata); -1 se non e' ancora il momento di saperlo.
static func rilascio(c: Dictionary) -> float:
	if int(c["stage"]) == 2 and bool(c["locked"]):
		return float(c.get("lock_t", c["t"])) + 0.2
	return -1.0


## Il disco e' gia' partito dalla mano?
static func lanciato(c: Dictionary) -> bool:
	var r: float = rilascio(c)
	return r >= 0.0 and float(c["t"]) >= r


## Il disco rilanciato: parte dalla mano in un arco verso sinistra (verso il campo) ed esce dalla scena; il resto si vede dall'alto, sul campo.
static func volo(d: DisegnoStacco, c: Dictionary, da: Vector2, gy: int, u: float) -> void:
	if d.solo_richieste:
		return
	var f: float = clampf((float(c["t"]) - rilascio(c)) / T_LANCIO, 0.0, 1.0)
	var fine: Vector2 = Vector2(-4.0 * u, gy - 3.2 * u)
	var alto: Vector2 = Vector2((da.x + fine.x) / 2.0, minf(da.y, fine.y) - 1.2 * u)
	var q: Vector2 = DisegnoStacco.bez(da, alto, fine, f)
	Atleta.disc_sprite(d.p, q.x, q.y, 0.17 * u, float(c["t"]) * 9.0)
	if f < 1.0:
		d._scia(da, alto, fine, f)


## Il fuori campo, fermo nel mondo: la linea bianca (dal prato fino in fondo allo schermo) e, davanti a chi corre, un muro di cartelloni pubblicitari.
## Nel tuffo il mondo scorre come il prato (sd), cosi' la linea si avvicina a chi corre; la posizione e' scelta perche' chi si tuffa stacchi sempre prima di pestarla
## e la presa avvenga oltre la linea, qualunque sia il momento del tocco. Nel salto (sfondo fermo) la linea sta ferma.
static func fuori_campo(d: DisegnoStacco, u: float, gt: int, cx: int, w: float, h: float, salto: bool, sd: float) -> void:
	if d.solo_richieste:
		return
	var xl: float = cx - 1.35 * u if salto else cx - 1.3 * u + 1.4 * u * (2.6 - sd)
	d.p.px(_ri(xl) - 1, gt, maxi(7, _ri(0.16 * u)), _ri(h) - gt, "#ffffff")
	var b_h: int = _ri(0.75 * u)
	var xw: int = _ri(cx + 3.0 * u)
	var top: int = gt - b_h - _ri(0.7 * u)
	var largo: int = _ri(w) - xw + 4
	d.p.px(xw - 3, top - 3, largo + 3, gt - top + _ri(0.45 * u) + 6, Pittore.OUT)
	d.p.px(xw, top, largo, gt - top + _ri(0.45 * u), "#1b2748")
	d.p.px(xw, top, largo, 3, "#ffd23f")
	d.p.px(xw, top + _ri((gt - top) / 2.0), largo, 2, "#32467f")
	d.p.px(xw + 10, top + 12, 12, 3, "#ffd23f")
	d.p.px(xw + 10, top + 18, 12, 3, "#ffd23f")
	d.p.ptext("PIXEL", xw + 28, top + 8, {"f": "P", "c": "#ffffff", "a": "l", "o": false})
	d.p.ptext("ULTIMATE", xw + 10, top + _ri((gt - top) / 2.0) + 8, {"f": "p", "c": "#ffd23f", "a": "l", "o": false})


## Il testo e il colore dell'esito (dopo la seconda barra, o subito se la presa e' mancata).
static func esito(c: Dictionary) -> Dictionary:
	var out: Variant = c["out"]
	var salto: bool = bool(c["spec"]["jump"])
	if not (out is Dictionary):
		return {"benefit": false, "result": ""}
	if not out["caught"]:
		return {"benefit": false, "result": "Salto mancato" if salto else "Tuffo mancato"}
	var ok: bool = bool(out["ok"])
	return {"benefit": ok, "result": "Greatest!" if ok else "Lancio sbagliato"}


## La scritta GREATEST in alto, sempre visibile e sempre gialla.
static func titolo(d: DisegnoStacco, c: Dictionary, cx: int, h: float) -> void:
	var a: float = DisegnoStacco.ease_out(clampf(float(c["t"]) / 0.3, 0.0, 1.0))
	d._testo("GREATEST", cx, h * 0.215, _ri(h * 0.085), "#ffd23f", a)
	if int(c["stage"]) == 2 and String(c["quality1"]) != "" and c["phase"] == "aim":
		var b1: float = float(c["bonus1"])
		d._testo("Presa: " + String(c["quality1"]), cx, h * 0.3, 10, "#6dff9e" if b1 >= 1.0 else ("#ffe27a" if b1 >= 0.5 else "#ff8a8a"), a)
