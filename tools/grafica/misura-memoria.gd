extends SceneTree
## Apre le stesse schermate a rotazione, con rilevazioni sempre sulla Guida.

const SCHERMATE: Array[String] = ["main", "partita_veloce", "carriera_rosa", "carriera_mercato", "torneo", "tutorial", "guida"]
const GIRI: int = 15
const SCADENZA_US: int = 10000000


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	ReteApp.collegata = true
	ArchivioCarriera.cartella = "user://misura_memoria/"
	CarrieraApp.slot = 1
	CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
	CarrieraApp.ctx.rng = Rng.new(2026)
	CarrieraApp.sv = AvvioCarriera.inizia("BFD La Fotta Offence", CarrieraApp.ctx, {"slot": 1})
	CarrieraApp.sv.d["diff"] = "easy"
	CarrieraApp.salva()
	PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
	var impostazioni: Node = root.get_node("Impostazioni")
	impostazioni.call("imposta", "lingua_chiedi", false)
	impostazioni.call("imposta", "stat_avviso", true)
	impostazioni.call("imposta", "statistiche", false)
	var nav: Node = root.get_node("Navigazione")
	for giro in range(1, GIRI + 1):
		for nome in SCHERMATE:
			var percorso: String = "res://app/main.tscn" if nome == "main" else "res://app/schermate/%s.tscn" % nome
			nav.call("apri", percorso)
			var scadenza: int = Time.get_ticks_usec() + SCADENZA_US
			while current_scene == null or current_scene.scene_file_path != percorso:
				if Time.get_ticks_usec() >= scadenza:
					printerr("Scena non aperta durante la misura: " + percorso)
					quit(1)
					return
				await process_frame
			for f in 12:
				await process_frame
		if giro == 1 or giro % 5 == 0:
			for f in 45:
				await process_frame
			_rileva("%d cambi" % (giro * SCHERMATE.size()), nav)
	unload_current_scene()
	for f in 45:
		await process_frame
	_rileva("senza scena", nav)
	quit()


func _rileva(etichetta: String, nav: Node) -> void:
	var lavori: Node = nav.get("lavori") if "lavori" in nav else null
	var attivi: String = str((lavori.get("_turni") as Array).size()) if lavori != null else "n/d"
	print("MEMORIA %s nodi=%d oggetti=%d risorse=%d heap_kib=%d scene_in_cache=%d lavori=%s" % [
		etichetta, get_node_count(), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), OS.get_static_memory_usage() / 1024,
		(nav.get("_cache") as Dictionary).size(), attivi])
