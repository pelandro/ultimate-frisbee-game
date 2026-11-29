class_name ServizioImpostazioni
extends Node
## Le impostazioni del giocatore (autoload «Impostazioni»), salvate in user://impostazioni.json. PWA: le chiavi di localStorage ultimate-audio, ultimate-effetti, ultimate-stacchi,
## ultimate-vento, ultimate-difesa (90-avvio/02-audio-ciclo.js, 20-ui/09-difesa-pull.js, 10-vento.js). Le chiavi e i nomi dei file della PWA non si riusano (regola dei salvataggi):
## qui un file solo, con un valore predefinito per ogni campo (un campo nuovo non rompe un file vecchio). Le altre impostazioni della PWA (comandi, dimensione dei pulsanti,
## lingua, suggerimenti...) arrivano con la tappa M6.

const PERCORSO: String = "user://impostazioni.json"
const PREDEFINITE: Dictionary = {
	"musica": true,       # la musica (menu e partita)
	"effetti": true,      # effetti e pubblico
	"stacchi": true,      # «Salti, tuffi e replay»: le scene laterali
	"meteo": true,        # vento, pioggia e neve
	"difesa": 0,          # 0 automatica, 1 manuale, 2 saltata
}

signal cambiata(nome: String)

var valori: Dictionary = PREDEFINITE.duplicate()
var percorso: String = PERCORSO


func _ready() -> void:
	carica()


## Legge il file: i campi che mancano restano al valore predefinito, quelli che non conosciamo si ignorano.
func carica() -> void:
	valori = PREDEFINITE.duplicate()
	if not FileAccess.file_exists(percorso):
		return
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(percorso)) != OK or not (json.data is Dictionary):
		return
	for k in PREDEFINITE:
		if (json.data as Dictionary).has(k) and typeof((json.data as Dictionary)[k]) == typeof(PREDEFINITE[k]):
			valori[k] = (json.data as Dictionary)[k]
		elif (json.data as Dictionary).has(k) and PREDEFINITE[k] is int and (json.data as Dictionary)[k] is float:
			valori[k] = int((json.data as Dictionary)[k])   # JSON legge i numeri come decimali


func salva() -> void:
	var f: FileAccess = FileAccess.open(percorso, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(valori, "\t") + "\n")


func ottieni(nome: String) -> Variant:
	return valori.get(nome, PREDEFINITE.get(nome))


func imposta(nome: String, v: Variant) -> void:
	if not PREDEFINITE.has(nome) or valori[nome] == v:
		return
	valori[nome] = v
	salva()
	cambiata.emit(nome)
	var audio: Node = get_node_or_null("/root/Audio") if is_inside_tree() else null
	if audio != null:
		if nome == "musica":
			audio.imposta_musica(bool(v))
		elif nome == "effetti":
			audio.imposta_effetti(bool(v))
