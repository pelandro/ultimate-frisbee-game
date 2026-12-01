class_name Cartelloni
extends RefCounted
## I cartelloni a bordo campo e i marchi degli sponsor. PWA: 20-ui/18-cartelloni.js. Una fila in alto davanti alla tribuna (con i varchi per vedere il pubblico)
## e una in basso; l'impianto decide che cosa sono: LED che cambiano scritta con un'onda lungo il campo (stadi, tier 2), pannelli fissi (tribune, tier 1),
## striscioni di stoffa legati alla rete (campo comunale, tier 0). Il contenuto viene dai nomi (sponsor, club di casa, manifestazione): niente di salvato.
## Disegna sul pittore di `Scena` (sc.p) in coordinate di strato, come le tribune. Per lo Stadio d'Oro vedi stadio_oro.gd.

const BOARD_H: int = 7
const LED_T: float = 6.0
const LED_ROLL: float = 0.35
const TOP_ROW: Array = [[16, 16], [22, 8], [24, 4]]   # [cartellone, varco] in metri per tier 0, 1, 2
const BOT_ROW: Array = [[16, 10], [22, 2], [24, 2]]
const B_UF: Dictionary = {"bg": "#1d2b53", "ink": "#ffd23f", "ac": "#f4f4f4", "ic": "disc", "t": ["PIXEL ULTIMATE", "PIXEL", "PU"], "nm": ["PIXEL", "PU"], "s": "ULTIMATE"}
const B_SPIRIT: Dictionary = {"bg": "#f4f4f4", "ink": "#1d2b53", "ac": "#ff6b70", "ic": "heart", "t": ["SPIRITO DEL GIOCO", "SPIRITO"]}
const SP_DEFAULT: Dictionary = {"bg": "#f4f4f4", "ink": "#1a1c2c", "ac": "#ffd23f", "ic": "disc", "sh": "", "sl": ""}

var sc: Scena
var _tab: Dictionary = {}
var _tw: Dictionary = {}
var _seq_chiave: String = ""
var _seq: Array = []


func _init(scena: Scena) -> void:
	sc = scena


func _t() -> Dictionary:
	if _tab.is_empty():
		_tab = Dati.tabella("sponsor")
	return _tab


## PWA: spBrand(n).
func marchio(n: Variant) -> Dictionary:
	var m: Dictionary = _t()["marchi"]
	return m[n] if (n != null and m.has(n)) else SP_DEFAULT


## PWA: UPC(s). Maiuscole per i caratteri a pixel, che non hanno le lettere accentate: «CAFFE' AURORA», come sulle insegne.
static func upc(s: Variant) -> String:
	var t: String = "" if (s == null or not Js.vero(s)) else str(s)
	t = t.replace("’", "'").replace("`", "'").replace("ß", "SS")
	for par in [["àÀáÁ", "A'"], ["èÈéÉ", "E'"], ["ìÌíÍ", "I'"], ["òÒóÓ", "O'"], ["ùÙúÚ", "U'"]]:
		for ch in str(par[0]):
			t = t.replace(ch, str(par[1]))
	return t.to_upper()


## Larghezza del testo (con memoria): PWA tw(t).
func tw(t: String) -> int:
	var w: Variant = _tw.get(t)
	if w == null:
		w = Pittore.ptw(t, "t")
		_tw[t] = w
	return int(w)


## PWA: spIconPx(x,y,ic,c,ac,sc). Icona 5x5 a pixel: «a» colore della scritta, «b» di dettaglio.
func icona_px(x: float, y: float, ic: Variant, c: String, ac: String, scala: int = 1) -> void:
	var icone: Dictionary = _t()["icone"]
	var righe: Array = icone[ic] if (ic != null and icone.has(ic)) else icone["disc"]
	for r in 5:
		for k in 5:
			var ch: String = str(righe[r])[k]
			if ch != ".":
				sc.px(x + k * scala, y + r * scala, scala, scala, c if ch == "a" else ac)


# ---------------------------------------------------------------- contenuti

## PWA: bSp(n,sl). sl: lo slogan al posto del nome (sui LED si alternano).
func b_sponsor(n: Variant, sl: bool = false) -> Dictionary:
	var b: Dictionary = marchio(n)
	var nome: String = upc(n)
	var slogan: String = str(b["sl"])
	return {"bg": b["bg"], "ink": b["ink"], "ac": b["ac"], "ic": b["ic"], "t": [upc(slogan), nome, b["sh"]] if (sl and slogan != "") else [nome, b["sh"]], "nm": [nome, b["sh"]], "s": upc(slogan)}


