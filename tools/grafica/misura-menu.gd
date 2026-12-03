extends SceneTree
## Misura da riga di comando, con renderer attivo e una cartella dati temporanea.
## Il caricamento sincrono di riferimento si usa solo nel checkout privo di Navigazione.

const FOTOGRAMMI: int = 180
const SCADENZA: int = 600
const ASSESTAMENTO: int = 30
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
	var impostazioni: Node = root.get_node("Impostazioni")
	impostazioni.set("primo_avvio", false)
	impostazioni.call("imposta", "lingua_chiedi", false)
	impostazioni.call("imposta", "stat_avviso", true)
	impostazioni.call("imposta", "statistiche", false)
	impostazioni.call("imposta", "suggerimenti", false)
	if menu.begins_with("carriera_"):
		ArchivioCarriera.cartella = "user://misura_menu/"
		CarrieraApp.slot = 1
		CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
		CarrieraApp.ctx.rng = Rng.new(2026)
		CarrieraApp.sv = AvvioCarriera.inizia("BFD La Fotta Offence", CarrieraApp.ctx, {"slot": 1})
		CarrieraApp.sv.d["diff"] = "easy"
		CarrieraApp.salva()
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
		Sponsor.sp_choose(CarrieraApp.sv, 1)
		for avviso: Dictionary in CarrieraApp.sv.d.get("alerts", []):
			avviso["sh"] = true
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
		var completa: int = 0
		var stabile: int = 0
		var frame_completa: int = -1
		var lavori: Array[Node] = []
		for f in SCADENZA:
			await RenderingServer.frame_post_draw
			var ora: int = Time.get_ticks_usec()
			intervalli.append((ora - precedente) / 1000.0)
			precedente = ora
			if _pronta > 0 and primo == 0:
				primo = ora
				for n: Node in current_scene.get_children():
					if n.has_signal("completata"):
						lavori.append(n)
			if primo == 0:
				continue
			if interattiva == 0 and _comandi(current_scene, menu):
				interattiva = ora
				if menu == "partita_veloce" and argomenti.has("--avvio-immediato"):
					print("GIOCA ABILITATO %.1f ms" % ((ora - inizio) / 1000.0))
					quit(await _avvia_partita())
					return
			if interattiva > 0 and completa == 0 and _finita(current_scene, lavori, menu):
				completa = ora
				frame_completa = f
			if frame_completa >= 0 and f - frame_completa >= ASSESTAMENTO and stabile == 0:
				stabile = ora
			if f >= FOTOGRAMMI - 1 and stabile != 0:
				break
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
		print("MENU %s %d invio=%.1f risorsa=%.1f istanza=%.1f pronta=%.1f visibile=%.1f interattiva=%.1f completa=%.1f stabile=%.1f media=%.1f mediana=%.1f p95=%.1f max=%.1f >16.7=%d >20=%d >30=%d" % [
			menu, giro, attesa_processo / 1000.0, caricamento / 1000.0, istanza / 1000.0, (_pronta - inizio) / 1000.0,
			(primo - inizio) / 1000.0, (interattiva - inizio) / 1000.0 if interattiva > 0 else -1.0, (completa - inizio) / 1000.0 if completa > 0 else -1.0,
			(stabile - inizio) / 1000.0 if stabile > 0 else -1.0, stat[0], stat[1], stat[2], stat[3], stat[4], stat[5], stat[6]])
		if argomenti.has("--avvio") and menu == "partita_veloce" and giro == 0 and interattiva > 0:
			var esito: int = await _avvia_partita()
			if esito != 0:
				quit(esito)
				return
		unload_current_scene()
		await process_frame
	quit()


func _avvia_partita() -> int:
	var gioca: Button = current_scene.find_child("gioca", true, false) as Button
	var istante: int = Time.get_ticks_usec()
	gioca.pressed.emit()
	for i in SCADENZA:
		await RenderingServer.frame_post_draw
		if current_scene != null and current_scene.scene_file_path == "res://app/partita/partita.tscn":
			print("AVVIO PARTITA %.1f ms" % ((Time.get_ticks_usec() - istante) / 1000.0))
			return 0
	printerr("La partita non si è aperta durante la misura.")
	return 1


## Elementi principali delle fixture. Controlla che il tasto sia presente,
## visibile e abilitato, e che le liste abbiano già una prima scelta.
func _comandi(scena: Node, menu: String) -> bool:
	if scena.has_method("finestra_aperta") and scena.call("finestra_aperta"):
		return false
	match menu:
		"partita_veloce":
			return _tasto(scena, "gioca") and _tasto(scena, "scegli_a")
		"carriera_mercato":
			return _tasto(scena, "solo_possibili") and _tasto(scena, "dettagli")
		"carriera_rosa":
			return _tasto(scena, "carta*")
		"carriera_campionato":
			return _tasto(scena, "linguetta_*")
		"carriera_club":
			return _tasto(scena, "info_*")
		"carriera_home":
			return _tasto(scena, "gioca")
		"torneo":
			return _tasto(scena, "crea")
		"ut_modalita":
			return _tasto(scena, "mod_computer") and _tasto(scena, "mod_online")
		"guida":
			return scena.get("_lista").get_child_count() > 0 and scena.get("_schede").size() > 0
		"tutorial":
			return _tasto(scena, "capitolo_*")
		"main":
			return scena.get_node_or_null("scelta_lingua") == null and _tasto(scena, "altro")
	return false


func _tasto(scena: Node, nome: String) -> bool:
	var b: BaseButton = scena.find_child(nome, true, false) as BaseButton
	return b != null and b.is_visible_in_tree() and not b.disabled


func _finita(scena: Node, lavori: Array[Node], menu: String) -> bool:
	for lavoro: Node in lavori:
		if bool(lavoro.call("in_corso")) if lavoro.has_method("in_corso") else lavoro.is_processing():
			return false
	if menu == "torneo":
		return scena.get("_senza_forza").is_empty()
	if menu == "ut_modalita":
		return CarteUt.pronto()
	return true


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
