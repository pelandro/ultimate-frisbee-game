class_name PremiApp
extends RefCounted
## I premi nell'app: lo stato del dispositivo, la divisa in campo e la lettura dal database del proprio profilo online.

const PAUSA_MS: int = 30000

static var ultima_lettura: int = 0


static func stato() -> Dictionary:
	return RegistroPremi.carica()


## La skin segreta resta disponibile in tutti i negozi sul dispositivo.
static func sblocca_tifoso() -> bool:
	var s: Dictionary = stato()
	if Js.vero(s.get("tifoso")):
		return false
	s["tifoso"] = true
	return RegistroPremi.salva(s) == OK


## La divisa da usare in campo, in tutte le modalita' ({} = quella solita).
static func divisa_campo() -> Dictionary:
	return Stadio.KIT_ORO if Premi.indossa_divisa(stato()) else {}


## PWA: premiWear(on).
static func vesti(si: bool) -> void:
	var s: Dictionary = stato()
	if Premi.vesti(s, si):
		RegistroPremi.salva(s)


## PWA: premiStadioWear(on).
static func accendi_stadio(si: bool) -> void:
	var s: Dictionary = stato()
	if Premi.accendi_stadio(s, si):
		RegistroPremi.salva(s)


## PWA: premiSeen().
static func visti() -> void:
	var s: Dictionary = stato()
	if Premi.visti(s):
		RegistroPremi.salva(s)


## PWA: premiApply(g). Aggiorna stato e Riconoscimenti con quello che dice il database; true se e' cambiato qualcosa.
static func applica(g: Variant) -> bool:
	var s: Dictionary = stato()
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	if not Premi.applica(s, registro, g, RiconoscimentiApp.ora()):
		return false
	RegistroPremi.salva(s)
	RegistroRiconoscimenti.salva(registro)
	return true


## PWA: premiSync(). Legge i premi del proprio profilo (al massimo ogni 30 secondi). Senza rete, senza profilo o con un database senza le regole non cambia nulla.
static func sincronizza() -> bool:
	var online: UtOnline = UtApp.online
	var adesso: int = online.ora()
	if adesso - ultima_lettura < PAUSA_MS:
		return false
	var p: Dictionary = online.profilo_per_premi()
	if not online.configurato() or online.senza_rete() or str(p.get("rt", "")) == "":
		return false
	ultima_lettura = adesso
	var e: Dictionary = await online.leggi_premi(p)
	return applica(e["dati"]) if e["ok"] else false