## PWA: bClub(n,side). Il nome intero, poi senza la sigla davanti, poi le ultime due parole, poi la sigla.
func b_club(n: Variant, side: int) -> Dictionary:
	var raw: String = RegEx.create_from_string(" \\([ABC]\\)$").sub(str(n), "")
	var w: PackedStringArray = raw.split(" ", false)
	var c: Array = [raw]
	if w.size() > 2 and RegEx.create_from_string("^[A-Z0-9]{2,4}$").search(w[0]) != null:
		c.append(" ".join(w.slice(1)))
	if w.size() > 2:
		c.append(" ".join(w.slice(-2)))
	c.append(IdentitaClub.sigla(n))
	var t: Array = []
	for x in c:
		var u: String = upc(x)
		if not t.has(u):
			t.append(u)
	return {"bg": sc.uni[side]["shirt"], "ink": "#ffffff", "crest": n, "t": t}


func b_comp(c: Variant) -> Dictionary:
	return {"bg": "#1d2b53", "ink": "#ffffff", "ac": "#ffd23f", "ic": "trophy", "t": [upc(c)]}


## PWA: homeSponsors(home). Gli sponsor del club di casa quando giochi fuori: due dal suo nome, mai il tuo.
func sponsor_di_casa(home: Variant) -> Array:
	var tab: Dictionary = _t()
	var pool: Array = []
	for n in (tab["locali"] as Array) + (tab["nomi"] as Array):
		if n != sc.sponsor_mio:
			pool.append(n)
	var h: int = Js.hash_str("spl|" + ("" if (home == null or not Js.vero(home)) else str(home)))
	var a: Variant = pool[h % pool.size()]
	var altri: Array = []
	for n in pool:
		if n != a:
			altri.append(n)
	var i: int = Js.int32(h) >> 6
	var b: Variant = altri[i % (pool.size() - 1)] if (i >= 0 and altri.size() > 0) else null
	return [a, b]


static func _s(x: Variant) -> String:
	return "" if x == null else str(x)


## PWA: boardSeq(). La sequenza dei cartelloni del campo di oggi: si ripete lungo il bordo.
func sequenza() -> Array:
	var v: Dictionary = sc.v
	var hs: int = sc.side()
	var chiave: String = "|".join([_s(v.get("v")), _s(v.get("home")), _s(v.get("ev")), _s(v.get("spon")), _s(v.get("comp")), "1" if StadioOro.attivo(v) else "0", str(hs), _s(sc.g.my_name), _s(sc.g.opp_name), sc.uni[0]["shirt"], sc.uni[1]["shirt"]])
	if chiave == _seq_chiave and not _seq.is_empty():
		return _seq
	var comp: Dictionary = b_comp(v["comp"]) if Js.vero(v.get("comp")) else B_UF
	var s: Array
	if Js.vero(v.get("ev")):   # campo neutro: la manifestazione e i suoi sponsor; tra questi c'e' anche il tuo (un cartellone su otto)
		var ab: Array = sponsor_di_casa(v["ev"])
		var ev: Dictionary = {"bg": "#1d2b53", "ink": "#ffd23f", "ac": "#f4f4f4", "ic": "trophy", "t": [str(v["ev"])]}
		s = [ev, b_sponsor(ab[0]), B_UF, b_sponsor(v["spon"]) if Js.vero(v.get("spon")) else b_sponsor(ab[1]), ev, b_sponsor(ab[1], true), B_SPIRIT, b_sponsor(ab[0], true)]
	elif Js.vero(v.get("spon")):   # in casa con il tuo sponsor: un cartellone su due e' suo, con il nome e lo slogan
		var cl: Dictionary = b_club(v.get("home"), hs)
		s = [b_sponsor(v["spon"]), cl, b_sponsor(v["spon"], true), comp, b_sponsor(v["spon"]), B_UF, b_sponsor(v["spon"], true), B_SPIRIT]
	else:   # trasferta o partite fuori dalla carriera: il club di casa e i suoi sponsor
		var ab2: Array = sponsor_di_casa(v["home"] if Js.vero(v.get("home")) else "ultimate")
		var cl2: Dictionary = b_club(v["home"], hs) if Js.vero(v.get("home")) else B_UF
		s = [b_sponsor(ab2[0]), cl2, b_sponsor(ab2[1]), comp, b_sponsor(ab2[0], true), B_UF, b_sponsor(ab2[1], true), B_SPIRIT]
	if StadioOro.attivo(v):
		s = StadioOro.sequenza(s)
	_seq_chiave = chiave
	_seq = s
	return s


