class_name ServizioImpostazioni
extends Node
## Le impostazioni del giocatore (autoload «Impostazioni»), salvate con il servizio Salvataggi in user://impostazioni.json. PWA: le chiavi di localStorage ultimate-audio, ultimate-effetti, ultimate-stacchi,
## ultimate-vento, ultimate-difesa (90-avvio/02-audio-ciclo.js, 20-ui/09-difesa-pull.js, 10-vento.js). Le chiavi e i nomi dei file della PWA non si riusano (regola dei salvataggi):
## qui un file solo, con un valore predefinito per ogni campo (un campo nuovo non rompe un file vecchio). Tastiera e controller della PWA non ci sono ancora.

const PERCORSO: String = "user://impostazioni.json"
const SALVATAGGIO_V: int = 1
const PREDEFINITE: Dictionary = {
	"musica": true,       # la musica (menu e partita)
	"effetti": true,      # effetti e pubblico
	"stacchi": true,      # «Salti, tuffi e replay»: le scene laterali
	"meteo": true,        # vento, pioggia e neve
	"difesa": 0,          # 0 automatica, 1 manuale, 2 saltata
	"sensibilita": 2,     # lancio a trascinamento: 0 molto bassa ... 3 alta (PWA: SETT.ds)
	"pulsanti": 2,        # dimensione dei pulsanti di gioco: 0 molto piccoli ... 4 molto grandi (PWA: SETT.bs)
	"posizioni": {},      # centro dei pulsanti spostati, in frazioni dello schermo: {"throw"|"hammer"|"sprint": [x, y]} (PWA: SETT.pos)
	"colonna": 0,         # la colonna della carriera: 0 automatica (dal lato opposto al ritaglio dello schermo), 1 a destra, 2 a sinistra (PWA: SETT.rl)
	"suggerimenti": true, # i Primi passi nella prima partita (PWA: ultimate-suggerimenti)
	"statistiche": true,  # statistiche anonime d'uso (PWA: ultimate-stat-off al contrario)
	"stat_avviso": false, # l'avviso delle statistiche anonime e' gia' stato mostrato
	"cuore": {},          # la squadra del cuore di ogni campionato (PWA: ultimate-cuore): preferenza del dispositivo, non della carriera
	"lingua": "it",       # it, en, fr, de (PWA: ultimate-lingua)
	"lingua_chiedi": false, # primo avvio senza ancora una scelta: la finestra della lingua si ripropone (PWA: ultimate-lingua-chiedi)
}

signal cambiata(nome: String)

var valori: Dictionary = PREDEFINITE.duplicate()
var percorso: String = PERCORSO


## Il file non c'era all'avvio: chi apre il gioco per la prima volta sceglie la lingua.
var primo_avvio: bool = false


func _ready() -> void:
	primo_avvio = not FileAccess.file_exists(percorso)
	carica()
	ServizioLingua.applica(str(ottieni("lingua")))


func _exit_tree() -> void:
	ServizioLingua.chiudi()


## Legge il file: i campi che mancano restano al valore predefinito, quelli che non conosciamo si ignorano.
func carica() -> void:
	valori = PREDEFINITE.duplicate()
	var letto: Dictionary = Salvataggi.leggi("impostazioni", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		return
	var dati: Dictionary = Salvataggi.interi(letto["contenuto"])   # JSON legge i numeri come decimali
	for k in PREDEFINITE:
		if dati.has(k) and typeof(dati[k]) == typeof(PREDEFINITE[k]):
			valori[k] = dati[k]


func salva() -> void:
	Salvataggi.scrivi("impostazioni", percorso, valori, SALVATAGGIO_V)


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
