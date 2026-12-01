extends Collaudo
## Nella scheda del giocatore: soprannome, priorita' di allenamento (al massimo tre), premi e storico.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_scheda() -> void:
	ArchivioCarriera.cartella = "user://prova_scheda_azioni/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	sv.squad[0]["hist"] = [[1, 60], [2, 64]]
	sv.squad[0]["ti"] = 1
	var s: SchermataCarrieraRosa = (load("res://app/schermate/carriera_rosa.tscn") as PackedScene).instantiate() as SchermataCarrieraRosa
	albero.root.add_child(s)
	await albero.process_frame
	s._scheda(sv, 0)
	await albero.process_frame
	var scritte: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	ok("la scheda mostra lo storico e i premi", scritte.has("S2 64") and scritte.has("Titoli ×1"), str(scritte.slice(-8)))
	for i in 4:
		s._priorita(sv, i)
		await albero.process_frame
	uguale("le priorita' sono al massimo tre", 3, sv.squad.filter(func(q: Dictionary) -> bool: return Js.vero(q.get("pri"))).size())
	s._priorita(sv, 0)
	ok("si possono togliere", not Js.vero(sv.squad[0]["pri"]))
	s._soprannome(sv, 0)
	await albero.process_frame
	(s.find_child("campo_soprannome", true, false) as LineEdit).text = "Razzo!<>"
	(s.find_child("ok_soprannome", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("il soprannome si salva ripulito", "Razzo", str(sv.squad[0]["nick"]))
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
