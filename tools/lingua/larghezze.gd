extends SceneTree
## Per le schermate troppo larghe in una lingua: stampa la catena di nodi che impone la larghezza minima. Uso: --script res://tools/lingua/larghezze.gd -- <lingua> <schermata>...


func _initialize() -> void:
	ReteApp.collegata = true
	var a: PackedStringArray = OS.get_cmdline_user_args()
	await process_frame
	ServizioLingua.applica(a[0])
	ArchivioCarriera.cartella = "user://prova_lingue/"
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	Layout.forzati = {"left": 48, "top": 0, "right": 48, "bottom": 20}
	for i in range(1, a.size()):
		var vp: SubViewport = SubViewport.new()
		vp.size = Layout.RISOLUZIONI[0]
		root.add_child(vp)
		var s: Control = (load("res://app/main.tscn" if a[i] == "main" else "res://app/schermate/%s.tscn" % a[i]) as PackedScene).instantiate() as Control
		vp.add_child(s)
		for f in 3:
			await process_frame
		print("== ", a[i])
		_scendi(s, 0)
		vp.queue_free()
		await process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit(0)


func _scendi(n: Node, liv: int) -> void:
	var largo: Node = null
	var w: float = -1.0
	for c in n.get_children():
		if c is Control and (c as Control).visible and (c as Control).get_combined_minimum_size().x > w:
			largo = c
			w = (c as Control).get_combined_minimum_size().x
	if largo == null:
		return
	var testo: String = str(largo.get("text")) if largo.get("text") != null else ""
	print("%s%s %d %s %s" % ["  ".repeat(liv), largo.get_class(), int(w), largo.name, testo])
	if largo is HBoxContainer or largo is GridContainer:
		for c in largo.get_children():
			if c is Control:
				print("%s- %s %d %s" % ["  ".repeat(liv + 1), c.get_class(), int((c as Control).get_combined_minimum_size().x), str(c.get("text")) if c.get("text") != null else ""])
	_scendi(largo, liv + 1)
