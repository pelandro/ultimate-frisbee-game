class_name PartiteMinime
extends RefCounted
## Leghe europee: almeno 11 partite a stagione. PWA: LN_MIN, lnFinR, lnGrpMin, lnGrpSched, lnCompMin, lnTierGames (37-leghe/06-partite-minime.js).
## I gironi si giocano solo a giri completi (sola andata, oppure andata e ritorno o il numero di giri fisso `legs` del livello): ogni avversaria si incontra lo stesso numero di volte.
## Con i formati di adesso le seconde fasi possono garantire le gare rimanenti a ogni squadra: `groupGames` fissa il primo giro.

const LN_MIN: int = FuoriStagione.SEASON_MIN


static func _somma(a: Array) -> int:
	var t: int = 0
	for x in a:
		t += int(x)
	return t


## PWA: lnFinR(tr,sizes). Quante partite della fase finale gioca di sicuro la vincitrice (i turni, meno uno se nel tabellone puo' esserci un riposo).
static func fin_r(tr: Dictionary, sizes: Array) -> int:
	if (tr["fin"] as Array).is_empty():
		return 0
	var sp: Dictionary = tr["fin"][0]
	var f: int = int(sp["f"])
	var t: int = int(sp["t"])
	if f > 1:
		return 0   # chi e' sopra la fase (la prima, promossa direttamente) non la gioca: le partite devono bastare nel girone
	var take: Array = sizes.map(func(s: int) -> int: return maxi(0, mini(s, t) - f + 1))
	var m: String = sp["m"]
	if m == "cross":
		return 5   # due incroci e tre gare di tabellone
	if m == "b6":
		return 2   # la 1ª e la 2ª partono dalla semifinale
	if m == "c8" and take.size() == 1:
		return 2 if take[0] < 8 else 3
	if m == "c8" or m == "x8":
		return (3 if m == "c8" else 2) - (1 if (take.size() < 2 or take.any(func(x: int) -> bool: return x < 4)) else 0)
	if m == "c4" or m == "k4":
		var corta: bool = take.any(func(x: int) -> bool: return x < 2) if take.size() > 1 else take[0] < 4
		return 2 - (1 if corta else 0)
	if m == "p":
		return 1 - (1 if take[0] % 2 != 0 else 0)
	return maxi(0, _somma(take) - 1) * int(sp["legs"] if Js.vero(sp.get("legs")) else 1)   # rr: minigirone


## PWA: lnGrpMin(tr,sizes). Partite di girone che servono a ogni squadra della competizione.
static func grp_min(tr: Dictionary, sizes: Array) -> int:
	if Js.vero(tr.get("groupGames")):
		return int(tr["groupGames"])
	var one: int = int(sizes.max()) - 1   # un giro: ogni squadra gioca una volta contro tutte le altre del girone
	if one < 1:
		return 0
	var need: int = maxi(one, LN_MIN - fin_r(tr, sizes))
	var giri: int = maxi(int(tr["legs"]) if Js.vero(tr.get("legs")) else 1, int(ceilf(float(need) / float(one))))
	return giri * one   # solo giri completi


## PWA: lnGrpSched(n,g). Calendario del girone: giri di tutti contro tutti (al ritorno si invertono casa e trasferta) finche' tutti hanno almeno g partite.
static func grp_sched(n: int, g: int) -> Array:
	if n < 2:
		return []
	var rr: Array = Calendario.round_robin(n)
	var out: Array = []
	var cnt: Array = []
	cnt.resize(n)
	cnt.fill(0)
	var k: int = 0
	while int(cnt.min()) < g and k < rr.size() * 40:
		var leg: int = k / rr.size()
		var R: Array = []
		for p in rr[k % rr.size()]:
			R.append([p[1], p[0]] if leg % 2 != 0 else [p[0], p[1]])
		out.append(R)
		for p in R:
			cnt[p[0]] += 1
			cnt[p[1]] += 1
		k += 1
	return out


## PWA: lnCompMin(tr,comp).
static func comp_min(tr: Dictionary, comp: Dictionary) -> int:
	return grp_min(tr, (comp["pools"] as Array).map(func(p: Array) -> int: return p.size()))


## PWA: lnTierGames(lk,tr). Per la scheda del campionato: quante partite di girone si giocano in un livello (dalle dimensioni dei dati).
static func tier_games(lk: String, tr: Dictionary) -> Dictionary:
	var rows: int = FormatiLeghe.club_rows(lk).filter(func(r: Array) -> bool: return r[1] == tr["id"]).size()
	var comps: int = maxi(1, int(tr["comps"]))
	var pools: int = maxi(1, int(tr["pools"]))
	var ps: int = int(ceilf(float(rows) / float(comps) / float(pools)))
	var sizes: Array = []
	for i in pools:
		sizes.append(int(floorf(float(rows) / float(tr["comps"]) / float(tr["pools"]))) if i != 0 else ps)
	return {"g": grp_min(tr, sizes), "one": int(sizes.max()) - 1}
