class_name SchermataCarrieraSquadra
extends GuscioSchermata
## La scelta della squadra con cui iniziare la carriera (PWA: «Scegli la divisione», «Scegli il campionato», «Scegli la tua squadra», 16-scelta-campionato.js): prima maschile o femminile, poi il campionato
## (Italia, USA, Belgio, Francia, Germania, Regno Unito e i campionati Women), poi il club, con la forza di ognuno. Provvisoria (tappa M6): mancano scelta dell'allenatore, anteprima della rosa e squadra del cuore.

## Ordine dei campionati come nella PWA (LEAGUES).
const LEGHE_ORDINE: Array = ["IT", "US", "BE", "FR", "DE", "UK", "IW", "UKW", "BEW", "FRW", "DEW", "UW"]

var _div: String = ""   # "" = da scegliere, "m" maschile, "w" femminile
var _lega: String = ""   # id del campionato scelto
var _gruppo: String = ""   # serie, Conference o livello mostrato


var _modo: String = "cuore"
var _relief: String = ""


func _ready() -> void:
	costruisci("Scegli la squadra", "res://app/schermate/carriera_slot.tscn")
	_mostra()


## Il campionato e' femminile?
func _donne(lk: String) -> bool:
	return Mondo.lega_donne(lk)


## PWA: LEAGUES[].name.
func _nome_lega(lk: String) -> String:
	if lk == "IT":
		return "Campionato italiano"
	if lk == "US" or lk == "UW":
		return str(Campionato.SERIES_NAME["U" if lk == "US" else "UW"])
	return str(FormatiLeghe.def(lk)["name"])


func _sotto_lega(lk: String) -> String:
	if lk == "IT":
		return "Serie A, B e C · 46 squadre"
	if lk == "US" or lk == "UW":
		return "48 club · 8 Conference"
	return str(FormatiLeghe.def(lk)["sub"])


## I gruppi in cui si divide l'elenco dei club: [chiave, nome].
func _gruppi(lk: String) -> Array:
	if lk == "IT":
		return ["A", "B", "C"].map(func(s: String) -> Array: return [s, Campionato.SERIES_NAME[s]])
	if lk == "US" or lk == "UW":
		return StagioneUsa.ck().map(func(c: String) -> Array: return [c, StagioneUsa.conf_name(c)])
	return (FormatiLeghe.def(lk)["tiers"] as Array).map(func(t: Dictionary) -> Array: return [t["id"], t["name"]])


## I club di un gruppo, con la loro forza: [nome, forza].
func _club(lk: String, g: String) -> Array:
	var out: Array = []
	if lk == "IT":
		for n in Dati.italia()["serie"][g]:
			out.append([n, int(Js.arrotonda(Torneo.forza(n)))])
	elif lk == "US" or lk == "UW":
		var team: Dictionary = ClubUsa.team()
		for n in ClubUsa.clubs(lk):
			if team[n]["conf"] == g:
				out.append([n, int(Js.arrotonda(float(team[n]["power"])))])
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	else:
		var by: Dictionary = FormatiLeghe.by()
		for n in Mondo.ln_clubs(lk):
			if by[n]["t"] == g:
				out.append([n, int(Js.arrotonda(float(by[n]["p"])))])
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


func _mostra() -> void:
	ContestoTesti.dichiara(self, _div == "w")
	svuota()
	if _div == "":
		_mostra_divisione()
	elif _lega == "":
		_mostra_leghe()
	else:
		_mostra_club()


func _indietro(a_capo: Callable) -> void:
	var b: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	b.pressed.connect(a_capo)
	corpo.add_child(b)


