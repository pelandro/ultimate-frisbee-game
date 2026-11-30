class_name UtApp
extends RefCounted
## Ultimate Team nell'app: la squadra in memoria (una alla volta, come `UT` della PWA: «utUse» salva quella caricata e legge l'altra), il caso dell'interfaccia (un Rng a parte, come in `CarrieraApp`)
## e il passaggio tra le tre modalita': torneo contro il computer, Real player e Superpoteri. La logica e' in `dominio/ultimate_team/`, il salvataggio in `ArchivioUt`.

static var ut: Dictionary = {}
static var _rng: Rng = null


static func rng() -> Rng:
	if _rng == null:
		_rng = Rng.new(int(Time.get_unix_time_from_system() * 1000.0) & 0x7FFFFFFF)
	return _rng


static func caricata() -> bool:
	return not ut.is_empty()


## PWA: utUse(rp, hm). Passa a una modalita': salva quella caricata e legge l'altra dal suo salvataggio. rp = Real player, hm = Superpoteri.
static func usa(rp: bool, hm: bool) -> void:
	var rp2: bool = rp or hm
	if caricata() and bool(ut.get("rp", false)) == rp2 and bool(ut.get("hm", false)) == hm:
		return
	if caricata():
		salva()
	ut = ArchivioUt.carica(rp2, hm, rng())


## PWA: utSave().
static func salva() -> void:
	if caricata():
		ArchivioUt.salva(ut)


## PWA: utEnter(). Entrando nel torneo contro il computer la prima volta: il primo pacchetto e il primo torneo.
static func entra() -> void:
	UltimateTeam.enter(ut)
	salva()


## Dimentica lo stato in memoria (senza toccare i file).
static func chiudi() -> void:
	ut = {}
