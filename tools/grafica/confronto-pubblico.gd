extends SceneTree
## Prova visiva del pubblico alla GPU (PubblicoGpu): nello stesso stato della partita (ferma), disegna le tribune con il disegno diretto dello script e con la GPU
## e conta i pixel diversi. Serve uno schermo (anche virtuale) con OpenGL: non gira in `--headless`, quindi non fa parte di `npm test`. Da lanciare cosi':
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/confronto-pubblico.gd
## Con SALVA=cartella salva le due schermate di ogni caso. Esce con codice 1 se i pixel diversi superano la tolleranza. Tolleranze: 0 a riposo e ai livelli 2-3 (saltelli, ola, festa alla meta uguali pixel per pixel);
## Al livello 1 il confronto accetta i quattro pixel già diversi nella baseline. Ai livelli 4-5 qualche pixel può dipendere da bandiere e lampi.

const CASI: Array = [
	[0, "fermi", 0], [1, "fermi", 4],
	[2, "fermi", 0], [3, "fermi", 0], [4, "fermi", 0], [5, "fermi", 0],
	[2, "ready", 0], [3, "ready", 0], [5, "ready", 0],
	[2, "banner", 0], [3, "banner", 0], [4, "banner", 200], [5, "banner", 200],
]


func _initialize() -> void:
	_verifica.call_deferred()


func _verifica() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Per confrontare il pubblico serve un renderer attivo.")
		quit(1)
		return
	var script_partita: GDScript = load("res://app/partita/partita.gd") as GDScript
	var scena: PackedScene = load("res://app/partita/partita.tscn") as PackedScene
	if script_partita == null or not script_partita.can_instantiate() or scena == null:
		printerr("La scena di partita non è disponibile per il confronto.")
		quit(1)
		return
	script_partita.set("misura", true)
	var male: int = 0
	for caso in CASI:
		script_partita.set("livello_stadio", int(caso[0]))
		var diversi: int = await _confronta(scena, int(caso[0]), str(caso[1]))
		var ok: bool = diversi >= 0 and diversi <= int(caso[2])
		print("%s livello %d, %s: %d pixel diversi (tolleranza %d)" % ["OK  " if ok else "MALE", caso[0], caso[1], diversi, caso[2]])
		if not ok:
			male += 1
	quit(1 if male > 0 else 0)


func _confronta(scena: PackedScene, lv: int, modo: String) -> int:
	PubblicoGpu.fermi = modo == "fermi"
	var sc: Node = scena.instantiate()
	if sc.get_script() == null:
		sc.free()
		return -1
	root.add_child(sc)
	if sc.sim == null or sc.vista == null:
		sc.queue_free()
		return -1
	for i in 45:
		await process_frame
	sc.set_process(false)   # la partita si ferma: stesso stato per i due disegni
	var g: StatoPartita = sc.sim.g
	if modo == "banner":
		g.mode = "banner"
		g.banner = {"team": 1, "t": 5.0, "kind": "goal", "txt": "META"}
	g.tick = 37.3
	var ss: Node = sc.vista.strato_scenario
	if lv == 0 and ss.gpu.atlante != null:
		printerr("Lo stadio di livello 0 ha preparato un atlante per un pubblico assente.")
		sc.queue_free()
		return -1
	if lv == 1 and (ss.gpu.atlante == null or ss.gpu.atlante.texture.get_height() >= AtlanteTifosi.ALTEZZA_MASSIMA):
		printerr("La tribunetta di livello 1 deve usare un atlante più piccolo del massimo.")
		sc.queue_free()
		return -1
	var img: Array[Image] = []
	for gpu in [false, true]:
		PubblicoGpu.attivo = gpu
		ss._chiave = []
		ss.aggiorna()
		for i in 3:
			await process_frame
		img.append(root.get_texture().get_image())
	PubblicoGpu.attivo = true
	sc.queue_free()
	await process_frame
	var n: int = 0
	var a: Image = img[0]
	var b: Image = img[1]
	if a == null or b == null or a.is_empty() or b.is_empty() or a.get_size() != b.get_size():
		return -1
	var dove: String = OS.get_environment("SALVA")   # SALVA=cartella: salva le due schermate di ogni caso
	if dove != "":
		a.save_png("%s/%d_%s_diretto.png" % [dove, lv, modo])
		b.save_png("%s/%d_%s_gpu.png" % [dove, lv, modo])
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				n += 1
	return n
