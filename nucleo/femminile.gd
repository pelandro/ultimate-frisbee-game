class_name Femminile
extends RefCounted
## Le formulazioni al femminile delle schermate Women (PWA: 20-ui/19-femminile.js). Logica pura: chi mostra il testo decide quando usarla.
## Prima le frasi (articoli, preposizioni articolate, aggettivi), poi le parole sole: l'ordine conta.

const FEM_PH: Array = [
	["tutti i giocatori", "tutte le giocatrici"],
	["i giocatori", "le giocatrici"],
	["dei giocatori", "delle giocatrici"],
	["ai giocatori", "alle giocatrici"],
	["dai giocatori", "dalle giocatrici"],
	["nei giocatori", "nelle giocatrici"],
	["sui giocatori", "sulle giocatrici"],
	["coi giocatori", "con le giocatrici"],
	["gli altri giocatori", "le altre giocatrici"],
	["il giocatore", "la giocatrice"],
	["del giocatore", "della giocatrice"],
	["al giocatore", "alla giocatrice"],
	["dal giocatore", "dalla giocatrice"],
	["nel giocatore", "nella giocatrice"],
	["sul giocatore", "sulla giocatrice"],
	["un giocatore", "una giocatrice"],
	["nessun giocatore", "nessuna giocatrice"],
	["quel giocatore", "quella giocatrice"],
	["questo giocatore", "questa giocatrice"],
	["nuovo giocatore", "nuova giocatrice"],
	["nuovi giocatori", "nuove giocatrici"],
	["altro giocatore", "altra giocatrice"],
	["altri giocatori", "altre giocatrici"],
	["pochi giocatori", "poche giocatrici"],
	["troppi giocatori", "troppe giocatrici"],
	["molti giocatori", "molte giocatrici"],
	["giocatori veri", "giocatrici vere"],
	["giocatore vero", "giocatrice vera"],
	["giocatori generati", "giocatrici generate"],
	["giocatore generato", "giocatrice generata"],
	["giocatori infortunati", "giocatrici infortunate"],
	["giocatore infortunato", "giocatrice infortunata"],
	["difensore dell’anno", "difensora dell’anno"],
	["re degli assist", "regina degli assist"],
	["capocannoniere", "capocannoniera"],
	["il difensore", "la difensora"],
	["un difensore", "una difensora"],
	["del difensore", "della difensora"],
	["i difensori", "le difensore"],
	["ricevitore selezionato", "ricevitrice selezionata"],
	["i sette titolari", "le sette titolari"],
	["i titolari", "le titolari"],
	["i tuoi titolari", "le tue titolari"],
	["titolari selezionati", "titolari selezionate"],
	["giocatori stanchi", "giocatrici stanche"],
	["giocatore stanco", "giocatrice stanca"],
	["giocatori selezionati", "giocatrici selezionate"],
	["giocatore selezionato", "giocatrice selezionata"],
	["giocatori disponibili", "giocatrici disponibili"],
	["giocatore disponibile", "giocatrice disponibile"],
	["i soli infortunati", "le sole infortunate"],
	["gli infortunati", "le infortunate"],
	["gli svincolati", "le svincolate"],
	["giocatori", "giocatrici"],
	["giocatore", "giocatrice"],
	["svincolati", "svincolate"],
	["svincolato", "svincolata"],
	["infortunati", "infortunate"],
	["infortunato", "infortunata"],
]
## Le radici che fanno guardare una scritta: le altre si lasciano subito come sono.
const FEM_HIT: String = "(?i)giocator|svincolat|infortunat|difensor|titolari|ricevitor|capocannonier|re degli assist"

static var _regole: Array = []   # [[RegEx, femminile]], compilate al primo uso
static var _spia: RegEx = null


static func _prepara() -> void:
	if _spia != null:
		return
	_spia = RegEx.create_from_string(FEM_HIT)
	for c in FEM_PH:
		_regole.append([RegEx.create_from_string("(?i)\\b%s\\b" % c[0]), c[1]])


## PWA: femCase(m, b). Il femminile con le maiuscole della parola trovata.
static func fem_case(m: String, b: String) -> String:
	var seconda: String = m.substr(1, 1)
	if m == m.to_upper() and seconda >= "A" and seconda <= "Z":
		return b.to_upper()
	if m.left(1) != m.left(1).to_lower():
		return b.left(1).to_upper() + b.substr(1)
	return b


## PWA: femTxt(s).
static func fem_txt(s: String) -> String:
	_prepara()
	for r in _regole:
		var trovate: Array = (r[0] as RegEx).search_all(s)
		for i in range(trovate.size() - 1, -1, -1):
			var m: RegExMatch = trovate[i]
			s = s.left(m.get_start()) + fem_case(m.get_string(), str(r[1])) + s.substr(m.get_end())
	return s


## PWA: femApply (solo la parte del testo): la scritta cambia soltanto se contiene una delle radici.
static func adatta(s: String) -> String:
	_prepara()
	return fem_txt(s) if _spia.search(s) != null else s
