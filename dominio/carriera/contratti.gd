class_name Contratti
extends RefCounted
## I contratti dei giocatori della tua rosa (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non li ha). Semplici di proposito:
##   - ogni giocatore ha un contratto di 1-4 stagioni (`p.ctr`: le stagioni che restano, quella in corso compresa);
##   - nell'ultima stagione si puo' rinnovare dalla scheda: il giocatore chiede anni e un aumento secondo eta', livello e importanza;
##     rifiuta se e' scontento o se non trova spazio (e ci ripensa quando le cose cambiano);
##   - un anno prima (restano 2 stagioni) un giocatore contento e importante puo' chiedere lui il rinnovo, dalla Posta (richieste_spontanee):
##     se accetti il contratto si allunga degli anni chiesti, senza aspettare l'ultima stagione;
##   - chi arriva a fine contratto senza rinnovo se ne va a parametro zero e finisce tra gli svincolati del mercato.
## L'aumento sta in `p.rinn` (quota in piu' sullo stipendio dell'Overall, Economia.wage_of): a ogni rinnovo si rinegozia da capo, non si somma
## a quello di prima (lo stipendio segue gia' l'Overall), cosi' un veterano puo' anche guadagnare meno e il monte stipendi non cresce senza limite. Nei salvataggi vecchi i due campi mancano:
## `anni()` assegna una durata riproducibile dal nome, cosi' i contratti non scadono tutti insieme.

const ANNI_MAX: int = 4
const AUMENTO_BASE: float = 0.05   # quanto chiede chiunque per rinnovare
const AUMENTO_TITOLARE: float = 0.10   # in piu' se e' un titolare importante
const AUMENTO_MAX: float = 0.30
const IMPIEGO_SPAZIO: float = 0.3   # sotto questo impiego un giocatore valido vuole piu' spazio prima di rinnovare
const SCONTO_SCADENZA: float = 0.75   # chi e' in scadenza vale meno sul mercato
const AVVISO_PRIMA: int = 3   # partite di campionato prima della fine per l'ultimo avviso
const PILASTRI: int = 3   # pilastro: uno dei 3 migliori della rosa
const RICHIESTE_MAX: int = 2   # al massimo tante richieste spontanee di rinnovo a stagione (non una Posta piena di decisioni)
const ANNI_RICHIESTA: int = 2   # le stagioni che restano a chi chiede il rinnovo in anticipo (quella in corso e la prossima)

## L'eta' decide la durata di partenza, senza gradini: i punti sono [eta', anni] e fra uno e l'altro si va in linea retta (a 27 anni 2,4; a 31 anni 1,6).
const CURVA_ETA: Array = [[20, 3.4], [23, 3.0], [26, 2.6], [29, 2.1], [32, 1.4], [35, 1.0]]
const CRESCITA_MAX: float = 1.0   # fino a 25 anni: quanto aggiunge il margine che il giocatore ha ancora da crescere (tutto con 8 punti o piu' di margine)
const MARGINE_CRESCITA: float = 8.0
const ETA_CRESCITA_MAX: int = 25
const PESO_TITOLARE: float = 0.6   # un titolare importante (tra i 7 migliori e in campo): l'impiego lo pesa, da 0,3 (niente) a 0,8 (tutto)
const PESO_PILASTRO: float = 0.4   # in piu', se e' uno dei 3 migliori
const PESO_IN_CRESCITA: float = 0.3   # in piu' con la freccia verso l'alto
const PESO_IN_CALO: float = 0.5   # in meno con la freccia verso il basso: e le spinte dell'importanza non contano
const PESO_RISERVA: float = 0.4   # in meno, dai 26 anni, se non e' tra i 7 migliori
const PESO_PANCHINA: float = 0.3   # e ancora, dai 26 anni, se gioca quasi mai (impiego sotto IMPIEGO_SPAZIO)
const ETA_DUE_ANNI_MAX: int = 35   # da qui un contratto e' di 2 stagioni al massimo
const ETA_UN_ANNO_MAX: int = 38   # da qui di una sola


## La durata di partenza per l'eta', in stagioni e con la virgola (CURVA_ETA): i giovani si legano di piu', i veterani sempre meno, ma gradualmente.
static func base_eta(eta: int) -> float:
	var curva: Array = CURVA_ETA
	if eta <= int(curva[0][0]):
		return float(curva[0][1])
	for i in range(1, curva.size()):
		var a: Array = curva[i - 1]
		var b: Array = curva[i]
		if eta <= int(b[0]):
			return lerpf(float(a[1]), float(b[1]), float(eta - int(a[0])) / float(int(b[0]) - int(a[0])))
	return float(curva[curva.size() - 1][1])


