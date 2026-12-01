class_name AzioniGiocatore
extends RefCounted
## Le azioni sul giocatore: riposo, colloquio, soprannome, medaglie. PWA: RIPOSO_COND, TALK_COST, NICK_MAX, restPlayer, talkPlayer, nickClean, setNick, talkCool, MEDALS, medalsOf (30-carriera/21-azioni-giocatore.js).

const RIPOSO_COND: float = 25.0
const TALK_COST: int = 4
const NICK_MAX: int = 10
const MEDALS: Array = [["ti", "Titoli", "#ffd23f"], ["MVP del campionato", "MVP", "#ff9a3a"], ["Attaccante dell’anno", "Attacco", "#5ac8ff"], ["Difensore dell’anno", "Difesa", "#4fe58f"],
	["Capocannoniere", "Mete", "#ff7a5c"], ["Re degli assist", "Assist", "#c9a0ff"], ["Rivelazione dell’anno", "Rivelaz.", "#7fd8ff"], ["Squadra ideale", "Squadra", "#e8ecf8"]]


## PWA: restPlayer(p). Il riposo: salta la prossima partita e recupera condizione (non e' un infortunio). Ritorna il messaggio.
static func rest_player(sv: StatoCarriera, p: Dictionary) -> String:
	var n: String = Notizie.pname(p)
	if int(p.get("inj", 0)) != 0:
		return ("%s è già indisponibile per la prossima partita." % n) if p.get("abs") else ("%s è infortunat%s: usa Recupero in Allenamenti per ridurre lo stop." % [n, Notizie.oa(p)])
	if float(p["cond"]) >= 95.0:
		return "%s è in piena forma: non serve riposo." % n
	p["inj"] = 1
	p["abs"] = 1
	p["cond"] = clampf(float(p["cond"]) + RIPOSO_COND, 0.0, 100.0)
	RosaLinee.fix_lines(sv)
	return "%s salta la prossima partita e recupera condizione (%d)." % [n, int(Js.arrotonda(p["cond"]))]


## PWA: talkPlayer(p). Il colloquio: costa qualche credito e solleva l'umore; se lo usi spesso con lo stesso giocatore funziona sempre meno. Ritorna il messaggio.
static func talk_player(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> String:
	var n: String = Notizie.pname(p)
	if not p.get("mood") and int(p.get("idle", 0)) < 2 and sv.mor >= 40.0:
		return "%s è già sereno: non serve un colloquio." % n
	if sv.cash < TALK_COST:
		return "Servono %d crediti per il colloquio." % TALK_COST
	sv.cash -= TALK_COST
	var tk: float = float(p["tk"]) if p.get("tk") else 0.0
	var ok: bool = ctx.rng.prossimo() < 0.88 / (1.0 + 0.7 * tk)
	p["tk"] = tk + 1.0
	if not ok:
		return "Colloquio con %s: ascolta, ma stavolta non basta (ne hai già fatti%s da poco)." % [n, " diversi" if tk >= 1.0 else ""]
	var mood: int = int(p.get("mood", 0))
	if mood == 2:
		p["mood"] = 1
		return "%s si calma: non chiede più la cessione, ma vuole giocare." % n
	if mood == 1:
		p["mood"] = 0
		p["idle"] = maxi(0, int(p.get("idle", 0)) - 3)
		p["prom"] = 0
		return "%s ritrova il sorriso: il colloquio ha funzionato." % n
	p["idle"] = 0
	sv.mor = clampf(sv.mor + 1.0, 0.0, 100.0)
	return "%s si sente ascoltat%s: umore migliore." % [n, Notizie.oa(p)]


## PWA: nickClean(s). Solo lettere, numeri, spazi, punti, apostrofi e trattini; al massimo 10 caratteri.
static func nick_clean(s: Variant) -> String:
	var t: String = "" if (s == null or (s is String and s == "")) else (s if s is String else Js.stringa(s))
	var re: RegEx = RegEx.create_from_string("[^A-Za-zÀ-ÿ0-9 .'-]")
	return re.sub(t, "", true).strip_edges().left(NICK_MAX)


## PWA: setNick(p,s).
static func set_nick(sv: StatoCarriera, p: Dictionary, s: Variant) -> void:
	p["nick"] = nick_clean(s)
	RosaLinee.apply_surnames(sv)


## PWA: talkCool(). A ogni partita il colloquio «si consuma» meno.
static func talk_cool(sv: StatoCarriera) -> void:
	for p in sv.squad:
		if p.get("tk"):
			p["tk"] = maxf(0.0, float(p["tk"]) - 0.25)


## PWA: medalsOf(p). Quante volte ha vinto ciascun premio e quanti titoli: [{lab, n, c}].
static func medals_of(p: Dictionary) -> Array:
	var out: Array = []
	for m in MEDALS:
		var n: int = 0
		if m[0] == "ti":
			n = int(p.get("ti", 0))
		else:
			for a in p.get("aw", []):
				if a.get("k") == m[0]:
					n += 1
		if n != 0:
			out.append({"lab": m[1], "n": n, "c": m[2]})
	return out
