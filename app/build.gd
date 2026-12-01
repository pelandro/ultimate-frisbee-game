extends Node
## Identità della build (autoload «Build»): versione, commit, ramo, data, piattaforma e tipo.
## In CI la pipeline scrive res://build_info.json prima dell'esportazione (versione, commit, ramo, data, piattaforma, tipo);
## sul proprio computer il file non c'è e i campi mancanti si completano con i valori del progetto e del sistema («locale»).
## Così ogni build si riconosce e le versioni non si confondono (docs/CONTRATTI.md, «Build e segreti»).

const PERCORSO_INFO := "res://build_info.json"
const CAMPI: Array[String] = ["versione", "commit", "ramo", "data", "piattaforma", "tipo"]

var info: Dictionary = {}


func _ready() -> void:
	info = carica(PERCORSO_INFO)


## Legge il file delle informazioni (se esiste) e completa i campi mancanti.
func carica(percorso: String) -> Dictionary:
	var letto: Dictionary = {}
	if FileAccess.file_exists(percorso):
		# JSON.new().parse() restituisce un codice d'errore senza scrivere nel registro (parse_string lo farebbe: rumore che nasconde gli errori veri)
		var json: JSON = JSON.new()
		if json.parse(FileAccess.get_file_as_string(percorso)) == OK and json.data is Dictionary:
			letto = json.data
	return completa(letto, versione_progetto(), nome_piattaforma(), tipo_predefinito())


## Unisce quanto letto dal file con i valori di riserva. Un campo che non è un testo non vuoto si scarta
## (il file viene dalla pipeline, ma un file rovinato non deve far partire l'app con valori strani).
static func completa(letto: Dictionary, versione: String, piattaforma: String, tipo: String) -> Dictionary:
	var r: Dictionary = {
		"versione": versione,
		"commit": "locale",
		"ramo": "locale",
		"data": "",
		"piattaforma": piattaforma,
		"tipo": tipo,
	}
	for campo in CAMPI:
		var valore: Variant = letto.get(campo)
		if valore is String and not (valore as String).is_empty():
			r[campo] = valore
	return r


static func versione_progetto() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func nome_piattaforma() -> String:
	return OS.get_name()


static func tipo_predefinito() -> String:
	return "debug" if OS.is_debug_build() else "release"


## Testo breve da mostrare sotto il titolo, per esempio «v0.1.0 · a1b2c3d · Android · debug».
func descrizione() -> String:
	var commit: String = info.get("commit", "locale")
	return "v%s · %s · %s · %s" % [info.get("versione", "?"), commit.substr(0, 7), info.get("piattaforma", "?"), info.get("tipo", "?")]