# ---------------------------------------------------------------- disegno

static func _trova(lista: Array, stanza: int, extra: int) -> String:
	for t in lista:
		if Pittore.ptw(str(t), "t") + extra <= stanza:
			return str(t)
	return ""


## PWA: miniCrest(x,y,name). Lo stemma nello spazio del cartellone (5 pixel).
func mini_stemma(x: float, y: float, nome: Variant) -> void:
	sc.p.stemma(x + 2.5, y + 3.0, 5.0, nome, 1.0)


## PWA: boardFace(it,a,w,y). L'icona (o lo stemma) e il testo piu' lungo che ci sta; se non ci sta niente, solo l'icona.
func faccia(it: Dictionary, a: float, w: float, y: float) -> void:
	var stanza: int = int(w) - 4
	var ha: bool = it.get("ic") != null or it.get("crest") != null
	var iw: int = 7 if ha else 0
	var lista: Array = it["t"]
	var t: String = ""
	for s in lista:
		if tw(str(s)) + iw <= stanza:
			t = str(s)
			break
	if t == "" and iw > 0:
		for s in lista:
			if tw(str(s)) <= stanza:
				t = str(s)
				break
		if t != "":
			it = it.duplicate()
			it["ic"] = null
			it["crest"] = null
			ha = false
	var tot: int = (tw(t) if t != "" else 0) + ((7 if t != "" else 5) if ha else 0)
	var x: int = Scena.ri(a + (w - tot) / 2.0)
	if it.get("crest") != null:
		mini_stemma(x, y + 1, it["crest"])
	elif it.get("ic") != null:
		icona_px(x, y + 1, it["ic"], str(it["ink"]), str(it.get("ac") if it.get("ac") != null else it["ink"]))
	if t != "":
		sc.p.ptext(t, x + (7 if ha else 0), y, {"f": "t", "c": it["ink"], "a": "l", "o": false})


## PWA: boardSnow(a,b,y). Con la neve sopra i cartelloni c'e' un filo bianco, qua e la' un cumulo.
func neve(a: float, b: float, y: float) -> void:
	if sc.wx != 2:
		return
	sc.px(a - 1, y - 2, b - a + 2, 1, "#f4f8fc")
	var x: int = int(a) + 2
	while x < int(b) - 3:
		if sc.ihash(x + sc.cx(), int(y)) % 3 == 0:
			sc.px(x, y - 3, 3, 1, "#e6eef7")
		x += 9


## Lo stato di un LED al tempo di oggi: [fase, scorrimento in pixel] (scorrimento -1 se fermo). PWA: drawBoard, parte LED.
func stato_led(k: int) -> Array:
	var tt: float = sc.tick - k * 0.12
	var ph: int = int(floor(tt / LED_T))
	var p: float = (tt - ph * LED_T) / LED_ROLL
	return [ph, Scena.ri(p * BOARD_H) if p < 1.0 else -1]


