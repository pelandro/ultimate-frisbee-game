extends SceneTree
## Prova visiva del pubblico alla GPU (PubblicoGpu): nello stesso stato della partita (ferma), disegna le tribune con il disegno diretto dello script e con la GPU
## e conta i pixel diversi. Serve uno schermo (anche virtuale) con OpenGL: non gira in `--headless`, quindi non fa parte di `npm test`. Da lanciare cosi':
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/confronto-pubblico.gd
## Con SALVA=cartella salva le due schermate di ogni caso. Esce con codice 1 se i pixel diversi superano la tolleranza. Tolleranze: 0 a riposo e ai livelli 2-3 (saltelli, ola, festa alla meta uguali pixel per pixel);
## ai livelli 4-5 qualche pixel per le bandiere e i lampi delle macchine fotografiche, che alla GPU scelgono altri tifosi (docs/DIFFERENZE-NOTE.md).

const CASI: Array = [
	[2, "fermi", 0], [3, "fermi", 0], [4, "fermi", 0], [5, "fermi", 0],
	[2, "ready", 0], [3, "ready", 0], [5, "ready", 0],
	[2, "banner", 0], [3, "banner", 0], [4, "banner", 200], [5, "banner", 200],
]


func _initialize() -> void:
	var male: int = 0
	for caso in CASI:
		var diversi: int = await _confronta(int(caso[0]), str(caso[1]))
		var ok: bool = diversi <= int(caso[2])
		print("%s livello %d, %s: %d pixel diversi (tolleranza %d)" % ["OK  " if ok else "MALE", caso[0], caso[1], diversi, caso[2]])
		if not ok:
			male += 1
	quit(1 if male > 0 else 0)


func _confronta(lv: int, modo: String) -> int:
	PartitaApp.misura = true
	PartitaApp.livello_stadio = lv
	PubblicoGpu.fermi = modo == "fermi"
	var sc: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 45:
		await process_frame
	sc.set_process(false)   # la partita si ferma: stesso stato per i due disegni
	var g: StatoPartita = sc.sim.g
	if modo == "banner":
		g.mode = "banner"
		g.banner = {"team": 1, "t": 5.0, "kind": "goal", "txt": "META"}
	g.tick = 37.3
	var ss: StratoScenario = sc.vista.strato_scenario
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
	var dove: String = OS.get_environment("SALVA")   # SALVA=cartella: salva le due schermate di ogni caso
	if dove != "":
		a.save_png("%s/%d_%s_diretto.png" % [dove, lv, modo])
		b.save_png("%s/%d_%s_gpu.png" % [dove, lv, modo])
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				n += 1
	return n