func _mostra_divisione() -> void:
	var nota: Label = TemaPixel.etichetta("Vuoi allenare una squadra maschile o femminile? Le due divisioni sono separate: le squadre femminili giocano solo tra loro.", 17, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(nota)
	for d in [["m", "Maschile"], ["w", "Femminile"]]:
		var n: int = LEGHE_ORDINE.filter(func(lk: String) -> bool: return _donne(lk) == (d[0] == "w")).size()
		var b: Button = TemaPixel.pulsante("%s · %d campionati" % [d[1], n], "go" if d[0] == "m" else "sec")
		b.pressed.connect(func() -> void:
			_div = d[0]
			_mostra())
		corpo.add_child(b)


func _mostra_leghe() -> void:
	_indietro(func() -> void:
		_div = ""
		_mostra())
	var nota: Label = TemaPixel.etichetta("Dove vuoi allenare? Più avanti puoi ricevere offerte anche dagli altri campionati.", 17, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(nota)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	scorri.add_child(lista)
	for lk in LEGHE_ORDINE.filter(func(x: String) -> bool: return _donne(x) == (_div == "w")):
		var n_club: int = 0
		for g in _gruppi(lk):
			n_club += _club(lk, g[0]).size()
		var b: Button = TemaPixel.pulsante("%s\n%s · %d squadre" % [_nome_lega(lk), _sotto_lega(lk), n_club], "sec")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			_lega = lk
			_gruppo = _gruppi(lk)[0][0]
			_mostra())
		lista.add_child(b)


func _mostra_club() -> void:
	_indietro(func() -> void:
		_lega = ""
		_mostra())
	if _lega == "IT":   # PWA: «Squadra del cuore» o «Subentrato» (una squadra in crisi ti chiama a una giornata dalla fine)
		var modi: HBoxContainer = HBoxContainer.new()
		modi.add_theme_constant_override("separation", 6)
		for m in [["cuore", "Squadra del cuore"], ["sub", "Subentrato"]]:
			var bm: Button = TemaPixel.pulsante(m[1], "acceso" if _modo == m[0] else "sec")
			bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bm.pressed.connect(func() -> void:
				_modo = m[0]
				_relief = ""
				_mostra())
			modi.add_child(bm)
		corpo.add_child(modi)
	var gruppi: Array = _gruppi(_lega)
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 6)
	var barra: ScrollContainer = ScrollContainer.new()
	barra.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	barra.custom_minimum_size = Vector2(0, 52)
	barra.add_child(tab)
	for g in gruppi:
		var b: Button = TemaPixel.pulsante(str(g[1]), "acceso" if g[0] == _gruppo else "sec")
		b.pressed.connect(func() -> void:
			_gruppo = g[0]
			_mostra())
		tab.add_child(b)
	corpo.add_child(barra)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	scorri.add_child(lista)
	var nome_gruppo: String = ""
	for g in gruppi:
		if g[0] == _gruppo:
			nome_gruppo = str(g[1])
	if _lega == "IT" and _modo == "sub":
		_mostra_subentro(lista)
		return
	for c in _club(_lega, _gruppo):
		var n: String = c[0]
		var b2: Button = TemaPixel.pulsante("%s · forza %d" % [n, c[1]], "sec")
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.pressed.connect(func() -> void: conferma("Iniziare con %s?" % n, "Parti con la rosa di %s (%s, %s). La carriera si salva da sola nello slot %d." % [n, _nome_lega(_lega), nome_gruppo, CarrieraApp.slot], "Inizia", false, func() -> void: _inizia(n)))
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lista.add_child(StemmaClub.accanto(n, 22, b2))


## PWA: la scheda «Subentrato»: una delle cinque squadre piu' deboli della serie; hai una sola partita per salvarla.
func _mostra_subentro(lista: VBoxContainer) -> void:
	var nota: Label = TemaPixel.etichetta("Scegli la serie: una squadra in crisi ti chiama a una giornata dalla fine. Hai una sola partita per salvarla; poi comincia l’estate.", 15, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lista.add_child(nota)
	var serie: Dictionary = Dati.italia()["team"]
	if _relief == "" or not serie.has(_relief) or serie[_relief]["series"] != _gruppo:
		_relief = Allenatore.relief_offer(_gruppo, null, ContestoCarriera.new(randi() & 0x7FFFFFFF))
	var n: String = _relief
	var nome_n: Label = TemaPixel.etichetta(n, 24, TemaPixel.ACCENT)
	lista.add_child(StemmaClub.accanto(n, 48, nome_n))
	lista.add_child(TemaPixel.etichetta("%s · forza %d" % [Campionato.SERIES_NAME[_gruppo], int(Js.arrotonda(Torneo.forza(n)))], 17, TemaPixel.INK))
	var d: Label = TemaPixel.etichetta("La squadra è in piena crisi e lotta per non retrocedere. Il presidente cerca un nuovo allenatore: hai una sola partita per salvarla, poi comincia l’estate.", 16, TemaPixel.MUTE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lista.add_child(d)
	var acc: Button = TemaPixel.pulsante("Accetta", "go")
	acc.pressed.connect(func() -> void: _inizia(n, true))
	lista.add_child(acc)
	var alt: Button = TemaPixel.pulsante("Un’altra squadra", "sec")
	alt.pressed.connect(func() -> void:
		_relief = Allenatore.relief_offer(_gruppo, n, ContestoCarriera.new(randi() & 0x7FFFFFFF))
		_mostra())
	lista.add_child(alt)


func _inizia(nome: String, subentro: bool = false) -> void:
	SchermataCarrieraAllenatore.apri_nuova(nome, subentro)   # prima l'allenatore e la difficolta': la carriera nasce con «Inizia la carriera»
	get_tree().change_scene_to_file("res://app/schermate/carriera_allenatore.tscn")