## Quanti anni chiede un giocatore per la sua sola eta' (senza forma ne' squadra): serve a chi non ha ancora un posto in rosa e ai salvataggi vecchi.
static func durata(eta: int) -> int:
	return _anni(base_eta(eta), eta)


## Da un punteggio con la virgola agli anni interi (1 .. ANNI_MAX), con il tetto dell'eta'.
static func _anni(x: float, eta: int) -> int:
	var tetto: int = 1 if eta >= ETA_UN_ANNO_MAX else (2 if eta >= ETA_DUE_ANNI_MAX else ANNI_MAX)
	return clampi(int(floorf(x + 0.5)), 1, tetto)


## Gli anni di un contratto nuovo per questo giocatore: l'eta' da' la base (base_eta), poi contano lui e la squadra, con la virgola e arrotondando alla fine
## (`sv` vuoto: chi arriva dal mercato non ha ancora un posto, contano eta' e margine di crescita). Da 1 a ANNI_MAX.
##   - fino a 25 anni: piu' margine ha ancora da crescere (potenziale meno Overall, fino a 8 punti), piu' si lega;
##   - in calo (freccia): piu' corto, e l'importanza non lo salva;
##   - altrimenti un titolare importante (tra i 7 migliori, in campo) chiede di piu', ancora di piu' se e' uno dei 3 migliori o e' in crescita;
##   - dai 26 anni chi non e' tra i 7 migliori, e ancora piu' chi gioca quasi mai, firma piu' corto.
## Cosi' due giocatori della stessa eta' non chiedono per forza lo stesso: dipende da come stanno e da quanto contano. Da 35 anni al massimo 2 stagioni, da 38 una.
static func durata_per(sv: StatoCarriera, p: Dictionary) -> int:
	var eta: int = int(p.get("age", 25))
	var x: float = base_eta(eta)
	if eta <= ETA_CRESCITA_MAX:
		x += CRESCITA_MAX * clampf((Progressione.pot_x(p) - Overall.ovr_x(p)) / MARGINE_CRESCITA, 0.0, 1.0)
	if sv != null:
		var posto: int = _posto(sv, p)
		var impiego: float = Potenziali.impiego(sv, p)
		if Tendenza.verso(p) < 0:
			x -= PESO_IN_CALO
		else:
			if posto < 7:
				x += PESO_TITOLARE * clampf((impiego - IMPIEGO_SPAZIO) / 0.5, 0.0, 1.0)
			if posto < PILASTRI:
				x += PESO_PILASTRO
			if Tendenza.verso(p) > 0:
				x += PESO_IN_CRESCITA
		if eta > ETA_CRESCITA_MAX:
			if posto >= 7:
				x -= PESO_RISERVA
			if impiego < IMPIEGO_SPAZIO:
				x -= PESO_PANCHINA
	return _anni(x, eta)


## Le stagioni di contratto che restano (1 = scade a fine stagione). Se manca (salvataggio vecchio, prima stagione) la assegna una volta sola,
## tra 1 e la durata dell'eta' (almeno 2: altrimenti tutti i veterani scadrebbero insieme alla prima stagione).
static func anni(p: Dictionary) -> int:
	if p.get("ctr") == null:
		p["ctr"] = 1 + int(Js.hash_str("%s|contratto" % str(p.get("full", ""))) % maxi(2, durata(int(p.get("age", 25)))))
	return int(p["ctr"])


static func in_scadenza(p: Dictionary) -> bool:
	return not RegolePwa.solo_pwa and anni(p) <= 1


## Un giocatore appena arrivato firma per gli anni che la sua eta' chiede.
static func firma(p: Dictionary) -> void:
	if RegolePwa.solo_pwa:
		return
	p["ctr"] = durata_per(null, p)
	p.erase("rinn")


## Titolare importante: tra i 7 migliori della rosa e in campo almeno meta' delle partite.
static func importante(sv: StatoCarriera, p: Dictionary) -> bool:
	return _posto(sv, p) < 7 and Potenziali.impiego(sv, p) >= 0.5


## Il posto del giocatore nella rosa per Overall (0 = il migliore).
static func _posto(sv: StatoCarriera, p: Dictionary) -> int:
	var ordine: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	return ordine.find(p)


