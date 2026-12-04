class_name RegistroPremi
extends RefCounted
## La copia dei premi sul dispositivo. PWA: premiLoad, premiSave (localStorage «ultimate-premi»).

const SALVATAGGIO_V: int = 1
const PERCORSO: String = "user://salvataggi/premi.json"

## Le prove e le anteprime lo spostano per non toccare i premi veri.
static var percorso: String = PERCORSO


static func carica() -> Dictionary:
	var letto: Dictionary = Salvataggi.leggi("premi", percorso, SALVATAGGIO_V)
	return Premi.leggi(letto["contenuto"]) if letto["ok"] else {}


static func salva(stato: Dictionary) -> Error:
	return Salvataggi.scrivi("premi", percorso, stato, SALVATAGGIO_V)
