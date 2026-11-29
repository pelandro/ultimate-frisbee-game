extends Collaudo
## Le impostazioni del giocatore (ServizioImpostazioni): valori predefiniti, salvataggio e rilettura, campi mancanti, file rovinato.


func area() -> String:
	return "app"


func _servizio(percorso: String) -> ServizioImpostazioni:
	var s: ServizioImpostazioni = ServizioImpostazioni.new()
	s.percorso = percorso
	return s


func test_predefiniti_e_salvataggio() -> void:
	var p: String = "user://prova_impostazioni.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var s: ServizioImpostazioni = _servizio(p)
	s.carica()
	ok("senza file: tutto acceso, difesa automatica", s.ottieni("musica") == true and s.ottieni("effetti") == true and s.ottieni("stacchi") == true and s.ottieni("meteo") == true and s.ottieni("difesa") == 0)
	s.imposta("stacchi", false)
	s.imposta("difesa", 2)
	var t: ServizioImpostazioni = _servizio(p)
	t.carica()
	ok("riletto da file: scene spente e difesa saltata, il resto invariato", t.ottieni("stacchi") == false and t.ottieni("difesa") == 2 and t.ottieni("musica") == true)
	uguale("la difesa torna intera (JSON legge i numeri come decimali)", TYPE_INT, typeof(t.ottieni("difesa")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_file_vecchio_o_rovinato() -> void:
	var p: String = "user://prova_impostazioni2.json"
	var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
	f.store_string('{"musica": false, "inventato": 5, "difesa": "x"}')
	f.close()
	var s: ServizioImpostazioni = _servizio(p)
	s.carica()
	ok("un campo noto si legge, uno sconosciuto si ignora, uno del tipo sbagliato resta predefinito", s.ottieni("musica") == false and s.ottieni("difesa") == 0 and not s.valori.has("inventato"))
	f = FileAccess.open(p, FileAccess.WRITE)
	f.store_string("non e' json {{{")
	f.close()
	s.carica()
	ok("un file rovinato lascia i valori predefiniti", s.ottieni("musica") == true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
