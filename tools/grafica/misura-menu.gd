extends SceneTree
## Misura da riga di comando, con renderer attivo e una cartella dati temporanea.
## Il caricamento sincrono di riferimento si usa solo nel checkout privo di Navigazione.

const FOTOGRAMMI: int = 120
const FREDDO_E_RITORNI: int = 4

var _pronta: int = 0


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	if argomenti.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Indicare una schermata dopo -- e avviare Godot con un renderer.")
		quit(1)
		return
	var menu: String = argomenti[0]
	ReteApp.collegata = true
	if menu.begins_with("carriera_"):
		ArchivioCarriera.cartella = "user://misura_menu/"
		CarrieraApp.slot = 1
		CarrieraApp.nuova("BFD La Fotta Offence", 1)
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
	var percorso: String = "res://app/main.tscn" if menu == "main" else "res://app/schermate/%s.tscn" % menu
	if not ResourceLoader.exists(percorso, "PackedScene"):
		printerr("Scena non trovata: " + percorso)
		quit(1)
		return
	scene_changed.connect(func() -> void: _pronta = Time.get_ticks_usec())
	var servizio: Node = root.get_node_or_null("Navigazione")
	for giro in FREDDO_E_RITORNI:
		await RenderingServer.frame_post_draw
		var inizio: int = Time.get_ticks_usec()
		var precedente: int = inizio
		var primo: int = 0
		var interattiva: int = 0
		var caricamento: int = 0
		var istanza: int = 0
		var intervalli: Array[float] = []
		_pronta = 0
		if servizio == null:
			var scena: PackedScene = load(percorso) as PackedScene
			caricamento = Time.get_ticks_usec() - inizio
			var ora: int = Time.get_ticks_usec()
			change_scene_to_packed(scena)
			istanza = Time.get_ticks_usec() - ora
		else:
			servizio.call("apri", percorso)
		for f in FOTOGRAMMI:
			await RenderingServer.frame_post_draw
			var ora: int = Time.get_ticks_usec()
			intervalli.append((ora - precedente) / 1000.0)
			precedente = ora
			if _pronta > 0 and primo == 0:
				primo = ora
			if primo > 0 and interattiva == 0:
				if menu == "partita_veloce":
					var gioca: Button = current_scene.find_child("gioca", true, false) as Button
					if gioca != null and not gioca.disabled:
						interattiva = ora
				else:
					interattiva = ora
		if primo == 0:
			printerr("Scena non aperta durante la misura: " + percorso)
			quit(1)
			return
		var attesa_processo: int = 0
		if servizio != null:
			var tempi: Dictionary = servizio.get("ultimi_tempi")
			caricamento = tempi.get("attesa_risorse_us", 0)
			istanza = tempi.get("istanza_us", 0)
			attesa_processo = tempi.get("richiesta_risorse_us", 0)
		var stat: Array = _stat(intervalli)
		print("MENU %s %d invio=%.1f risorsa=%.1f istanza=%.1f pronta=%.1f visibile=%.1f interattiva=%.1f media=%.1f mediana=%.1f p95=%.1f max=%.1f >16.7=%d >20=%d >30=%d" % [
			menu, giro, attesa_processo / 1000.0, caricamento / 1000.0, istanza / 1000.0, (_pronta - inizio) / 1000.0,
			(primo - inizio) / 1000.0, (interattiva - inizio) / 1000.0 if interattiva > 0 else -1.0,
			stat[0], stat[1], stat[2], stat[3], stat[4], stat[5], stat[6]])
		unload_current_scene()
		await process_frame
	quit()


func _stat(ms: Array[float]) -> Array:
	ms.sort()
	var n: int = ms.size()
	var media: float = 0.0
	for x: float in ms:
		media += x / n
	return [media, (ms[(n - 1) / 2] + ms[n / 2]) / 2.0, ms[ceili(n * 0.95) - 1], ms.back(),
			ms.filter(func(x: float) -> bool: return x > 16.7).size(),
			ms.filter(func(x: float) -> bool: return x > 20.0).size(),
			ms.filter(func(x: float) -> bool: return x > 30.0).size()]
