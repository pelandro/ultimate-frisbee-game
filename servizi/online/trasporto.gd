class_name Trasporto
extends RefCounted
## Il «tubo» verso internet: una richiesta HTTP e la sua risposta. La classe di base non fa niente (risponde «nessuna connessione»); `TrasportoHttp` e' quello vero, i test usano un database finto in memoria.
## Cosi' tutta la logica online (profilo, squadre, classifica, stagioni) si prova senza rete. Solo richieste web semplici: senza connessione il resto del gioco funziona come sempre.


## Una richiesta. `metodo`: GET, PUT, PATCH, POST. Ritorna {rete: false se non c'e' connessione, status: codice HTTP, testo: corpo della risposta}.
func richiedi(_metodo: String, _url: String, _intestazioni: PackedStringArray, _corpo: String) -> Dictionary:
	return {"rete": false, "status": 0, "testo": ""}


## C'e' una connessione? (PWA: navigator.onLine). La base dice di si': e' la richiesta a fallire se manca.
func in_linea() -> bool:
	return true
