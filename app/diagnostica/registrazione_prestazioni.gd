class_name RegistrazionePrestazioni
extends RefCounted
## Diari a finestre per le partite giocate e per la navigazione su build di debug.

const FINESTRA_US: int = 30000000
const PRIMI_INTERVALLI: int = 30

var _file: FileAccess
var _precedente_us: int = 0
var _inizio_us: int = 0
var _id: int = 0
var _visite: Dictionary[String, int] = {}
var _scena: String = ""
var _visita: int = 0
var _n: int = 0
var _serie: Dictionary = {}
var _eventi: Array[Dictionary] = []
var _callback_omessi: int = 0
var _picchi: Dictionary = {}
var _metadati: Dictionary = {}


func apri() -> bool:
	var percorso: String = "user://profilazione-%d.jsonl" % int(Time.get_unix_time_from_system() * 1000)
	_file = FileAccess.open(percorso, FileAccess.WRITE)
	if _file == null:
		push_warning("Impossibile scrivere " + percorso)
		return false
	_scrivi({"tipo": "sessione", "formato": 1, "unix_ms": int(Time.get_unix_time_from_system() * 1000),
		"t_us": Time.get_ticks_usec(), "piattaforma": OS.get_name(), "versione_os": OS.get_version(),
		"dispositivo": OS.get_model_name(),
		"godot": Engine.get_version_info()["string"], "renderer": RenderingServer.get_current_rendering_method(),
		"adattatore": RenderingServer.get_video_adapter_name(), "risoluzione": [
			DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]})
	_file.flush()
	print_verbose("Profilazione prestazioni: ", ProjectSettings.globalize_path(percorso))
	return true


func fotogramma(scena: Node) -> void:
	var ora: int = Time.get_ticks_usec()
	var id: int = scena.get_instance_id() if scena != null else 0
	var intervallo: float = (ora - _precedente_us) / 1000.0
	var valido: bool = _precedente_us > 0
	_precedente_us = ora
	if id != _id:
		var percorso: String = scena.scene_file_path if scena != null else ""
		salva(ora, percorso)
		_id = id
		_scena = percorso
		_visita = _visite.get(_scena, 0) + 1
		_visite[_scena] = _visita
		_n = 0
		_inizio_us = ora
		evento("ingresso", {"intervallo_disegno_ms": intervallo if valido else null})
		return
	if not valido:
		_inizio_us = ora
		return
	var fase: String = str(scena.call("fase_profilazione")) if scena != null and scena.has_method("fase_profilazione") else "schermata"
	var gruppo: String = ("inizio/" if _n < PRIMI_INTERVALLI else "regime/") + fase
	var campioni: Dictionary = _serie.get_or_add(gruppo, {})
	aggiungi(campioni, "intervallo_ms", intervallo)
	if scena != null and scena.has_method("campiona_profilazione"):
		scena.call("campiona_profilazione", campioni, _metadati)
	var picco: Dictionary = _picchi.get(gruppo, {})
	if intervallo > float(picco.get("intervallo_ms", 0.0)):
		picco = {"t_us": ora}
		for voce: String in campioni:
			picco[voce] = campioni[voce][-1]
		_picchi[gruppo] = picco
	_n += 1
	if ora - _inizio_us >= FINESTRA_US:
		salva(ora, _scena)


static func aggiungi(campioni: Dictionary, chiave: String, valore: float) -> void:
	if not campioni.has(chiave):
		campioni[chiave] = PackedFloat64Array()
	campioni[chiave].append(valore)


func evento(tipo: String, dati: Dictionary) -> void:
	# La coda resta limitata anche se il renderer smette di produrre fotogrammi.
	if tipo == "callback_lento" and _eventi.size() >= 256:
		_callback_omessi += 1
	else:
		_eventi.append({"tipo": tipo, "t_us": Time.get_ticks_usec(), "dati": dati})


func sospendi() -> void:
	salva(Time.get_ticks_usec(), _scena)
	_precedente_us = 0


func salva(ora: int, scena_memoria: String) -> void:
	if _serie.is_empty() and _eventi.is_empty():
		return
	var risultati: Dictionary = {}
	for gruppo: String in _serie:
		var campioni: Dictionary = _serie[gruppo]
		var statistiche: Dictionary = {}
		for chiave: String in campioni:
			statistiche[chiave] = CampioniPrestazioni.statistiche(campioni[chiave])
		var intervalli: Dictionary = statistiche["intervallo_ms"]
		risultati[gruppo] = {"fps": 1000.0 / maxf(intervalli["media"], 0.001), "tempi": statistiche,
			"intervalli_ms": campioni["intervallo_ms"], "picco": _picchi.get(gruppo, {})}
	_scrivi({"tipo": "finestra", "inizio_us": _inizio_us, "fine_us": ora, "scena": _scena,
		"visita": _visita, "gruppi": risultati, "eventi": _eventi, "callback_omessi": _callback_omessi,
		"partita": _metadati,
		"scena_memoria": scena_memoria, "memoria": CampioniPrestazioni.memoria()})
	_file.flush()
	_serie.clear()
	_eventi.clear()
	_callback_omessi = 0
	_picchi.clear()
	_metadati.clear()
	_inizio_us = ora


func _scrivi(dati: Dictionary) -> void:
	_file.store_line(JSON.stringify(dati))
