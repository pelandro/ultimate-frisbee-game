class_name LineaGiornate
extends RefCounted
## La striscia con l'ultima partita, quella di adesso e la prossima (PWA: .tline, timelineHTML). I nodi li prepara `Cruscotto.linea`: [tipo, sopra, sotto].

const COLORI: Dictionary = {"w": TemaPixel.GOOD, "l": TemaPixel.BAD, "n": TemaPixel.ACCENT, "f": TemaPixel.LINE}


static func crea(nodi: Array) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.name = "linea"
	r.add_theme_constant_override("separation", 4)
	for n in nodi:
		var pan: PanelContainer = PanelContainer.new()
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pan.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.CHIP if n[0] == "n" else TemaPixel.PANEL, COLORI[n[0]], 2, Vector2(5, 1)))
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		pan.add_child(v)
		for k in 2:
			var l: Label = TemaPixel.etichetta(str(n[k + 1]), 14 if k == 0 else 12, (TemaPixel.INK if n[0] == "f" else COLORI[n[0]]) if k == 0 else TemaPixel.MUTE)
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			v.add_child(l)
		r.add_child(pan)
	return r