## PWA: drawBoard(a,b,y,k,st,seq,off). st: 2 LED, 1 pannello, 0 striscione di stoffa. k = posto nella fila (per l'onda dei LED e la sequenza).
func disegna_cartellone(a: int, b: int, y: int, k: int, st: int, seq: Array, off: int) -> void:
	var w: int = b - a
	if w < 6:
		return
	sc.px(a - 1, y - 1, w + 2, BOARD_H + 2, Pittore.OUT)
	var n: int = seq.size()
	var i0: int = posmod(k + off, n)
	if st < 2:   # pannello o stoffa: sempre lo stesso
		var it: Dictionary = seq[i0]
		sc.px(a, y, w, BOARD_H, str(it["bg"]))
		sc.px(a, y, w, 1, "rgba(255,255,255,.22)" if st == 1 else "rgba(255,255,255,.12)")
		faccia(it, a, w, y)
		if st == 0:
			sc.px(a, y + 3, w, 1, "rgba(0,0,0,.08)")   # la piega e i lacci alla rete
			sc.px(a - 1, y - 2, 1, 2, Pittore.OUT)
			sc.px(b, y - 2, 1, 2, Pittore.OUT)
		neve(a, b, y)
		return
	# LED: ogni LED_T secondi cambia scritta; il cambio scorre dal basso e parte un po' dopo per ogni cartellone (un'onda lungo il campo)
	var g: StatoPartita = sc.g
	var gol: bool = g.mode == "banner" and g.banner != null and g.banner.has("team")
	if gol:
		var tm: int = int(g.banner["team"])
		var acceso: bool = posmod(int(floor(sc.tick * 4.0 + k)), 2) == 0
		var c: String = str(sc.uni[tm]["shirt"]) if (tm >= 0 and tm < sc.uni.size()) else str(sc.pal["gold"])
		sc.px(a, y, w, BOARD_H, c if acceso else "#101422")
		var ab: String = upc(IdentitaClub.sigla(g.my_name if tm == 0 else g.opp_name)) if g.in_match else ""
		faccia({"bg": c, "ink": "#ffffff" if acceso else c, "t": ["META " + ab + "!", "META!"] if ab != "" else ["META!"]}, a, w, y)
		_righe_led(a, y, w)
	else:
		var st_led: Array = stato_led(k)
		var ph: int = st_led[0]
		var cur: Dictionary = seq[posmod(i0 + ph, n)]
		if int(st_led[1]) >= 0:   # cambio: la scritta vecchia esce in alto, la nuova entra dal basso (ritagliata al cartellone)
			var prev: Dictionary = seq[posmod(i0 + ph - 1, n)]
			sc.px(a, y, w, BOARD_H, str(cur["bg"]))   # sotto, la scritta nuova ferma; sopra la ricopre il cambio ritagliato (nessun fotogramma con il cartellone vuoto)
			faccia(cur, a, w, y)
			_righe_led(a, y, w)
			sc.ritagli.append({"area": Rect2(a, y, w, BOARD_H), "fn": _rotolo.bind(a, y, w, int(st_led[1]), prev, cur)})
			neve(a, b, y)
			return
		sc.px(a, y, w, BOARD_H, str(cur["bg"]))
		faccia(cur, a, w, y)
		_righe_led(a, y, w)
	neve(a, b, y)


## Le righe dei LED e il filo di luce in alto.
func _righe_led(a: int, y: int, w: int) -> void:
	var r: int = 1
	while r < BOARD_H:
		sc.px(a, y + r, w, 1, "rgba(0,0,0,.10)")
		r += 2
	sc.px(a, y, w, 1, "rgba(255,255,255,.28)")


## Il cambio di scritta di un LED, ritagliato al cartellone (lo disegna un nodo con il ritaglio acceso, vedi StratoCartelloni): la vecchia esce in alto, la nuova entra dal basso.
func _rotolo(pit: Pittore, a: int, y: int, w: int, dy: int, prev: Dictionary, cur: Dictionary) -> void:
	var vero: Pittore = sc.p
	sc.p = pit
	sc.px(a, y - dy, w, BOARD_H, str(prev["bg"]))
	faccia(prev, a, w, y - dy)
	sc.px(a, y + BOARD_H - dy, w, BOARD_H, str(cur["bg"]))
	faccia(cur, a, w, y + BOARD_H - dy)
	_righe_led(a, y, w)
	sc.p = vero


## PWA: drawTopBoards(y0). La fila in alto, davanti alla tribuna, con i varchi per vedere il pubblico.
func fila_alta(y0: int) -> void:
	var st: int = int(sc.v["tier"])
	var bw: int = TOP_ROW[st][0]
	var gap: int = TOP_ROW[st][1]
	var passo: int = bw + gap
	var seq: Array = sequenza()
	var y: int = y0 - 9
	for k in range(int(floor(sc.x_lo / passo)) - 1, int(ceil(sc.x_hi / passo)) + 2):
		var wx: float = k * passo + gap / 2.0 - 4.0
		var a: int = sc.sxw(wx)
		var b: int = sc.sxw(wx + bw)
		if b < 0 or a > sc.vw():
			continue
		disegna_cartellone(a, b, y, k, st, seq, 0)
		if StadioOro.attivo(sc.v):
			StadioOro.cornice(sc, a, b, y, k)