## La richiesta per rinnovare: {ok, anni, aumento, stip_ora, stip_dopo, motivo}. Gli stipendi sono a stagione.
static func richiesta(sv: StatoCarriera, p: Dictionary) -> Dictionary:
	var livello: float = Forza.squad_level(sv)
	var ovr: float = Overall.ovr_x(p)
	var aumento: float = AUMENTO_BASE + (AUMENTO_TITOLARE if importante(sv, p) else 0.0) + clampf((ovr - livello) / 20.0, 0.0, 0.15) - (0.05 if int(p["age"]) >= 32 else 0.0)
	aumento = clampf(aumento, 0.0, AUMENTO_MAX)
	var ora: float = Economia.wage_of(p)
	var dopo: float = ora / (1.0 + float(p.get("rinn", 0.0))) * (1.0 + aumento)
	var restano: int = anni(p)
	var chiesti: int = durata_per(sv, p)
	if restano > 1:   # in anticipo: il contratto si allunga, ma mai oltre la stagione in corso piu' ANNI_MAX
		chiesti = mini(chiesti, ANNI_MAX + 1 - restano)
	var out: Dictionary = {"ok": true, "anni": chiesti, "aumento": aumento, "stip_ora": ora, "stip_dopo": dopo, "motivo": ""}
	if chiesti < 1:
		out["ok"] = false
		out["motivo"] = "ha già un contratto lungo"
	elif int(p.get("ret", 0)) == 1:
		out["ok"] = false
		out["motivo"] = "ha già deciso di ritirarsi a fine stagione"
	elif int(p.get("mood", 0)) >= 1:
		out["ok"] = false
		out["motivo"] = "è scontent%s: prima fallo tornare sereno (in campo o con un colloquio)" % Notizie.oa(p)
	elif Potenziali.impiego(sv, p) < IMPIEGO_SPAZIO and ovr >= livello - 5.0 and int(p["age"]) < 32:
		out["ok"] = false
		out["motivo"] = "gioca poco e vuole più spazio prima di parlarne"
	return out


## Quanto costa davvero un rinnovo: il monte stipendi a partita prima e dopo (con le quote delle riserve, Economia.wage_season) e la spesa in piu'
## da qui alla fine del campionato (`partite`: quelle che restano, da Bilancio.budget_forecast).
static func impatto(sv: StatoCarriera, p: Dictionary, r: Dictionary, partite: int) -> Dictionary:
	var prima: float = Economia.wage_season(sv.squad) / 15.0
	var vecchio: Variant = p.get("rinn")
	p["rinn"] = float(r["aumento"])
	var dopo: float = Economia.wage_season(sv.squad) / 15.0
	if vecchio == null:
		p.erase("rinn")
	else:
		p["rinn"] = vecchio
	return {"prima": prima, "dopo": dopo, "fino_fine": (dopo - prima) * float(partite)}


## Rinnova se il giocatore accetta. Ritorna il messaggio per il giocatore.
static func rinnova(sv: StatoCarriera, p: Dictionary) -> String:
	var r: Dictionary = richiesta(sv, p)
	if not r["ok"]:
		return "%s non rinnova: %s." % [Notizie.pname(p), r["motivo"]]
	p["ctr"] = anni(p) + int(r["anni"])   # le stagioni che restano (la in corso compresa) piu' quelle nuove: nell'ultima stagione sono 1 + anni chiesti
	p["rinn"] = float(r["aumento"])
	sv.mor = clampf(sv.mor + (1.0 if importante(sv, p) else 0.0), 0.0, 100.0)
	Notizie.alert_add(sv, "ok", "%s rinnova per %d %s: stipendio da %d a %d a stagione." % [Notizie.pname(p), r["anni"], "stagioni" if int(r["anni"]) > 1 else "stagione", int(Js.arrotonda(r["stip_ora"])), int(Js.arrotonda(r["stip_dopo"]))], {"full": p["full"], "seen": true})
	return "Rinnovo firmato: %s resta per altre %d %s." % [Notizie.pname(p), r["anni"], "stagioni" if int(r["anni"]) > 1 else "stagione"]


## Un giocatore che chiede lui il rinnovo, un anno prima della fine: restano 2 stagioni, non si ritira, e' contento (umore buono e morale della squadra non a terra),
## non e' in calo, e' un titolare importante e le sue condizioni sono accettabili (richiesta: ok).
static func vuole_rinnovare(sv: StatoCarriera, p: Dictionary) -> bool:
	if RegolePwa.solo_pwa or anni(p) != ANNI_RICHIESTA or int(p.get("ret", 0)) == 1 or richiesta_aperta(sv, p):
		return false
	return Tifosi.mood_key(sv, p) == "g" and Tendenza.verso(p) >= 0 and importante(sv, p) and bool(richiesta(sv, p)["ok"])


