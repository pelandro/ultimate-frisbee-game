extends SceneTree
## Anteprima visiva delle schermate nelle altre lingue (il tedesco ha le scritte piu' lunghe): titolo, impostazioni, carriera, classifica e club. Usa lo slot 1 di una cartella di prova.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-lingue.gd [-- de]


func _initialize() -> void:
	ReteApp.collegata = true   # le anteprime non aprono mai il collegamento vero
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var lingua: String = a[0] if not a.is_empty() else "de"
	var dove: String = OS.get_environment("SALVA")
	await process_frame   # gli autoload rimettono la lingua salvata: si cambia dopo
	ServizioLingua.applica(lingua)
	ArchivioCarriera.cartella = "user://anteprima_lingue/"
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var visti: Dictionary = {}
	for k in Consigli.TIPS:
		visti[k] = 1
	CarrieraApp.sv.d["tips"] = visti
	var n: int = 0
	for nome in ["impostazioni", "carriera_home", "carriera_campionato", "carriera_club", "carriera_mercato", "ut_modalita"]:
		var s: Node = (load("res://app/schermate/%s.tscn" % nome) as PackedScene).instantiate()
		root.add_child(s)
		for i in 20:
			await process_frame
		n += 1
		if dove != "":
			root.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [dove, lingua, n, nome])
		s.queue_free()
		await process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit(0)
