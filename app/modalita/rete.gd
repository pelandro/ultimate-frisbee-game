class_name ReteApp
extends RefCounted
## Il collegamento a internet dell'app: i servizi online (Real player e Superpoteri, statistiche anonime) parlano col database attraverso un `Trasporto`; per le prove da riga di comando restano senza rete
## (rispondono «nessuna connessione») e si sostituiscono con un database finto. L'app lo collega una volta, quando si apre il titolo.

static var collegata: bool = false
## Il tubo dell'app dopo `collega()`. Ultimate Team lo prende quando nasce il suo servizio online (UtApp.online).
static var trasporto: Trasporto = null

## UtApp porta con sé tutto Ultimate Team: lo si raggiunge per percorso e solo se è già caricato, così il titolo non lo compila all'avvio.
const UT_APP: String = "res://app/modalita/ultimate_team.gd"


static func collega() -> void:
	if collegata:
		return
	collegata = true
	var t: TrasportoHttp = TrasportoHttp.new()
	trasporto = t
	if ResourceLoader.has_cached(UT_APP):
		(load(UT_APP) as GDScript).get("online").fb.trasporto = t
	StatisticheAnonime.istanza.fb.trasporto = t
