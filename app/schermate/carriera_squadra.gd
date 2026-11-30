class_name SchermataCarrieraSquadra
extends GuscioSchermata
## La scelta della squadra con cui iniziare la carriera (PWA: schermata «team», renderTeams): Serie A, B e C con la forza di ognuna. Provvisoria (tappa M6): mancano scelta dell'allenatore,
## anteprima della rosa e gli altri campionati (M9).

var _serie: String = "C"


func _ready() -> void:
	costruisci("Scegli la squadra", "res://app/schermate/carriera_slot.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 6)
	for s in ["A", "B", "C"]:
		var b: Button = TemaPixel.pulsante(Campionato.SERIES_NAME[s], "acceso" if s == _serie else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_serie = s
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
	for n in Dati.italia()["serie"][_serie]:
		var b2: Button = TemaPixel.pulsante("%s · forza %d" % [n, int(Js.arrotonda(Torneo.forza(n)))], "sec")
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.pressed.connect(func() -> void: conferma("Iniziare con %s?" % n, "Parti con la rosa vera di %s in %s. La carriera si salva da sola nello slot %d." % [n, Campionato.SERIES_NAME[_serie], CarrieraApp.slot], "Inizia", false, func() -> void: _inizia(n)))
		lista.add_child(b2)


func _inizia(nome: String) -> void:
	CarrieraApp.nuova(nome, CarrieraApp.slot)
	get_tree().change_scene_to_file("res://app/schermate/carriera_home.tscn")
