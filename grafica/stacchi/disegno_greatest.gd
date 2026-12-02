class_name DisegnoGreatest
extends RefCounted
## Il disegno del «Greatest» (novita' dell'app). La presa (prima barra) e' la scena del tuffo o del salto normale, IDENTICA: la disegna DisegnoStacco con le sue animazioni.
## Qui c'e' solo quello che il Greatest aggiunge: la vista «come una scena normale» (`vista`), il volo sospeso dopo la presa, la bracciata del lancio (`ritocca`),
## il disco rilanciato (`volo`), la linea bianca e il muro di cartelloni del fuori campo (`fuori_campo`) e i testi.
## Lo stato (tempi, barre, esito) lo tiene Stacco (`stage`, `bar0`, `out`); qui si legge soltanto.

const T_LANCIO: float = 0.9   # secondi di volo del disco rilanciato
const T_BRACCIATA: float = 0.32   # durata della bracciata: il disco resta in mano finche' il braccio non l'ha lanciato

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


## Fonde due coppie di gambe (stessa forma di Atleta.SK_*["L"]).
static func _mix_gambe(a: Array, b: Array, k: float) -> Array:
	var out: Array = []
	for i in 2:
		var l: Array = []
		for j in 3:
			l.append(Atleta._mx(a[i][j], b[i][j], k))
		out.append(l)
	return out


## Il braccio che lancia ruota attorno alla spalla (non si «accorcia»): ogni segmento (spalla-gomito, gomito-mano) cambia direzione lungo il giro piu' corto
## e la lunghezza cambia piano; l'avambraccio resta un po' indietro (frustata) e raggiunge il braccio alla fine. Le pose sono nel sistema del corpo, come Atleta.SK_*.
static func _braccio(a: Array, b: Array, k: float) -> Array:
	var out: Array = [a[0]]
	var pre: Array = a[0]
	for i in 2:
		var va: Array = [a[i + 1][0] - a[i][0], a[i + 1][1] - a[i][1]]
		var vb: Array = [b[i + 1][0] - b[i][0], b[i + 1][1] - b[i][1]]
		var ta: float = atan2(va[1], va[0])
		var tb: float = atan2(vb[1], vb[0])
		var dt: float = fposmod(tb - ta + PI, TAU) - PI
		var kk: float = k if i == 0 else pow(k, 1.5)   # l'avambraccio parte un attimo dopo
		var an: float = ta + dt * kk
		var ln: float = lerpf(MathJs.hypot(va[0], va[1]), MathJs.hypot(vb[0], vb[1]), k)
		pre = [pre[0] + cos(an) * ln, pre[1] + sin(an) * ln]
		out.append(pre)
	return out


## Le gambe in volo: non restano rigide, pedalano piano (rallentatore), un po' sfasate fra loro; amp = quanto (0 = ferme come nella posa di partenza).
static func _gambe(L: Array, fase: float, amp: float) -> Array:
	var out: Array = []
	for i in 2:
		var s: float = sin(fase + i * PI)
		var s2: float = sin(fase + i * PI + 0.9)
		var anca: Array = L[i][0]
		var gin: Array = (L[i][1] as Array).duplicate()
		var piede: Array = (L[i][2] as Array).duplicate()
		gin[0] += 0.1 * amp * s
		gin[1] -= 0.05 * amp * (0.5 + 0.5 * s)
		piede[0] += 0.24 * amp * s2
		piede[1] -= 0.16 * amp * (0.5 + 0.5 * s2)
		out.append([anca, gin, piede])
	return out


## Dopo la presa il corpo non e' un blocco: le gambe pedalano, il busto si inarca quando il braccio si carica e scatta con la bracciata, l'anca ondeggia,
## e il giocatore continua a scivolare in avanti piano (oltre la linea bianca, con i piedi). Poi il braccio che ha preso si porta davanti al corpo (carica)
## e spazza all'indietro (bracciata); dopo il lancio il giocatore scende piano. z = {pose, hip, rot, x o dx, ...}; ritorna una copia ritoccata.
static func ritocca(z: Dictionary, c: Dictionary, salto: bool, vtn: float, ct: float, u: float) -> Dictionary:
	if int(c["stage"]) != 2 or vtn <= ct:
		return z
	var r: Dictionary = z.duplicate()
	var t: float = float(c["t"])
	var q: float = vtn - ct
	var carica: float = _agevola(q / 0.9)
	var vivo: float = _agevola(q / 0.5)   # le gambe e il busto prendono vita subito dopo la presa
	var p_car: Dictionary = SK_CARICA if salto else SK_CARICA_T
	var p_br: Dictionary = SK_BRACCIATA if salto else SK_BRACCIATA_T
	var base: Dictionary = Atleta.sk_of(z["pose"], 0.0)
	var pose: Dictionary = Atleta.sk_mix(base, p_car, carica)
	var ril: float = rilascio(c)
	var bras: float = 0.0   # avanzamento della bracciata
	var scatto: float = 0.0   # lo strappo del corpo durante la bracciata (campana)
	if ril >= 0.0:
		var t_lock: float = ril - T_BRACCIATA
		if t >= t_lock:
			bras = _agevola((t - t_lock) / T_BRACCIATA)
			pose = Atleta.sk_mix(p_car, p_br, bras)
			(pose["A"] as Array)[1] = _braccio(p_car["A"][1], p_br["A"][1], bras)
			scatto = sin(PI * clampf((t - t_lock) / (3.0 * T_BRACCIATA), 0.0, 1.0))
	var fase: float = (t - float(c["bar0"])) * 4.2
	# le ginocchia si piegano per caricare il lancio (come nella carica del tuffo), poi si distendono con la bracciata; nel frattempo pedalano piano
	var gambe: Array = _mix_gambe(base["L"], Atleta.SK_LOAD["L"], (0.35 if salto else 0.85) * carica)
	gambe = _mix_gambe(gambe, Atleta.SK_PUSH["L"], 0.8 * bras)
	pose["L"] = _gambe(gambe, fase, vivo * (0.6 + 0.7 * scatto))
	# busto: si inarca nella carica, scatta in avanti con la bracciata, dondola appena
	var inarca: float = (0.2 if salto else 0.12) * carica
	var avanti: float = (0.28 if salto else 0.15) * bras
	r["rot"] = float(z["rot"]) - inarca + avanti + 0.04 * sin(fase * 0.5) * vivo
	var hip: float = float(z["hip"]) + 0.04 * sin(fase) * vivo + 0.05 * scatto
	# continua a scivolare in avanti, piano: con i piedi oltre la linea bianca alla fine della scena
	var tau: float = 1.2 if salto else 1.0
	var chiave: String = "x" if salto else "dx"
	r[chiave] = float(z[chiave]) + (1.5 if salto else 3.0) * u * (1.0 - exp(-q / tau))
	if ril >= 0.0 and t > ril + 0.2:
		var giu: float = minf(1.0, (t - ril - 0.2) / 1.0)
		hip = maxf(0.9 if salto else 0.27, hip - (0.6 if salto else 0.55) * giu)   # dopo il lancio scende piano
	r["hip"] = hip
	r["pose"] = pose
	return r


