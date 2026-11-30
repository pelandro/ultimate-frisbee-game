class_name ArchivioUt
extends RefCounted
## Il salvataggio di Ultimate Team su file (servizio `Salvataggi`: involucro versionato, impronta SHA-256, scrittura atomica, copie). PWA: utSave/utLoad con le chiavi «ultimate-ut» (torneo contro il computer),
## «ultimate-ut-real» (Real player) e «ultimate-ut-eroi» (Superpoteri). Le tre squadre sono separate: i Superpoteri giocano con quella di Real player e hanno un salvataggio loro per eroi, gettoni e traguardi.
## Non si importano i salvataggi della PWA (decisione di progetto).

const TIPO_COMPUTER: String = "ut"
const TIPO_REAL: String = "ut_real"
const TIPO_EROI: String = "ut_eroi"
const VERSIONE_EROI: int = 3

static var cartella: String = Salvataggi.CARTELLA


static func percorso(tipo: String) -> String:
	return cartella + tipo + ".json"


static func _leggi(tipo: String, versione: int) -> Variant:
	var r: Dictionary = Salvataggi.leggi(tipo, percorso(tipo), versione)
	return r["contenuto"] if r["ok"] else null


## Carica la squadra della modalita': rp = Real player, hm = Superpoteri (che usa anche quella di Real player). Un salvataggio mancante o rovinato da' lo stato iniziale.
static func carica(rp: bool, hm: bool, rng: Rng) -> Dictionary:
	if hm:
		var reale: Dictionary = UltimateTeam.da_dizionario(_leggi(TIPO_REAL, UltimateTeam.UT_SAVE_V))
		return EroiUt.da_dizionario(reale, _leggi(TIPO_EROI, VERSIONE_EROI), rng)
	var ut: Dictionary = UltimateTeam.da_dizionario(_leggi(TIPO_REAL if rp else TIPO_COMPUTER, UltimateTeam.UT_SAVE_V))
	ut["rp"] = rp
	return ut


## Salva lo stato della modalita'. Nei Superpoteri la squadra va nel salvataggio di Real player (senza gli eroi, e solo se la squadra c'e' gia': nasce li') e il resto in quello degli eroi.
static func salva(ut: Dictionary) -> Error:
	if Js.vero(ut.get("hm")):
		var r: Variant = _leggi(TIPO_REAL, UltimateTeam.UT_SAVE_V)
		if r is Dictionary and r.get("col") is Array:
			r["col"] = (ut["col"] as Array).map(func(c: Dictionary) -> Dictionary:
				var o: Dictionary = c.duplicate(true)
				o.erase("hk")
				return o)
			r["sel"] = ut["sel"]
			r["manual"] = ut["manual"]
			r["eq"] = ut["eq"]
			Salvataggi.scrivi(TIPO_REAL, percorso(TIPO_REAL), r, UltimateTeam.UT_SAVE_V)
		return Salvataggi.scrivi(TIPO_EROI, percorso(TIPO_EROI), EroiUt.a_dizionario(ut), VERSIONE_EROI)
	var tipo: String = TIPO_REAL if Js.vero(ut.get("rp")) else TIPO_COMPUTER
	return Salvataggi.scrivi(tipo, percorso(tipo), UltimateTeam.a_dizionario(ut), UltimateTeam.UT_SAVE_V)


## Cancella un salvataggio (solo su richiesta esplicita del giocatore).
static func elimina(tipo: String) -> void:
	Salvataggi.elimina(percorso(tipo))
