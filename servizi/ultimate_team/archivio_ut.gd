class_name ArchivioUt
extends RefCounted
## Il salvataggio di Ultimate Team su file (servizio `Salvataggi`: involucro versionato, impronta SHA-256, scrittura atomica, copie). PWA: utSave/utLoad con le chiavi «ultimate-ut» (torneo contro il computer),
## «ultimate-ut-real» (Real player) e «ultimate-ut-eroi» (Superpoteri). Le tre squadre sono separate: i Superpoteri giocano con quella di Real player e hanno un salvataggio loro per eroi, gettoni e traguardi.
## Non si importano i salvataggi della PWA (decisione di progetto).

const TIPO_COMPUTER: String = "ut"
const TIPO_REAL: String = "ut_real"
const TIPO_EROI: String = "ut_eroi"
const VERSIONE_EROI: int = 3
const TIPO_COSMETICI: String = "cosmetici"
const VERSIONE_COSMETICI: int = 1

static var cartella: String = Salvataggi.CARTELLA


static func percorso(tipo: String) -> String:
	return cartella + tipo + ".json"


static func _leggi(tipo: String, versione: int) -> Variant:
	var r: Dictionary = Salvataggi.leggi(tipo, percorso(tipo), versione)
	return r["contenuto"] if r["ok"] else null


## Carica la squadra della modalita': rp = Real player, hm = Superpoteri (che usa anche quella di Real player). Un salvataggio mancante o rovinato da' lo stato iniziale.
static func carica(rp: bool, hm: bool, rng: Rng) -> Dictionary:
	var ut: Dictionary = UltimateTeam.da_dizionario(_leggi(TIPO_REAL if rp or hm else TIPO_COMPUTER, UltimateTeam.UT_SAVE_V))
	ut["rp"] = rp
	if hm:
		ut = EroiUt.da_dizionario(ut, _leggi(TIPO_EROI, VERSIONE_EROI), rng)
	_collega_cosmetici(ut, cosmetici())
	return ut


static func _solo_cosmetici(dati: Variant) -> Dictionary:
	var e: Dictionary = EquipaggiamentoUt.eq_init(dati)
	return {"gemme": e["gemme"], "skin": e["skin"], "skin_own": e["skin_own"], "kit": e["kit"]}


## Il portafoglio è comune. Prima scrittura: somma i saldi dei due vecchi archivi e unisce gli acquisti.
## Superpoteri condivideva già l'equipaggiamento di Real player.
static func cosmetici() -> Dictionary:
	var dati: Variant = _leggi(TIPO_COSMETICI, VERSIONE_COSMETICI)
	if dati is Dictionary:
		return _solo_cosmetici(dati)
	var comune: Dictionary = _solo_cosmetici(null)
	var ultimo: int = -1
	for tipo in [TIPO_COMPUTER, TIPO_REAL]:
		var ut: Variant = _leggi(tipo, UltimateTeam.UT_SAVE_V)
		if not ut is Dictionary:
			continue
		var e: Dictionary = _solo_cosmetici(ut.get("eq"))
		comune["gemme"] += e["gemme"]
		for skin in e["skin_own"]:
			if not comune["skin_own"].has(skin):
				comune["skin_own"].append(skin)
		var data: int = FileAccess.get_modified_time(percorso(tipo))
		if data >= ultimo:
			ultimo = data
			comune["skin"] = e["skin"]
			comune["kit"] = e["kit"]
	return comune


static func _collega_cosmetici(ut: Dictionary, comune: Dictionary) -> void:
	(ut["eq"] as Dictionary).merge(comune.duplicate(true), true)
	ut["_cosmetici_base"] = comune.duplicate(true)


static func aggiorna_cosmetici(ut: Dictionary) -> void:
	_collega_cosmetici(ut, cosmetici())


## Sincronizza solo le modifiche locali, così un premio vinto fuori da Ultimate Team
## resta disponibile anche se una rosa era già aperta in memoria.
static func _salva_cosmetici(ut: Dictionary) -> Error:
	var comune: Dictionary = cosmetici()
	var base: Dictionary = ut.get("_cosmetici_base", _solo_cosmetici(null))
	var e: Dictionary = _solo_cosmetici(ut["eq"])
	var variazione: int = int(e["gemme"]) - int(base["gemme"])
	if variazione < -int(comune["gemme"]):
		return ERR_INVALID_DATA
	var prima: Dictionary = comune.duplicate(true)
	comune["gemme"] += variazione
	for skin in e["skin_own"]:
		if not comune["skin_own"].has(skin):
			comune["skin_own"].append(skin)
	for chiave in ["skin", "kit"]:
		if e[chiave] != base[chiave]:
			comune[chiave] = e[chiave]
	if comune != prima or not FileAccess.file_exists(percorso(TIPO_COSMETICI)):
		var errore: Error = Salvataggi.scrivi(TIPO_COSMETICI, percorso(TIPO_COSMETICI), comune, VERSIONE_COSMETICI)
		if errore != OK:
			return errore
	_collega_cosmetici(ut, comune)
	return OK


static func gemme_partita(vittoria: bool) -> Error:
	var comune: Dictionary = cosmetici()
	EquipaggiamentoUt.gemme_partita(comune, vittoria)
	return Salvataggi.scrivi(TIPO_COSMETICI, percorso(TIPO_COSMETICI), comune, VERSIONE_COSMETICI)


## Salva lo stato della modalita'. Nei Superpoteri la squadra va nel salvataggio di Real player (senza gli eroi, e solo se la squadra c'e' gia': nasce li') e il resto in quello degli eroi.
static func salva(ut: Dictionary) -> Error:
	var errore: Error = _salva_cosmetici(ut)
	if errore != OK:
		return errore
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
