class_name SchermataCarrieraMercato
extends GuscioCarriera
## Il mercato (PWA: schermata «market», renderMarket in 50-schermate/03-mercato.js): giovani promesse, club alla tua portata, internazionali veri, svincolati. Per ognuno forza, eta', potenziale (che si
## stringe osservando il giocatore), prezzo, motivazione e perche' non si puo' comprare; acquisto con riepilogo e conferma. Provvisoria (tappa M6).

const SCHEDE: Array = [["all", "Tutti"], ["int", "Internazionali"], ["you", "Giovani"], ["free", "Svincolati"], ["sale", "In vendita"]]

var _scheda: String = "all"
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		get_tree().change_scene_to_file.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("Mercato", "res://app/schermate/carriera_home.tscn")
	aiuto("Mercato")
	if Consigli.mercato_nuovo(CarrieraApp.sv):   # PWA: showScreen('market'): il mercato nuovo ora e' visto
		CarrieraApp.sv.d["mkSeen"] = CarrieraApp.sv.d.get("mkN")
		CarrieraApp.salva()
	_mostra()
	fumetto.call_deferred("market")


## PWA: mkCat(m).
func _categoria(m: Dictionary) -> String:
	if m.get("star") or m.get("fc"):
		return "int"
	if m.get("kind") == "Giovane promessa":
		return "you"
	return "sale" if Js.vero(m.get("from")) else "free"


func _pot_txt(o: Dictionary) -> String:
	var r: Array = Progressione.pot_range(o)
	return str(int(r[0])) if r[0] == r[1] else "%d–%d" % [int(r[0]), int(r[1])]


func _breve(perche: String) -> String:
	if perche.contains("Rosa"):
		return "Rosa piena"
	if perche.contains("Fondi"):
		return "Fondi insufficienti"
	if perche.contains("titolare"):
		return "Vuole giocare"
	if perche.contains("Serie C"):
		return "Punta più in alto"
	return "Poca reputazione"


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	Tifosi.mk_reprice(sv)
	var mercato: Array = sv.d.get("market", [])
	corpo.add_child(TemaPixel.etichetta("Crediti %d · rosa %d/%d · reputazione %d: firmano giocatori fino a OVR %d%s" % [sv.cash, sv.squad.size(), RosaLinee.SQ_MAX, int(Js.arrotonda(sv.rep)), int(floorf(Economia.rep_cap(sv))), "  ·  " + _nota if _nota != "" else ""], 16, TemaPixel.ACCENT))
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 4)
	for s in SCHEDE:
		var n: int = mercato.size() if s[0] == "all" else mercato.filter(func(m: Dictionary) -> bool: return _categoria(m) == s[0]).size()
		var b: Button = TemaPixel.pulsante("%s %d" % [s[1], n], "acceso" if _scheda == s[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func() -> void:
			_scheda = s[0]
			_nota = ""
			_mostra())
		tab.add_child(b)
	corpo.add_child(tab)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	scorri.add_child(lista)
	var visti: int = 0
	for i in mercato.size():
		if _scheda == "all" or _categoria(mercato[i]) == _scheda:
			lista.add_child(_riga(sv, i))
			visti += 1
	if visti == 0:
		lista.add_child(TemaPixel.etichetta("Nessun giocatore in questa categoria." if not mercato.is_empty() else "Il mercato si apre dalla prossima giornata.", 17, TemaPixel.MUTE))


func _riga(sv: StatoCarriera, i: int) -> Control:
	var m: Dictionary = sv.d["market"][i]
	var o: Dictionary = m["o"]
	var perche: String = Mercato.can_sign(sv, m)
	var p: PanelContainer = TemaPixel.pannello()
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	t.add_child(TemaPixel.etichetta("%s%s" % [str(o.get("label", o.get("n"))), "  ★" if m.get("star") else ""], 19, TemaPixel.ACCENT if m.get("star") else TemaPixel.INK))
	var origine: String = str(m["from"]) if Js.vero(m.get("from")) else (str(m["nat"]) if Js.vero(m.get("nat")) else "svincolato")
	t.add_child(TemaPixel.etichetta("%s · %s · %d anni · OVR %d · pot. %s · %s" % [m["kind"], Overall.POS_NAME[Overall.pos_of(o)], int(o["age"]), Overall.ovr(o), _pot_txt(o), origine], 14, TemaPixel.MUTE))
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		var blocco: String = Mercato.mot_block(sv, m)
		t.add_child(TemaPixel.etichetta("%s%s" % [Tifosi.MOT[m["mot"]][0], (": " + blocco.to_lower()) if blocco != "" else ""], 13, TemaPixel.BAD if blocco != "" else TemaPixel.MUTE))
	var osserva: Button = TemaPixel.pulsante("Osserva · %d" % Mercato.scout_cost(sv, o), "sec")
	osserva.disabled = int(o.get("sk", 0)) >= 3 or sv.cash < Mercato.scout_cost(sv, o)
	osserva.add_theme_font_size_override("font_size", 14)
	osserva.pressed.connect(func() -> void:
		if Mercato.scout_player(sv, o):
			_nota = "Osservato %s: potenziale %s." % [str(o.get("label", o.get("n"))), _pot_txt(o)]
			CarrieraApp.salva()
		_mostra())
	r.add_child(osserva)
	var compra: Button = TemaPixel.pulsante("%d · %s" % [int(m["price"]), "Acquista" if perche == "" else _breve(perche)], "go" if perche == "" else "sec")
	compra.disabled = perche != ""
	compra.add_theme_font_size_override("font_size", 15)
	compra.pressed.connect(func() -> void: _riepilogo(sv, m))
	r.add_child(compra)
	return p


## PWA: mkBuySummary(m). Prezzo, crediti che restano, posto in rosa e chi sostituirebbe nel suo ruolo.
func _riepilogo(sv: StatoCarriera, m: Dictionary) -> void:
	var o: Dictionary = m["o"]
	var pos: String = Overall.pos_of(o)
	var stessi: Array = Js.ordina_stabile(sv.squad.filter(func(q: Dictionary) -> bool: return Overall.pos_of(q) == pos), func(a: Dictionary, b: Dictionary) -> float: return float(Overall.ovr(a) - Overall.ovr(b)))
	var dopo: int = sv.cash - int(m["price"])
	var testo: String = "%s · %s · %d anni · OVR %d · pot. %s\nPrezzo %d, ti restano %d crediti.\nRosa %d → %d su %d." % [str(o.get("label", o.get("n"))), Overall.POS_NAME[pos], int(o["age"]), Overall.ovr(o), _pot_txt(o), int(m["price"]), dopo, sv.squad.size(), sv.squad.size() + 1, RosaLinee.SQ_MAX]
	if not stessi.is_empty():
		var d: int = Overall.ovr(o) - Overall.ovr(stessi[0])
		testo += "\nNel suo ruolo: %s%d sul più debole (%s)." % ["+" if d > 0 else "", d, str(stessi[0].get("nick", "")) if Js.vero(stessi[0].get("nick")) else str(stessi[0]["name"])]
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		testo += "\nMotivazione: %s." % str(Tifosi.MOT[m["mot"]][0]).to_lower()
	conferma("Confermi l’acquisto?", testo, "Acquista per %d" % int(m["price"]), false, func() -> void:
		var k: int = (sv.d["market"] as Array).find(m)
		if k >= 0 and Mercato.sign_player(sv, CarrieraApp.ctx, k):
			_nota = "%s entra in rosa. Assegna una linea da Rosa." % str(o.get("label", o.get("n")))
			CarrieraApp.salva()
		_mostra())
