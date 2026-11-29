extends Collaudo
## Parita' P0 del nucleo con la PWA: hash, generatore casuale, aritmetica a 32 bit, arrotondamento, ordinamento stabile.
## Se uno di questi differisce anche di un bit, ogni rosa, tratto e partita generati dopo sarebbero diversi.

var _r: Dictionary


func area() -> String:
	return "nucleo"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("nucleo")
	return _r


func test_hash_str() -> void:
	var diversi: Array[String] = []
	for c in _ref()["hash_str"]:
		var v: int = Js.hash_str(c["testo"])
		if v != c["valore"]:
			diversi.append("«%s»: %d invece di %d" % [(c["testo"] as String).left(20), v, c["valore"]])
	ok("hash_str uguale a hashStr su %d testi (accenti, emoji, testo lungo)" % _ref()["hash_str"].size(), diversi.is_empty(), ", ".join(diversi))


func test_mulberry32() -> void:
	var diversi: int = 0
	var n: int = 0
	for c in _ref()["mulberry32"]:
		var r: Rng = Rng.new(c["seme"])
		for atteso in c["valori"]:
			n += 1
			if r.prossimo() != atteso:
				diversi += 1
	ok("mulberry32 identico bit per bit (%d valori, semi negativi, oltre 2^31 e 2^32-1)" % n, diversi == 0, "%d diversi" % diversi)


func test_imul_e_arrotonda() -> void:
	var male: Array[String] = []
	for c in _ref()["imul"]:
		if Js.imul(c["a"], c["b"]) != c["valore"]:
			male.append("imul(%d,%d)" % [c["a"], c["b"]])
	for c in _ref()["round"]:
		if Js.arrotonda(float(c["x"])) != float(c["valore"]):
			male.append("round(%s)=%s" % [c["x"], Js.arrotonda(float(c["x"]))])
	ok("Math.imul e Math.round come JavaScript (casi limite compresi: -2.5, 0.49999999999999994)", male.is_empty(), ", ".join(male))


func test_normale_e_intervalli() -> void:
	var r: Rng = Rng.new(7)
	var d: int = 0
	for atteso in _ref()["normale"]:
		if r.normale() != atteso:
			d += 1
	ok("randn identico (Box-Muller con la costante 6.2831853)", d == 0, "%d diversi su %d" % [d, _ref()["normale"].size()], "usa MathJs.log e MathJs.cos: le funzioni di Godot darebbero differenze nell'ultimo bit")
	var r2: Rng = Rng.new(11)
	var att: Array = _ref()["intervallo_scegli"]
	var male: int = 0
	for i in att.size():
		var v: Variant = r2.intervallo(-3, 6) if i % 2 else r2.scegli(["a", "b", "c", "d", "e"])
		if typeof(v) != typeof(att[i]) or v != att[i]:
			male += 1
	ok("rnd e pick con lo stesso ordine di estrazioni", male == 0, "%d diversi" % male)


func test_ordinamento_stabile() -> void:
	var lista: Array = _ref()["ordina_stabile"]["lista"]
	var ord: Array = Js.ordina_stabile(lista, func(a: Dictionary, b: Dictionary) -> float: return b["v"] - a["v"])
	var ids: Array = ord.map(func(o: Dictionary) -> int: return o["id"])
	uguale("a parita' di valore resta l'ordine di partenza (come Array.sort)", _ref()["ordina_stabile"]["ordinata"], ids)


func test_ordinamento_v8_con_comparatore_casuale() -> void:
	var male: Array[String] = []
	for c in _ref()["ordina_casuale"]:
		var rng: Rng = Rng.new(int(c["seme"]))
		var lista: Array = range(int(c["n"]))
		var ord: Array = Js.ordina_v8(lista, func(_x: int, _y: int) -> float: return rng.prossimo() - 0.5)
		if ord != c["ordinata"]:
			male.append("n=%d seme %d" % [c["n"], c["seme"]])
	ok("sort con comparatore casuale identico a V8 (liste da 2 a 40 elementi)", male.is_empty(), "; ".join(male.slice(0, 4)))


func test_to_fixed_e_stringa() -> void:
	var r: Dictionary = Riferimenti.carica("nucleo")
	var male: Array[String] = []
	for c in r["to_fixed"]:
		var got: String = Js.to_fixed(float(c["x"]), int(c["d"]))
		if got != c["s"]:
			male.append("(%s).toFixed(%d) = %s invece di %s" % [str(c["x"]), c["d"], got, c["s"]])
	ok("toFixed identico a JavaScript su %d casi (anche le parita' come 0,125 e 2,5)" % r["to_fixed"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
	male.clear()
	for c in r["stringa"]:
		var got2: String = Js.stringa(c["x"])
		if got2 != c["s"]:
			male.append("%s invece di %s" % [got2, c["s"]])
	ok("numeri scritti come in JavaScript (String(x))", male.is_empty(), "; ".join(male))