## A fine stagione (dopo che i contratti sono scesi di uno): i migliori che vogliono rinnovare scrivono alla Posta, al massimo RICHIESTE_MAX. Ritorna quanti.
static func richieste_spontanee(sv: StatoCarriera) -> int:
	var candidati: Array = Js.ordina_stabile(sv.squad.filter(func(p: Dictionary) -> bool: return vuole_rinnovare(sv, p)), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var n: int = mini(RICHIESTE_MAX, candidati.size())
	for i in range(n - 1, -1, -1):   # al contrario: nella Posta il piu' forte resta in cima
		var p: Dictionary = candidati[i]
		Notizie.alert_add(sv, "mood", "%s sta bene qui e chiede di rinnovare il contratto con un anno di anticipo." % Notizie.pname(p), {"full": p["full"], "act": "rinnovo"})
	return n


## La richiesta spontanea di questo giocatore e' ancora da decidere?
static func richiesta_aperta(sv: StatoCarriera, p: Dictionary) -> bool:
	for a in sv.d.get("alerts", []):
		if a.get("act") == "rinnovo" and a.get("full") == p.get("full") and not Js.vero(a.get("done")):
			return anni(p) == ANNI_RICHIESTA
	return false


static func _nomi(lista: Array) -> String:
	var nomi: Array = lista.map(func(p: Dictionary) -> String: return Notizie.pname(p))
	return ", ".join(nomi.slice(0, 5)) + (" e altri %d" % (nomi.size() - 5) if nomi.size() > 5 else "")


## Inizio stagione e ultime partite: chi e' in scadenza, con un avviso importante.
static func avvisa(sv: StatoCarriera, ultime: bool) -> void:
	if RegolePwa.solo_pwa:
		return
	var lista: Array = sv.squad.filter(func(p: Dictionary) -> bool: return in_scadenza(p) and int(p.get("ret", 0)) != 1)
	if lista.is_empty():
		return
	var testo: String = ("Contratti in scadenza a fine stagione: %s. Rinnova dalla scheda del giocatore, o andranno via a parametro zero." if not ultime
		else "Ultime partite: %s %s ancora il contratto in scadenza. Senza rinnovo, a fine stagione se ne vanno senza indennizzo.") % ([_nomi(lista)] if not ultime else [_nomi(lista), "hanno" if lista.size() > 1 else "ha"])
	Notizie.alert_add(sv, "mood", testo, {"imp": true})


## Dopo ogni partita di campionato: l'ultimo avviso, poche partite prima della fine.
static func dopo_partita(sv: StatoCarriera) -> void:
	if RegolePwa.solo_pwa or sv.event != "camp":
		return
	if sv.int0("sgp") == Stagione.regular_games(sv) - AVVISO_PRIMA:
		avvisa(sv, true)


## A fine stagione (GiroStagione.new_season, dopo i ritiri): chi era in scadenza se ne va tra gli svincolati, gli altri hanno un anno in meno.
## Se la rosa scenderebbe sotto il minimo, i migliori restano un'altra stagione alle condizioni che chiedono (con un avviso).
static func fine_stagione(sv: StatoCarriera) -> void:
	if RegolePwa.solo_pwa:
		return
	var scaduti: Array = Js.ordina_stabile(sv.squad.filter(func(p: Dictionary) -> bool: return anni(p) <= 1), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var restano: int = sv.squad.size() - scaduti.size()
	var via: Array = []
	for p in scaduti:
		if restano < RosaLinee.SQ_MIN:
			restano += 1
			p["rinn"] = AUMENTO_BASE
			p["ctr"] = 2
			Notizie.alert_add(sv, "ok", "%s resta un'altra stagione: la rosa era troppo corta per lasciarl%s andare." % [Notizie.pname(p), Notizie.oa(p)], {"full": p["full"]})
		else:
			via.append(p)
	for p in sv.squad:
		p["ctr"] = maxi(1, anni(p) - 1)
	richieste_spontanee(sv)
	if via.is_empty():
		return
	var titolari: int = 0
	for p in via:
		if Potenziali.impiego(sv, p) >= 0.5:
			titolari += 1
		VitaGiocatori.keep_former(sv, p)
		var libero: Dictionary = PartitaCarriera.voce_di_rosa(p)   # gli svincolati del mercato sono voci di rosa (n, r...), come quelli delle altre squadre
		for k in ["car", "ret", "mood", "idle", "prom", "ctr", "rinn", "tnd", "pri", "goal"]:
			libero.erase(k)
		CampionatoIA.fa_add(sv, libero, sv.team)
	VitaGiocatori.leave_squad(sv, via.map(func(p: Dictionary) -> String: return p["full"]))
	sv.mor = clampf(sv.mor - 2.0 * titolari, 0.0, 100.0)
	Notizie.alert_add(sv, "bye", "Contratti scaduti: %s %s la squadra a parametro zero." % [_nomi(via), "lasciano" if via.size() > 1 else "lascia"], {"imp": titolari > 0})
