class_name Contratti
extends RefCounted
## I contratti dei giocatori della tua rosa (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non li ha). Semplici di proposito:
##   - ogni giocatore ha un contratto di 1-4 stagioni (`p.ctr`: le stagioni che restano, quella in corso compresa);
##   - nell'ultima stagione si puo' rinnovare dalla scheda: il giocatore chiede anni e un aumento secondo eta', livello e importanza;
##     rifiuta se e' scontento o se non trova spazio (e ci ripensa quando le cose cambiano);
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
const MARGINE_PROMESSA: float = 6.0   # un giovane (fino a 23 anni) e' promettente con almeno tanti punti di Overall ancora da guadagnare
const ETA_IMPORTANTE_MAX: int = 34   # fin qui un titolare importante in forma chiede una stagione in piu'
const ETA_PILASTRO_MAX: int = 33   # fin qui un veterano (dai 30 anni) che e' un pilastro della squadra ne chiede due in piu'
const PILASTRI: int = 3   # pilastro: uno dei 3 migliori della rosa


## Quanti anni chiede un giocatore per la sua eta': i giovani si legano di piu', i veterani una stagione alla volta.
static func durata(eta: int) -> int:
	return 3 if eta <= 23 else (2 if eta <= 29 else 1)


## Un giovane con ancora molto da crescere (il margine del potenziale, Progressione.pot_x, che la scheda mostra gia' come intervallo).
static func promettente(p: Dictionary) -> bool:
	return int(p.get("age", 25)) <= 23 and Progressione.pot_x(p) - Overall.ovr_x(p) >= MARGINE_PROMESSA


## Gli anni di un contratto nuovo per questo giocatore: quelli dell'eta', piu' quelli che dipendono da lui e dalla squadra
## (`sv` vuoto: chi arriva dal mercato non ha ancora un posto, conta solo se e' un giovane promettente). Al massimo ANNI_MAX.
##   - giovane promettente: +1;
##   - titolare importante fino a 34 anni, se non e' in calo (freccia di tendenza): +1; chi e' in calo resta agli anni dell'eta';
##   - veterano di 30-33 anni in forma e pilastro della squadra (uno dei 3 migliori): +1 ancora.
## Cosi' un trentenne non firma per forza una stagione alla volta: dipende da come sta e da quanto conta.
static func durata_per(sv: StatoCarriera, p: Dictionary) -> int:
	var eta: int = int(p.get("age", 25))
	var piu: int = 0
	if promettente(p):
		piu = 1
	elif sv != null and eta <= ETA_IMPORTANTE_MAX and Tendenza.verso(p) >= 0 and importante(sv, p):
		piu = 1
		if eta >= 30 and eta <= ETA_PILASTRO_MAX and _posto(sv, p) < PILASTRI:
			piu = 2
	return mini(ANNI_MAX, durata(eta) + piu)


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
	var out: Dictionary = {"ok": true, "anni": durata_per(sv, p), "aumento": aumento, "stip_ora": ora, "stip_dopo": dopo, "motivo": ""}
	if int(p.get("ret", 0)) == 1:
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
	p["ctr"] = int(r["anni"]) + 1   # +1: la stagione in corso, che scade ora, resta pagata come prima
	p["rinn"] = float(r["aumento"])
	sv.mor = clampf(sv.mor + (1.0 if importante(sv, p) else 0.0), 0.0, 100.0)
	Notizie.alert_add(sv, "ok", "%s rinnova per %d %s: stipendio da %d a %d a stagione." % [Notizie.pname(p), r["anni"], "stagioni" if int(r["anni"]) > 1 else "stagione", int(Js.arrotonda(r["stip_ora"])), int(Js.arrotonda(r["stip_dopo"]))], {"full": p["full"], "seen": true})
	return "Rinnovo firmato: %s resta per altre %d %s." % [Notizie.pname(p), r["anni"], "stagioni" if int(r["anni"]) > 1 else "stagione"]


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
