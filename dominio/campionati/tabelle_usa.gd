class_name TabelleUsa
extends RefCounted
## Tabella e classifica con scontri diretti, usate dal campionato USA, dai gironi dei tornei a 16 (Nationals ed EUCF) e dalle leghe europee. PWA: usFreshTab, usAddRes, usRanking (35-usa/03-stagione-usa.js).
## Classifica: vittorie, poi scontri diretti tra i pari merito, differenza mete e mete fatte.


## PWA: usFreshTab(names). La tabella a zero, con `h` = saldo vittorie-sconfitte contro ogni avversaria.
static func fresh_tab(nomi: Array) -> Dictionary:
	var t: Dictionary = Calendario.fresh_tab(nomi)
	for n in nomi:
		t[n]["h"] = {}
	return t


## PWA: usAddRes(tab,a,b,sa,sb).
static func add_res(tab: Dictionary, a: String, b: String, sa: int, sb: int) -> void:
	Calendario.add_res(tab, a, b, sa, sb)
	var w: int = 1 if sa > sb else -1
	tab[a]["h"][b] = int(tab[a]["h"].get(b, 0)) + w
	tab[b]["h"][a] = int(tab[b]["h"].get(a, 0)) - w


## PWA: usRanking(tab,names).
static func ranking(tab: Dictionary, nomi: Array) -> Array:
	var g: Dictionary = {}
	for n in nomi:
		var w: int = int(tab[n]["w"])
		if not g.has(w):
			g[w] = []
		g[w].append(n)
	var chiavi: Array = Js.ordina_stabile(g.keys(), func(a: int, b: int) -> float: return float(b - a))
	var out: Array = []
	for w in chiavi:
		var grp: Array = g[w]
		if grp.size() > 1:   # pari merito: prima gli scontri diretti nel gruppo, poi la differenza mete, poi le mete fatte
			var hw: Callable = func(n: String) -> int:
				var c: int = 0
				for m in grp:
					if m != n and int(tab[n]["h"].get(m, 0)) > 0:
						c += 1
				return c
			grp = Js.ordina_stabile(grp, func(a: String, b: String) -> float:
				var d: float = float(hw.call(b) - hw.call(a))
				if d != 0.0:
					return d
				d = float((tab[b]["pf"] - tab[b]["pa"]) - (tab[a]["pf"] - tab[a]["pa"]))
				if d != 0.0:
					return d
				d = float(tab[b]["pf"] - tab[a]["pf"])
				if d != 0.0:
					return d
				return -1.0 if a < b else 1.0)
		out.append_array(grp)
	return out
