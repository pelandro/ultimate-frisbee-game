extends Control
## Schermata di avvio provvisoria (tappa M2 del piano): mostra il titolo e l'identità della build.
## Serve a provare che il progetto parte su ogni piattaforma; la vera schermata del titolo arriva con la tappa M6.

@onready var _versione: Label = %Versione


func _ready() -> void:
	_versione.text = Build.descrizione()
	# banco di prova delle prestazioni grafiche (cancello G1): con --banco parte subito, altrimenti un pulsante provvisorio
	if OS.get_cmdline_user_args().has("--banco"):
		_apri_banco.call_deferred()
		return
	if OS.get_cmdline_user_args().has("--banco-motore"):
		_apri_banco_motore.call_deferred()
		return
	if OS.get_cmdline_user_args().has("--misura-stadio"):
		PartitaApp.livello_stadio = 5
		_apri_misura.call_deferred()
		return
	if OS.get_cmdline_user_args().has("--misura-partita"):
		_apri_misura.call_deferred()
		return
	if OS.get_cmdline_user_args().has("--partita"):
		_apri_partita.call_deferred()
		return
	var b: Button = Button.new()
	b.text = "Prova prestazioni grafiche"
	b.position = Vector2(12, 12)
	b.pressed.connect(_apri_banco)
	add_child(b)
	var m: Button = Button.new()
	m.text = "Prova costo del motore"
	m.position = Vector2(12, 64)
	m.pressed.connect(_apri_banco_motore)
	add_child(m)
	var pv: Button = Button.new()
	pv.text = "Partita veloce (squadre italiane)"
	pv.position = Vector2(12, 272)
	pv.pressed.connect(func() -> void:
		PartitaApp.veloce = {}
		get_tree().change_scene_to_file("res://app/schermate/partita_veloce.tscn"))
	add_child(pv)
	var im: Button = Button.new()
	im.text = "Impostazioni"
	im.position = Vector2(12, 324)
	im.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://app/schermate/impostazioni.tscn"))
	add_child(im)
	var pa: Button = Button.new()
	pa.text = "Partita di prova"
	pa.position = Vector2(12, 116)
	pa.pressed.connect(_apri_partita)
	add_child(pa)
	var ms: Button = Button.new()
	ms.text = "Misura partita (stadio grande)"
	ms.position = Vector2(12, 220)
	ms.pressed.connect(func() -> void:
		PartitaApp.livello_stadio = 5
		_apri_misura())
	add_child(ms)
	var mi: Button = Button.new()
	mi.text = "Misura partita (motore e grafica)"
	mi.position = Vector2(12, 168)
	mi.pressed.connect(func() -> void:
		PartitaApp.livello_stadio = -1
		_apri_misura())
	add_child(mi)


func _apri_banco() -> void:
	get_tree().change_scene_to_file("res://app/diagnostica/banco_prestazioni.tscn")


func _apri_banco_motore() -> void:
	get_tree().change_scene_to_file("res://app/diagnostica/banco_motore.tscn")


func _apri_partita() -> void:
	PartitaApp.veloce = {}
	PartitaApp.misura = false
	PartitaApp.livello_stadio = -1
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")


func _apri_misura() -> void:
	PartitaApp.misura = true
	get_tree().change_scene_to_file("res://app/partita/partita.tscn")