## L'istante in cui il disco lascia la mano (la seconda barra toccata + 0,2 s di bracciata); -1 se non e' ancora il momento di saperlo.
static func rilascio(c: Dictionary) -> float:
	if int(c["stage"]) == 2 and bool(c["locked"]):
		return float(c.get("lock_t", c["t"])) + T_BRACCIATA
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


## Il fuori campo, fermo nel mondo: la linea bianca (dal prato fino in fondo allo schermo) e, in fondo a destra, il muro di cartelloni pubblicitari: una striscia
## perpendicolare al verso di corsa (dalla fine del campo fino al bordo basso dello schermo, un po' inclinata come in prospettiva).
## Nel tuffo il mondo scorre come il prato (sd), cosi' la linea si avvicina a chi corre; la posizione e' scelta perche' chi si tuffa stacchi sempre prima di pestarla
## e, dopo il lancio, abbia i piedi oltre la linea. Nel salto (sfondo fermo) la linea sta ferma.
static func fuori_campo(d: DisegnoStacco, u: float, gt: int, cx: int, w: float, h: float, salto: bool, sd: float) -> void:
	if d.solo_richieste:
		return
	var xl: float = cx - 0.65 * u if salto else cx + 1.8 * u - 1.4 * u * sd
	d.p.px(_ri(xl) - 1, gt, maxi(7, _ri(0.16 * u)), _ri(h) - gt, "#ffffff")
	_muro(d, u, gt, w, h)


## Il muro di cartelloni: cartelloni dritti (bordi verticali, come quelli del fondo) disposti lungo una linea che parte dall'angolo in fondo a destra, dove finisce la fila
## dei cartelloni frontali, e viene verso chi guarda, un po' di lato: i cartelloni piu' vicini sono piu' larghi e piu' alti (prospettiva).
static func _muro(d: DisegnoStacco, u: float, gt: int, w: float, h: float) -> void:
	var xf: float = w * 0.89   # l'angolo lontano: fine della fila dei cartelloni del fondo
	var xn: float = w * 1.04   # il lato vicino: oltre il bordo dello schermo
	var bh: float = 0.75 * u   # altezza dei cartelloni del fondo
	var N: int = 5
	var cols: Array = ["#1b2748", "#f4a6c6", "#2f63d6", "#ffd23f", "#1b2748"]
	var tinte: Array = ["#ffd23f", "#8a2a4a", "#ffffff", "#1b2748", "#ffd23f"]
	# il bordo alto continua la fila del fondo (stessa altezza all'angolo) e sale appena verso chi guarda; il piede scende fino al bordo basso dello schermo:
	# i cartelloni vicini sono molto piu' alti e larghi (prospettiva), con lo spessore vero di un cartellone e non una striscia
	for k in N:
		var s0: float = 1.0 - pow(1.0 - float(k) / N, 1.6)
		var s1: float = 1.0 - pow(1.0 - float(k + 1) / N, 1.6)
		var xa: int = _ri(xf + (xn - xf) * s0)
		var xb: int = _ri(xf + (xn - xf) * s1)
		for xx in range(xa, xb + 1):
			var s: float = lerpf(s0, s1, float(xx - xa) / float(maxi(1, xb - xa)))
			var yg: int = _ri(gt + (h - gt) * s)
			var yt: int = _ri(gt - bh - 0.25 * u * s)
			var alt: int = yg - yt
			d.p.px(xx, yt, 1, alt, cols[k])
			d.p.px(xx, yt + alt * 3 / 10, 1, maxi(1, alt / 4), tinte[k])   # la fascia dell'annuncio
			d.p.px(xx, yt + 1, 1, maxi(1, alt / 12), "rgba(255,255,255,.3)")   # bordo alto piu' chiaro
			d.p.px(xx, yt, 1, 1, Pittore.OUT)
			d.p.px(xx, yg - 1, 1, 1, Pittore.OUT)
		d.p.px(xa, _ri(gt - bh - 0.25 * u * s0), 2, _ri(gt + (h - gt) * s0) - _ri(gt - bh - 0.25 * u * s0), Pittore.OUT)   # il filo verticale fra un cartellone e l'altro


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
	d._testo("GREATEST", cx, h * 0.125, _ri(h * 0.085), "#ffd23f", a)
