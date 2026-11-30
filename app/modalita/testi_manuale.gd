class_name TestiManuale
extends RefCounted
## I testi per imparare il gioco (dati/json/manuale.json, esportati dalla PWA): tutorial a capitoli, passi dei Primi passi e Guida a schede.
## Qui stanno anche le lezioni gia' lette (PWA: chiave «ultimate-tutorial», sul dispositivo e non nel salvataggio: valgono per tutte le carriere)
## e la conversione del poco HTML dei testi nel BBCode di Godot. PWA: 50-schermate/20-tutorial-contenuti.js e 21-tutorial.js.

const PERCORSO: String = "user://tutorial.json"
const SALVATAGGIO_V: int = 1

static var percorso: String = PERCORSO
## Lezioni lette: {idLezione: true}.
static var lette: Dictionary = {}


static func capitoli() -> Array:
	return Dati.tabella("manuale")["tutorial"]


static func schede_guida() -> Array:
	return Dati.tabella("manuale")["guida"]


static func passi() -> Array:
	return Dati.tabella("manuale")["passi"]


## PWA: tutLessons(). Tutte le lezioni in ordine: [{c: capitolo, l: lezione}].
static func lezioni() -> Array:
	var out: Array = []
	for c in capitoli():
		for l in c["les"]:
			out.append({"c": c, "l": l})
	return out


## PWA: tutRead(c).
static func lette_nel(c: Dictionary) -> int:
	var n: int = 0
	for l in c["les"]:
		if lette.has(l["id"]):
			n += 1
	return n


static func carica() -> void:
	lette = {}
	var letto: Dictionary = Salvataggi.leggi("tutorial", percorso, SALVATAGGIO_V)
	if letto["ok"] and letto["contenuto"] is Dictionary and letto["contenuto"].get("lette") is Array:
		for id in letto["contenuto"]["lette"]:
			lette[str(id)] = true


static func segna(id: String) -> void:
	if not lette.has(id):
		lette[id] = true
		_salva()


static func azzera() -> void:
	lette = {}
	_salva()


static func _salva() -> void:
	Salvataggi.scrivi("tutorial", percorso, {"lette": lette.keys()}, SALVATAGGIO_V)


## Il poco HTML dei testi (<b>, <i>, <span>, la moneta) in BBCode. Il font a pixel non ha grassetto ne' corsivo: si distinguono col colore.
static func bbcode(html: String) -> String:
	var t: String = html.replace("[", "[lb]")
	t = t.replace("qualche <span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>", "qualche moneta")
	t = t.replace("<span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>", "monete")
	t = t.replace("<b>", "[color=#%s]" % TemaPixel.ACCENT.to_html(false)).replace("</b>", "[/color]")
	t = t.replace("<i>", "[color=#9fd0ff]").replace("</i>", "[/color]")
	return t


## Un testo lungo, che va a capo e lascia scorrere il dito sulla lista che lo contiene.
static func testo_ricco(html: String, dimensione: int = 18, colore: Color = TemaPixel.INK) -> RichTextLabel:
	var r: RichTextLabel = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", TemaPixel.font(TemaPixel.FONT_TESTO))
	r.add_theme_font_size_override("normal_font_size", dimensione)
	r.add_theme_color_override("default_color", colore)
	r.text = bbcode(html)
	return r
