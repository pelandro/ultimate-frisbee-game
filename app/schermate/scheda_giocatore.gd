class_name SchedaGiocatore
extends RefCounted
## I pezzi della rosa a carte: la carta di un giocatore della carriera e il contenuto della sua scheda. PWA: cardHTML, cardPanel, detailHTML (50-schermate/01-cruscotto-rosa.js).
## Della scheda ci sono intestazione, attributi, partite, premi e storico (soprannome e priorita' di allenamento sono azioni della schermata); mancano le tre linguette, il confronto, i limiti
## e il rapporto dell'osservatore.


static func carta(sv: StatoCarriera, p: Dictionary) -> CartaGiocatore:
	var avviso: String = ""
	var grave: bool = true
	var inj: int = int(p.get("inj", 0))
	if inj > 0:
		avviso = "%s %d" % ["IND" if Js.vero(p.get("abs")) else "INF", inj]
	elif Js.vero(p.get("hang")):
		avviso = "−%d%%" % int(Js.arrotonda(float(p["hang"]) * 100.0))
	elif int(p.get("ret", 0)) == 1:
		avviso = "ULT"
		grave = false
	return CartaGiocatore.new({"ruolo": Overall.pos_of(p), "ovr": Overall.ovr(p), "nome": str(p.get("nick")) if Js.vero(p.get("nick")) else str(p["name"]), "stelle": Tifosi.stars_of(Overall.ovr(p)),
		"cond": float(p.get("cond", 100)), "umore": Tifosi.mood_key(sv, p), "attacco": (sv.d["lineO"] as Array).has(p["full"]), "difesa": (sv.d["lineD"] as Array).has(p["full"]), "avviso": avviso, "grave": grave},
		Ritratti.controllo(p, 46, sv.team))


## Intestazione, attributi, partite, premi e storico (le azioni le aggiunge la schermata).
static func contenuto(sv: StatoCarriera, p: Dictionary) -> Array:
	var out: Array = []
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	testa.add_child(Ritratti.controllo(p, 54, sv.team))
	var dati: VBoxContainer = VBoxContainer.new()
	dati.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dati.add_theme_constant_override("separation", 2)
	testa.add_child(dati)
	var umore: String = Tifosi.mood_key(sv, p)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	riga.add_child(TemaPixel.etichetta("%s · %d anni" % [Overall.POS_NAME[Overall.pos_of(p)], int(p["age"])], 16))
	riga.add_child(SegniGiocatore.umore(umore))
	riga.add_child(TemaPixel.etichetta(SegniGiocatore.TESTO_UMORE[umore], 16, TemaPixel.MUTE))
	dati.add_child(riga)
	var voto: HBoxContainer = HBoxContainer.new()
	voto.add_theme_constant_override("separation", 8)
	voto.add_child(SegniGiocatore.stelle(Tifosi.stars_of(Overall.ovr(p))))
	voto.add_child(CartaGiocatore.bollo_ovr(Overall.ovr(p), 14))
	var pot: Array = Progressione.pot_range(p)
	voto.add_child(TemaPixel.etichetta("pot. %s" % (str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])]), 16, TemaPixel.ACCENT))
	voto.add_child(TemaPixel.etichetta("Condizione %d" % int(Js.arrotonda(float(p.get("cond", 100)))), 16, TemaPixel.MUTE))
	dati.add_child(voto)
	out.append(testa)
	out.append(TemaPixel.intestazione("Attributi", 18))
	var griglia: GridContainer = GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 18)
	for k in Overall.KEYS:
		var a: HBoxContainer = HBoxContainer.new()
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n: Label = TemaPixel.etichetta(Overall.LBL[k], 15, TemaPixel.MUTE)
		n.custom_minimum_size = Vector2(96, 0)
		a.add_child(n)
		var b: SegniGiocatore = SegniGiocatore.barra(float(p["s"][k]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_child(b)
		var v: Label = TemaPixel.etichetta(str(int(p["s"][k])), 15)
		v.custom_minimum_size = Vector2(26, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		a.add_child(v)
		griglia.add_child(a)
	out.append(griglia)
	var car: Variant = p.get("car")
	for voce in [["Stagione", car.get("ss") if car is Dictionary else null], ["Carriera", car]]:
		var x: Variant = voce[1]
		if x is Dictionary and int(x.get("mp", 0)) > 0:
			var l: HBoxContainer = HBoxContainer.new()
			l.add_theme_constant_override("separation", 12)
			l.add_child(TemaPixel.intestazione(voce[0], 16))
			for dato in [["Partite", "mp"], ["Mete", "g"], ["Assist", "a"], ["Difese", "b"]]:
				l.add_child(TemaPixel.etichetta("%s: %d" % [Traduttore.tr_testo(dato[0]), int(x.get(dato[1], 0))], 15))
			out.append(l)
	out.append_array(_premi(p))
	out.append_array(_storico(p))
	return out


## PWA: .medals e la riga «Premi» di detailHTML.
static func _premi(p: Dictionary) -> Array:
	var out: Array = [TemaPixel.intestazione("Premi", 16)]
	var medaglie: Array = AzioniGiocatore.medals_of(p)
	if medaglie.is_empty():
		out.append(TemaPixel.etichetta("Ancora nessun premio o titolo.", 15, TemaPixel.MUTE))
		return out
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 12)
	for m in medaglie:
		r.add_child(TemaPixel.etichetta("%s ×%d" % [Traduttore.tr_testo(m["lab"]), int(m["n"])], 15, Color(str(m["c"]))))
	out.append(r)
	return out


## PWA: histHTML(p): l'Overall a fine di ogni stagione passata con te, e quello di adesso.
static func _storico(p: Dictionary) -> Array:
	var ora: int = Overall.ovr(p)
	var h: Array = p.get("hist", []) if p.get("hist") is Array else []
	var out: Array = [TemaPixel.intestazione("Storico", 16)]
	if h.is_empty():
		out.append(TemaPixel.etichetta("prima stagione con te (Overall %d)." % ora, 15, TemaPixel.MUTE))
		return out
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 12)
	var prima: int = int(h[0][1])
	var massimo: int = ora
	for x in h:
		var v: int = int(x[1])
		r.add_child(TemaPixel.etichetta("S%d %d" % [int(x[0]), v], 15, TemaPixel.GOOD if v > prima else (TemaPixel.BAD if v < prima else TemaPixel.INK)))
		massimo = maxi(massimo, v)
		prima = v
	r.add_child(TemaPixel.etichetta("ora %d" % ora, 15, TemaPixel.GOOD if ora > prima else (TemaPixel.BAD if ora < prima else TemaPixel.ACCENT)))
	if massimo > ora:
		r.add_child(TemaPixel.etichetta("massimo toccato %d" % massimo, 15, TemaPixel.MUTE))
	out.append(r)
	return out
