class_name ReteApp
extends RefCounted
## Il collegamento a internet dell'app: i servizi online (Real player e Superpoteri, statistiche anonime) parlano col database attraverso un `Trasporto`; per le prove da riga di comando restano senza rete
## (rispondono «nessuna connessione») e si sostituiscono con un database finto. L'app lo collega una volta, quando si apre il titolo.

static var collegata: bool = false


static func collega() -> void:
	if collegata:
		return
	collegata = true
	var t: TrasportoHttp = TrasportoHttp.new()
	UtApp.online.fb.trasporto = t
	StatisticheAnonime.istanza.fb.trasporto = t
