class_name RiconoscimentiApp
extends RefCounted
## I ganci dei Riconoscimenti nell'app: la carriera (titoli e podio EUCF) e le stagioni di Sfide online scrivono nel registro del dispositivo.


static func ora() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## PWA: ricGive(comp). La difficolta' e' quella della carriera; con un badge nuovo arriva la notizia.
static func carriera(sv: StatoCarriera, comp: String) -> bool:
	if sv == null:
		return false
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	var diff: Variant = sv.d.get("diff")
	if not Riconoscimenti.dai(registro, comp, diff, sv.team, sv.season, ora()):
		return false
	RegistroRiconoscimenti.salva(registro)
	var d: String = str(diff) if diff is String and Riconoscimenti.DIFFICOLTA.has(diff) else "easy"
	Notizie.news(sv, "Nuovo riconoscimento: %s · %s. Lo trovi nel menu iniziale." % [Riconoscimenti.def(comp)["name"], Forza.CAR_DIFF[d]["name"]])
	return true


## PWA: ricUtGive(pos,season,name).
static func mese(pos: int, stagione: String, nome: Variant) -> bool:
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	if not Riconoscimenti.dai_mese(registro, pos, stagione, str(nome), ora()):
		return false
	RegistroRiconoscimenti.salva(registro)
	return true
