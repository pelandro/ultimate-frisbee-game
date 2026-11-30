class_name UtAmministrazione
extends RefCounted
## L'amministratore di Real player (PWA: 04-ut-online.js, uoa* e adm*): chi conosce il codice (`ut/adminKey`, scritto a mano dalla console di Firebase, mai nel codice o nel repository) lo inserisce una volta per
## dispositivo e vede le statistiche d'uso e «nuova stagione». Il codice viaggia insieme a un'ora del server (`ut/ctl`): le regole controllano entrambi, cosi' una vecchia scrittura non basta.
## Chiudere la stagione scrive `ut/meta` = {s: stagione nuova «AAAA-MM.NN», p: quella chiusa, at}: tutti la leggono e, al primo accesso, ripartono con 200 punti in meno come a inizio mese.
## Non ci sono premi qui: dipendono dai Riconoscimenti e dalla divisa Oro Nero (da portare con la carriera completa).

const CHIAVE: String = "ut_admin"
const VERSIONE: int = 1
## Le modalita' con il loro nome, come le contano le statistiche anonime.
const MODALITA: Array = [["carriera", "Carriera"], ["veloce", "Partita veloce"], ["utteam", "Ultimate Team"], ["sfide", "Sfide online"], ["poteri", "Superpoteri"], ["torneo", "Torneo"], ["allenam", "Allenamento"]]

var online: UtOnline


func _init(servizio: UtOnline) -> void:
	online = servizio


func _percorso() -> String:
	return online.cartella + CHIAVE + ".json"


## PWA: uoaGet(). Il codice di questo dispositivo ("" = nessuno).
func codice() -> String:
	var r: Dictionary = Salvataggi.leggi(CHIAVE, _percorso(), VERSIONE)
	return str(r["contenuto"].get("c", "")) if (r["ok"] and r["contenuto"] is Dictionary) else ""


## PWA: uoaSet(c). Un codice vuoto lo toglie.
func imposta_codice(c: String) -> void:
	if c == "":
		Salvataggi.elimina(_percorso())
	else:
		Salvataggi.scrivi(CHIAVE, _percorso(), {"c": c}, VERSIONE)


## PWA: uoaCtl(c).
static func ctl(c: String) -> Dictionary:
	return {"k": c, "at": {".sv": "timestamp"}}


## Il pulsante «Amministratore» si vede solo a chi ha un profilo online nelle stagioni.
func visibile() -> bool:
	return online.stagioni_attive() and not online.p.is_empty() and not online.p["fresh"]


## PWA: «admIn». Controlla il codice: le regole accettano la scrittura solo con quello giusto. {ok, e?, rifiutato}
func entra(c: String) -> Dictionary:
	var e: Dictionary = await online.scrivi_db("PATCH", "ut", {"ctl": ctl(c)})
	if e["ok"]:
		imposta_codice(c)
		return {"ok": true}
	return {"ok": false, "e": e, "rifiutato": Firebase.negato(e)}


## PWA: «admReset». Chiude la stagione in corso per tutti e ne apre una nuova. {ok, nuova, chiusa}
func chiudi_stagione() -> Dictionary:
	var cur: String = online.stagione_corrente()
	var ns: String = ClassificaUt.uto_season_next(cur)
	var e: Dictionary = await online.scrivi_db("PATCH", "ut", {"meta": {"s": ns, "p": cur, "at": online.ora()}, "ctl": ctl(codice())})
	if not e["ok"]:
		return {"ok": false, "e": e, "rifiutato": Firebase.negato(e)}
	await online.stagione_meta(true)
	online.msg = ""
	await online.riallinea_dopo_chiusura()
	return {"ok": true, "nuova": ns, "chiusa": cur}


## PWA: admStats(). I numeri d'uso: giocatori con un profilo, attivi nelle ultime 24 ore e negli ultimi 15 minuti, e i contatori anonimi degli ultimi 7 giorni.
## {ok, totale, giorno, ora, per_modalita: {chiave: [giocate, simulate]}, dispositivi: {giorno: [hanno giocato, aperture]}, difesa: [auto, manuale, saltata], oggi}
func statistiche() -> Dictionary:
	var ora: int = online.ora()
	var d0: String = ClassificaUt.uto_day(ora - 6 * 86400000)
	var tot: Dictionary = await online.leggi_db("ut/players", "shallow=true")
	var giorno: Dictionary = await online.leggi_db("ut/players", "orderBy=%%22u%%22&startAt=%d&limitToLast=500" % (ora - 86400000))
	var quarto: Dictionary = await online.leggi_db("ut/players", "orderBy=%%22u%%22&startAt=%d&limitToLast=500" % (ora - 900000))
	var st: Dictionary = await online.leggi_db("ut/stats", "orderBy=%%22%%24key%%22&startAt=%%22%s%%22" % d0)
	for e in [tot, giorno, quarto, st]:
		if not e["ok"]:
			return {"ok": false, "e": e}
	var n: Callable = func(o: Variant) -> int: return (o as Dictionary).size() if o is Dictionary else 0
	var somma: Dictionary = {}
	var dati: Dictionary = st["dati"] if st["dati"] is Dictionary else {}
	for d in dati:
		for m in dati[d]:
			somma[m] = int(somma.get(m, 0)) + int(dati[d][m])
	var g: Callable = func(k: String) -> int: return int(somma.get(k, 0))
	var per_modalita: Dictionary = {}
	for m in MODALITA:
		per_modalita[m[0]] = [g.call(m[0]), g.call("x" + m[0])]
	var disp: Dictionary = {}
	for d in dati:
		disp[d] = [int(dati[d].get("dauto", 0)) + int(dati[d].get("dmanual", 0)) + int(dati[d].get("dsalta", 0)), int(dati[d].get("apre", 0))]
	return {"ok": true, "totale": n.call(tot["dati"]), "giorno": n.call(giorno["dati"]), "ora": n.call(quarto["dati"]), "per_modalita": per_modalita, "dispositivi": disp,
			"difesa": [g.call("dauto"), g.call("dmanual"), g.call("dsalta")], "oggi": ClassificaUt.uto_day(ora)}
