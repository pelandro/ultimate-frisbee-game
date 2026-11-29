class_name Traguardi
extends RefCounted
## I traguardi: obiettivi di lungo periodo del club, con avanzamento in percentuale e un piccolo premio in crediti dato una volta sola. PWA: clubTot, winsTot, trophy, italianTitles, ACH, ACH_PROMO, ACH_IT,
## achList, achState, achPct, achCheck (30-carriera/23-traguardi.js). Solo il campionato italiano: i traguardi degli altri campionati arrivano con la tappa M9.
## Un traguardo e' [id, nome, testo, obiettivo, premio]; il valore si calcola con `valore(sv, id)`. `sv.ach` = {id: stagione in cui e' stato raggiunto}.

const ACH: Array = [
	["w10", "Si comincia", "Vinci 10 partite", 10, 10],
	["w50", "Squadra rodata", "Vinci 50 partite", 50, 20],
	["w150", "Macchina da vittorie", "Vinci 150 partite", 150, 50],
	["ss3", "Il club cresce", "Gioca 3 stagioni", 3, 10],
	["ss10", "Dieci anni insieme", "Gioca 10 stagioni", 10, 40],
	["g100", "Cento mete", "100 mete segnate dal club", 100, 20],
	["a100", "Cento assist", "100 assist del club", 100, 20],
	["b100", "Muro difensivo", "100 difese del club", 100, 20],
	["aw3", "Premiati", "Tre premi individuali ai tuoi giocatori", 3, 20],
	["fan", "Stadio pieno", "Porta i tifosi all’80%", 80, 25],
	["fac", "Club moderno", "Porta una struttura al livello massimo", 1, 20],
	["stf", "Staff al completo", "Porta ogni ruolo dello staff al livello massimo", 3, 30],
	["der", "Re del derby", "Vinci 5 derby contro la rivale", 5, 20],
	["hof", "Hall of Fame", "Porta un tuo campione nella Hall of Fame", 1, 20],
]
const ACH_PROMO: Array = [
	["pro", "Si sale", "Ottieni una promozione", 1, 15],
	["pro3", "Scalata", "Ottieni 3 promozioni", 3, 40],
]
const ACH_IT: Array = [
	["tit:IT", "Campioni", "Vinci un titolo, in qualsiasi serie italiana", 1, 20],
	["scu", "Scudetto", "Vinci lo scudetto in Serie A", 1, 50],
	["scu3", "Dinastia", "Vinci 3 scudetti", 3, 75],
]
const ACH_EU: Array = ["eu", "Re d’Europa", "Vinci il Campionato europeo (EUCF)", 1, 50]


## PWA: clubTot(k). Mete, assist o difese di sempre: rosa attuale piu' chi ha lasciato il club.
static func club_tot(sv: StatoCarriera, k: String) -> int:
	var n: int = 0
	for p in sv.squad:
		if p.get("car") is Dictionary:
			n += int(p["car"].get(k, 0))
	for q in sv.d.get("former", []):
		n += int(q.get(k, 0))
	return n


## PWA: winsTot(). Le vittorie nello storico piu' la stagione in corso, meno quelle avute prima del subentro.
static func wins_tot(sv: StatoCarriera) -> int:
	var n: int = 0
	for x in sv.d.get("hist", []):
		n += int(x.get("w", 0))
	var tab: Variant = sv.d.get("tab")
	if tab is Dictionary and tab.has(sv.team) and not sv.d.get("done", false):
		n += int(tab[sv.team].get("w", 0))
	return maxi(0, n - sv.int0("w0"))


## PWA: trophy(k).
static func trophy(sv: StatoCarriera, k: String) -> int:
	var t: Variant = sv.d.get("troph")
	return int(t.get(k, 0)) if t is Dictionary else 0


## PWA: italianTitles().
static func italian_titles(sv: StatoCarriera) -> int:
	return trophy(sv, "A") + trophy(sv, "B") + trophy(sv, "C")


## PWA: achList(). I traguardi del campionato (italiano).
static func ach_list() -> Array:
	return ACH + ACH_PROMO + ACH_IT + [ACH_EU]


## Il valore attuale di un traguardo (la funzione `a[5]` della PWA).
static func valore(sv: StatoCarriera, id: String) -> int:
	match id:
		"w10", "w50", "w150":
			return wins_tot(sv)
		"ss3", "ss10":
			return (sv.d.get("hist", []) as Array).size()
		"g100":
			return club_tot(sv, "g")
		"a100":
			return club_tot(sv, "a")
		"b100":
			return club_tot(sv, "b")
		"aw3":
			return trophy(sv, "aw")
		"fan":
			return int(Js.arrotonda(float(int(sv.d.get("fans", 0)))))
		"fac":
			return Economia.FAC.keys().filter(func(k: String) -> bool: return sv.fac_lv(k) >= Economia.FAC_MAX).size()
		"stf":
			return Staff.STAFF.keys().filter(func(k: String) -> bool: return sv.staff_lv(k) >= Staff.STAFF_MAX).size()
		"der":
			var rr: Variant = sv.d.get("rivRec")
			return int(rr.get("w", 0)) if rr is Dictionary else 0
		"hof":
			return (sv.d.get("hof", []) as Array).size()
		"pro", "pro3":
			return trophy(sv, "promo")
		"tit:IT":
			return italian_titles(sv)
		"scu", "scu3":
			return trophy(sv, "A")
		"eu":
			return trophy(sv, "eu")
	return 0


## PWA: achState(a). Avanzamento di un traguardo: {id, name, txt, goal, rw, v, pct, done, s}.
static func ach_state(sv: StatoCarriera, a: Array) -> Dictionary:
	var v: int = valore(sv, a[0])
	var ach: Variant = sv.d.get("ach")
	var done: bool = ach is Dictionary and Js.vero(ach.get(a[0]))
	return {"id": a[0], "name": a[1], "txt": a[2], "goal": a[3], "rw": a[4], "v": mini(v, a[3]), "pct": 100 if done else mini(99, int(floorf(100.0 * v / a[3]))), "done": done, "s": ach[a[0]] if done else 0}


## PWA: achPct(). Quanti traguardi sono raggiunti: {n, tot, pct}.
static func ach_pct(sv: StatoCarriera) -> Dictionary:
	var lista: Array = ach_list()
	var ach: Variant = sv.d.get("ach")
	var n: int = lista.filter(func(a: Array) -> bool: return ach is Dictionary and Js.vero(ach.get(a[0]))).size()
	return {"n": n, "tot": lista.size(), "pct": int(Js.arrotonda(100.0 * n / lista.size()))}


## PWA: achCheck(silent). Dopo ogni partita e a ogni fine stagione. silent: si segnano senza premio.
static func ach_check(sv: StatoCarriera, silent: bool = false) -> void:
	if not (sv.d.get("ach") is Dictionary):
		sv.d["ach"] = {}
	for a in ach_list():
		if sv.d["ach"].get(a[0]):
			continue
		if valore(sv, a[0]) < a[3]:
			continue
		sv.d["ach"][a[0]] = sv.season
		if not silent:
			sv.cash += a[4]
			Notizie.alert_add(sv, "ach", "Traguardo raggiunto: %s. Premio %d crediti." % [a[1], a[4]])