## PWA: drawBottomBoards(y,skip). La fila in basso, sfasata rispetto a quella in alto. skip = [a, b] in metri senza cartelloni, o null.
func fila_bassa(y: int, skip: Variant) -> void:
	var st: int = int(sc.v["tier"])
	var bw: int = BOT_ROW[st][0]
	var gap: int = BOT_ROW[st][1]
	var passo: int = bw + gap
	var seq: Array = sequenza()
	for k in range(int(floor(sc.x_lo / passo)) - 1, int(ceil(sc.x_hi / passo)) + 2):
		var wx: float = k * passo - 4.0
		if skip != null and wx + bw > skip[0] and wx < skip[1]:
			continue
		var a: int = sc.sxw(wx)
		var b: int = sc.sxw(wx + bw)
		if b < 0 or a > sc.vw():
			continue
		disegna_cartellone(a, b, y, k, st, seq, 3)
		if StadioOro.attivo(sc.v):
			StadioOro.cornice(sc, a, b, y, k + 3)


## Le cose dei LED che cambiano da un fotogramma all'altro, in una lista di numeri: se non cambia, i cartelloni non vanno ridisegnati.
func firma(alta: bool, bassa: bool) -> PackedInt32Array:
	var f: PackedInt32Array = PackedInt32Array()
	if StadioOro.attivo(sc.v) and StadioOro.festa(sc.g):   # alla meta la cornice arcobaleno e gli striscioni si muovono
		f.append(int(floor(sc.tick * 10.0)))
	if int(sc.v["tier"]) < 2:
		return f
	var g: StatoPartita = sc.g
	if g.mode == "banner" and g.banner != null and g.banner.has("team"):
		f.append(1)
		f.append(int(floor(sc.tick * 4.0)))   # il lampeggio cambia ogni quarto di secondo; per ogni cartellone (k) la fase e' sfasata di un quarto di periodo
		return f
	var righe: Array = []
	if alta:
		righe.append(TOP_ROW[2])
	if bassa:
		righe.append(BOT_ROW[2])
	for r in righe:
		var passo: int = int(r[0]) + int(r[1])
		for k in range(int(floor(sc.x_lo / passo)) - 1, int(ceil(sc.x_hi / passo)) + 2):
			var s: Array = stato_led(k)
			f.append(int(s[0]))
			f.append(int(s[1]))
	return f


## PWA: cineBoard(x,y,w,h,it). Il cartellone dei primi piani di salti e tuffi (03-stacchi.js): icona ingrandita, nome in carattere grande e sotto lo slogan.
func cartellone_primo_piano(x: float, y: float, w: float, h: float, it: Dictionary) -> void:
	sc.px(x, y, w, h, Pittore.OUT)
	sc.px(x + 1, y + 1, w - 2, h - 2, str(it["bg"]))
	sc.px(x + 1, y + 1, w - 2, 1, "rgba(255,255,255,.35)")
	var scala: int = clampi(int(floor((h - 8) / 5.0)), 1, 3)
	var isz: int = 5 * scala
	var ha: bool = it.get("ic") != null or it.get("crest") != null
	var stanza: int = int(w) - 8 - ((isz + 4) if ha else 0)
	var nm: Array = it["nm"] if it.has("nm") else it["t"]
	var big: String = ""
	for t in nm:
		if Pittore.ptw(str(t), "p") <= stanza:
			big = str(t)
			break
	var f: String = "p"
	if big == "":
		big = _trova(it["t"], stanza, 0)
		f = "t"
	var sub: String = ""
	if big != "" and it.has("s") and Js.vero(it["s"]) and tw(str(it["s"])) <= stanza and h >= 20:
		sub = str(it["s"])
	var t_w: int = maxi(Pittore.ptw(big, f) if big != "" else 0, tw(sub) if sub != "" else 0)
	var tot: int = (((isz + (4 if big != "" else 0)) if ha else 0)) + t_w
	var x0: int = Scena.ri(x + (w - tot) / 2.0)
	var cy: int = int(y) + Scena.ri(h / 2.0)
	if it.get("crest") != null:
		sc.p.stemma(x0 + Scena.ri(isz / 2.0), cy, isz, it["crest"], 1.0)
	elif it.get("ic") != null:
		icona_px(x0, cy - Scena.ri(isz / 2.0), it["ic"], str(it["ink"]), str(it.get("ac") if it.get("ac") != null else it["ink"]), scala)
	var tx: int = x0 + ((isz + 4) if ha else 0)
	if big != "":
		sc.p.ptext(big, tx, (cy - (8 if f == "p" else 7)) if sub != "" else (cy - (4 if f == "p" else 3)), {"f": f, "c": it["ink"], "a": "l", "o": false})
	if sub != "":
		sc.p.ptext(sub, tx, cy + 1, {"f": "t", "c": it.get("ac") if it.get("ac") != null else it["ink"], "a": "l", "o": false})
