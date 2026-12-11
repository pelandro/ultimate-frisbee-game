class_name Imprevisti
extends RefCounted
## Solo app (docs/DIFFERENZE-NOTE.md): il registro che tiene rari gli imprevisti dei giocatori (scuse e foto false). Le scuse aspettano
## qualche partita l'una dall'altra e ogni giocatore ne ha al massimo una a stagione; la foto falsa capita al massimo una volta a settimana
## per la squadra e una a stagione per giocatore. Sta tutto in sv.d["impr"]: {s: stagione, scuse: [nomi], finte: [nomi], gap: partite
## dall'ultima scusa, sett: giornata dell'ultima foto falsa}. Nei salvataggi vecchi manca e si riparte da zero (nessuna migrazione).

## Partite contate come «lontane» quando non c'e' ancora stata nessuna scusa.
const LONTANO: int = 99


static func _registro(sv: StatoCarriera) -> Dictionary:
	var r: Variant = sv.d.get("impr")
	if not (r is Dictionary) or int((r as Dictionary).get("s", -1)) != sv.season:
		var gap: int = int((r as Dictionary).get("gap", LONTANO)) if r is Dictionary else LONTANO   # la pausa tra le scuse attraversa il cambio di stagione
		r = {"s": sv.season, "scuse": [], "finte": [], "gap": gap, "sett": -1}
		sv.d["impr"] = r
	return r


## Chi ha gia' avuto un imprevisto di questo tipo («scuse» o «finte») in questa stagione.
static func di_stagione(sv: StatoCarriera, tipo: String) -> Array:
	return _registro(sv)[tipo]


## Una partita di campionato in piu' dall'ultima scusa.
static func conta_partita(sv: StatoCarriera) -> void:
	var r: Dictionary = _registro(sv)
	r["gap"] = mini(LONTANO, int(r["gap"]) + 1)


static func partite_dall_ultima_scusa(sv: StatoCarriera) -> int:
	return int(_registro(sv)["gap"])


static func segna_scusa(sv: StatoCarriera, chi: String) -> void:
	var r: Dictionary = _registro(sv)
	(r["scuse"] as Array).append(chi)
	r["gap"] = 0


## Una foto falsa e' possibile se questa settimana non ce n'e' gia' stata una e il giocatore non l'ha gia' fatta in stagione.
static func finta_possibile(sv: StatoCarriera, chi: String) -> bool:
	var r: Dictionary = _registro(sv)
	return int(r["sett"]) != sv.round and not (r["finte"] as Array).has(chi)


static func segna_finta(sv: StatoCarriera, chi: String) -> void:
	var r: Dictionary = _registro(sv)
	(r["finte"] as Array).append(chi)
	r["sett"] = sv.round
