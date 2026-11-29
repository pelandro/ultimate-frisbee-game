class_name IdentitaClub
extends RefCounted
## L'identita' dei club: la chiave del nome, la sigla e lo stemma a pixel (griglie a corse orizzontali, nessuna immagine). PWA: clubKey, clubAbbr, clubIcon,
## clubDraw (20-ui/02b-identita-club.js); i dati (CLUB_ART, CLUB_MARK, CLUB_ABBR, CLUB_MONO) sono in dati/json/stemmi.json, esportato dalla PWA.
## «norm» e' la scomposizione NFKD dei caratteri latini (String.normalize('NFKD') di JavaScript, che Godot non ha), esportata dalla PWA.

static var _t: Dictionary = {}
static var _icone: Dictionary = {}
static var _re_altro: RegEx = null
static var _re_inutili: RegEx = null


static func _tab() -> Dictionary:
	if _t.is_empty():
		_t = Dati.tabella("stemmi")
		_re_altro = RegEx.create_from_string("[^a-z0-9]+")
		_re_inutili = RegEx.create_from_string("\\b(ultimate|frisbee|flying disc|open|the|of|and|di|de|del|della|la|il|le|les|cus|asul|bfd|aut)\\b")
	return _t


## PWA: clubKey(n). Minuscolo, senza accenti, solo lettere e cifre separate da uno spazio.
static func chiave(n: Variant) -> String:
	var t: Dictionary = _tab()
	var norm: Dictionary = t["norm"]
	var testo: String = "" if (n == null or not Js.vero(n)) else str(n)
	var s: String = ""
	for ch in testo:
		s += str(norm[ch]) if norm.has(ch) else ch
	s = s.replace("ß", "ss").to_lower()
	return _re_altro.sub(s, " ", true).strip_edges()


## PWA: clubAbbr(n). La sigla del club (da CLUB_ABBR o dalle iniziali delle parole che contano).
static func sigla(n: Variant) -> String:
	var t: Dictionary = _tab()
	var k: String = chiave(n)
	var abbr: Dictionary = t["abbr"]
	if abbr.has(k):
		return str(abbr[k])
	var w: PackedStringArray = _re_inutili.sub(k, " ", true).strip_edges().split(" ", false)
	var r: String
	if w.size() > 1:
		r = ""
		for i in mini(4, w.size()):
			var x: String = w[i]
			r += x if x.is_valid_int() and not x.begins_with("-") and not x.begins_with("+") else x[0]
	else:
		var base: String = w[0] if w.size() > 0 else (k if k != "" else "UF")
		r = base.substr(0, 3)
	return r.substr(0, 4).to_upper()


## PWA: clubIcon(n). {n (lato della griglia), p (colori), r (corse [x, y, larghezza] per colore)}: lo stemma del club o, se manca, la sua sigla.
static func icona(n: Variant) -> Dictionary:
	var t: Dictionary = _tab()
	var k: String = chiave(n)
	if _icone.has(k):
		return _icone[k]
	var mark: Dictionary = t["mark"]
	var id: Variant = mark[k] if mark.has(k) else null
	var art: Variant = (t["art"] as Dictionary).get(id) if id != null else null
	if art == null:
		# dove manca un simbolo la sigla resta leggibile, con il colore documentato del club se c'e'
		var ab: String = sigla(n)
		var col: String = str((t["mono"] as Dictionary).get(id, "#dce5ec")) if id != null else "#dce5ec"
		var run: Array = []
		var u: int = ab.length() * 6 - 1
		var x0: int = (32 - u) / 2
		var font: Dictionary = Dati.tabella("grafica")["club_font"]
		for i in ab.length():
			var glifo: Array = font[ab[i]] if font.has(ab[i]) else font["X"]
			for y in 7:
				for x in 5:
					if str(glifo[y])[x] == "1":
						run.append_array([x0 + i * 6 + x, 9 + y * 2, 1, x0 + i * 6 + x, 10 + y * 2, 1])
		art = {"n": 32, "p": [col], "r": [run]}
	_icone[k] = art
	return art


## PWA: clubDraw(cx,cy,w,n,alpha). Disegna lo stemma, largo w pixel, con il centro in (cx, cy).
static func disegna(pit: Pittore, cx: float, cy: float, w: float, n: Variant, alpha: float = 1.0) -> void:
	var a: Dictionary = icona(n)
	var lato: int = maxi(1, int(Js.arrotonda(w)))
	var x0: int = int(Js.arrotonda(cx - lato / 2.0))
	var y0: int = int(Js.arrotonda(cy - lato / 2.0))
	var k: float = float(lato) / float(a["n"])
	var alfa: float = clampf(alpha, 0.0, 1.0)
	var colori: Array = a["p"]
	var corse: Array = a["r"]
	for c in corse.size():
		var col: Color = Pittore.colore(str(colori[c]))
		col.a *= alfa
		var r: Array = corse[c]
		var j: int = 0
		while j < r.size():
			var x: int = int(Js.arrotonda(r[j] * k))
			var y: int = int(Js.arrotonda(r[j + 1] * k))
			var rw: int = int(Js.arrotonda((r[j] + r[j + 2]) * k)) - x
			var rh: int = int(Js.arrotonda((r[j + 1] + 1) * k)) - y
			if rw != 0 and rh != 0:
				pit.rett(x0 + x, y0 + y, rw, rh, col)
			j += 3
