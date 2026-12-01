class_name Calendario
extends RefCounted
## Calendario e classifica di un campionato a girone unico. PWA: roundRobin, freshTab, addRes, ranking (30-carriera/03-calendario-stagione.js).
## Il ramo «tabelle USA con scontri diretti» di ranking (usRanking) arriva con la tappa M9.


## PWA: roundRobin(n). Con un numero dispari di squadre ognuna riposa a turno (i riposi non compaiono nelle giornate). Ritorna, per ogni giornata, le coppie [a, b] di indici.
static func round_robin(n: int) -> Array:
	var m: int = n + 1 if n % 2 != 0 else n
	var arr: Array = range(m)
	var giornate: Array = []
	for r in m - 1:
		var x: Array = []
		for i in m / 2:
			var a: int = arr[i]
			var b: int = arr[m - 1 - i]
			if a < n and b < n:
				x.append([a, b])
		giornate.append(x)
		arr.insert(1, arr.pop_back())   # arr.splice(1,0,arr.pop())
	return giornate


## PWA: freshTab(names). La tabella a zero: punti, vittorie, sconfitte, punti fatti e subiti.
static func fresh_tab(nomi: Array) -> Dictionary:
	var t: Dictionary = {}
	for n in nomi:
		t[n] = {"pts": 0, "w": 0, "l": 0, "pf": 0, "pa": 0}
	return t


## PWA: addRes(tab,a,b,sa,sb). Vittoria = 3 punti; nel disco non si pareggia (sa e sb non sono mai uguali).
static func add_res(tab: Dictionary, a: String, b: String, sa: int, sb: int) -> void:
	var A: Dictionary = tab[a]
	var B: Dictionary = tab[b]
	A["pf"] += sa
	A["pa"] += sb
	B["pf"] += sb
	B["pa"] += sa
	if sa > sb:
		A["w"] += 1
		A["pts"] += 3
		B["l"] += 1
	else:
		B["w"] += 1
		B["pts"] += 3
		A["l"] += 1


## PWA: ranking(tab,names): con gli scontri diretti (`h`) passa a TabelleUsa; qui il ramo senza: punti, differenza reti, punti fatti. L'ordinamento e' stabile come in JavaScript (a parita' resta l'ordine di `nomi`).
static func ranking(tab: Dictionary, nomi: Array) -> Array:
	if not nomi.is_empty() and tab.has(nomi[0]) and tab[nomi[0]].has("h"):
		return TabelleUsa.ranking(tab, nomi)   # tabelle USA (con gli scontri diretti, h)
	return Js.ordina_stabile(nomi, func(a: String, b: String) -> float:
		var d: float = float(tab[b]["pts"] - tab[a]["pts"])
		if d != 0.0:
			return d
		d = float((tab[b]["pf"] - tab[b]["pa"]) - (tab[a]["pf"] - tab[a]["pa"]))
		if d != 0.0:
			return d
		return float(tab[b]["pf"] - tab[a]["pf"]))
