class_name SceltaATasti
extends VBoxContainer
## Una scelta tra poche voci fatta di tasti grandi affiancati (al posto di una tendina): un titolino sopra e un tasto per voce, quello scelto acceso.
## Ogni voce puo' avere una riga piccola sotto e un colore suo quando e' scelta (es. la difficolta': verde, giallo, arancio, rosso).
## Cambiare scelta ridipinge solo i tasti, senza ricostruire la schermata. Gli stili si creano una volta, quando nasce la riga.

signal scelta(valore: Variant)

## I colori delle quattro difficolta' (Facile, Medio, Difficile, Estrema), uguali in Torneo e Ultimate Team.
const COLORI_DIFFICOLTA: Array[Color] = [TemaPixel.GOOD, TemaPixel.ACCENT, TemaPixel.AVVISO, TemaPixel.BAD]

var valore: Variant = null
var _tasti: Array[Button] = []
var _valori: Array = []
var _accesi: Array = []   # per voce: i riquadri del tasto scelto (normal, hover, pressed), nel colore della voce
var _inchiostri: Array[Color] = []


## `voci`: [[valore, testo, sotto (anche ""), colore (opzionale)], ...]. `nome`: il nome del nodo (le prove lo cercano).
func _init(nome: String, titolo: String, voci: Array, scelto: Variant) -> void:
	name = nome
	add_theme_constant_override("separation", 3)
	if titolo != "":   # senza titolo (es. dentro una finestra che ce l'ha gia')
		var t: Label = TemaPixel.etichetta(titolo, 10, TemaPixel.ACCENT)
		t.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
		t.uppercase = true
		add_child(t)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	add_child(riga)
	for v in voci:
		var colore: Color = v[3] if v.size() > 3 else TemaPixel.ACCENT
		var b: Button = TemaPixel.pulsante("", "sec")
		b.name = "%s_%s" % [nome, str(v[0])]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 40.0 if str(v[2]) == "" else 46.0
		var testi: VBoxContainer = VBoxContainer.new()
		testi.alignment = BoxContainer.ALIGNMENT_CENTER
		testi.add_theme_constant_override("separation", -5)
		testi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for pezzo in [[str(v[1]), 18], [str(v[2]), 13]]:
			if pezzo[0] == "":
				continue
			var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], TemaPixel.INK)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			testi.add_child(l)
		b.add_child(testi)
		var m: Vector2 = Vector2(8, 3)
		_accesi.append([TemaPixel.blocco(colore, TemaPixel.BORDO, m, 0, 0.0, 0.0, 0.28), TemaPixel.blocco(colore.lightened(0.08), TemaPixel.BORDO, m, 0, 0.0, 0.0, 0.28),
			TemaPixel.blocco(colore.darkened(0.12), TemaPixel.BORDO, m, 0, 0.0, 0.0, 0.28)])
		_inchiostri.append(TemaPixel.ACCENT_INK if colore.get_luminance() > 0.5 else TemaPixel.INK)
		var val: Variant = v[0]
		b.pressed.connect(func() -> void:
			scegli(val)
			scelta.emit(val))
		riga.add_child(b)
		_tasti.append(b)
		_valori.append(v[0])
	scegli(scelto)


## Accende la voce con questo valore (senza avvisare: lo fa solo il tocco).
func scegli(v: Variant) -> void:
	valore = v
	for i in _tasti.size():
		var b: Button = _tasti[i]
		var acceso: bool = typeof(_valori[i]) == typeof(v) and _valori[i] == v
		if acceso:
			for k in 3:
				b.add_theme_stylebox_override(["normal", "hover", "pressed"][k], _accesi[i][k])
		else:
			TemaPixel.stile_pulsante(b, "sec")
		for l in b.get_child(0).get_children():   # le scritte del tasto
			(l as Label).add_theme_color_override("font_color", _inchiostri[i] if acceso else (TemaPixel.INK if l.get_index() == 0 else TemaPixel.MUTE))


func tasto(v: Variant) -> Button:
	var i: int = _valori.find(v)
	return _tasti[i] if i >= 0 else null
