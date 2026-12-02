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
	t = t.replace("<span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>", TraduzioneGioco.MONETA)
	t = t.replace("<b>", "[b]").replace("</b>", "[/b]")
	t = t.replace("<i>", "[i]").replace("</i>", "[/i]")
	return t


# La forma dei glifi è la stessa per tutte le etichette della Guida e del Tutorial.
static var _grassetto: FontVariation
static var _corsivo: FontVariation


## Un testo lungo, che va a capo e lascia scorrere il dito sulla lista che lo contiene.
static func testo_ricco(html: String, dimensione: int = 18, colore: Color = TemaPixel.INK, prefisso: String = "") -> RichTextLabel:
	var r: RichTextLabel = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", TemaPixel.font(TemaPixel.FONT_TESTO))
	if _grassetto == null:
		_grassetto = FontVariation.new()
		_grassetto.base_font = TemaPixel.font(TemaPixel.FONT_TESTO)
		_grassetto.variation_embolden = 0.7
		_corsivo = FontVariation.new()
		_corsivo.base_font = _grassetto.base_font
		_corsivo.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	r.add_theme_font_override("bold_font", _grassetto)
	r.add_theme_font_override("italics_font", _corsivo)
	for tipo in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(tipo, dimensione)
	r.add_theme_color_override("default_color", colore)
	var tradotto: String = ServizioLingua.ricco(html)
	if tradotto == "" and prefisso != "":   # col pallino davanti la scritta non sarebbe piu' quella del dizionario: si traduce prima
		tradotto = Traduttore.tr_testo(html)
	if tradotto == "":
		r.text = bbcode(html)
	else:   # il paragrafo intero e' gia' nella lingua scelta, grassetti compresi: Godot non lo deve ritradurre
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		r.text = prefisso + bbcode(TraduzioneGioco.moneta(tradotto))
	return r
