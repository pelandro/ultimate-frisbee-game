extends Collaudo
## Parita' P0 di MathJs con V8: ogni funzione deve dare lo stesso numero di Node 22, bit per bit, su ~1000 ingressi e sui casi limite.
## Gli ingressi si rigenerano con lo stesso Rng della ricetta (tools/parita/genera.js, caso math_js).

var _r: Dictionary


func area() -> String:
	return "nucleo"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("math_js")
	return _r


func _chiama(nome: String, a: float, b: float) -> float:
	match nome:
		"hypot": return MathJs.hypot(a, b)
		"atan2": return MathJs.atan2(a, b)
		"pow": return MathJs.pow(a, b)
		"sin": return MathJs.sin(a)
		"cos": return MathJs.cos(a)
		"exp": return MathJs.exp(a)
		"log": return MathJs.log(a)
		"asin": return MathJs.asin(a)
		"acos": return MathJs.acos(a)
	return NAN


static func _uguali(x: float, y: float) -> bool:
	return x == y or (is_nan(x) and is_nan(y))


func test_funzioni_su_intervalli() -> void:
	var n: int = _ref()["per_intervallo"]
	for nome in _ref()["ricette"]:
		var c: Dictionary = _ref()["ricette"][nome]
		var r: Rng = Rng.new(c["seme"])
		var uscite: Array = _ref()["uscite"][nome]
		var idx: int = 0
		var diversi: int = 0
		var esempio: String = ""
		for intervallo in c["int"]:
			var lo: float = intervallo[0]
			var hi: float = intervallo[1]
			for i in n:
				var a: float = lo + r.prossimo() * (hi - lo)
				var b: float = lo + r.prossimo() * (hi - lo) if c["argomenti"] == 2 else 0.0
				var v: float = _chiama(nome, a, b)
				if not _uguali(v, uscite[idx]):
					diversi += 1
					if esempio.is_empty():
						esempio = " es. %s(%s%s) = %s invece di %s" % [nome, a, ", %s" % b if c["argomenti"] == 2 else "", v, uscite[idx]]
				idx += 1
		ok("%s identica a V8 su %d valori" % [nome, idx], diversi == 0, "%d diversi%s" % [diversi, esempio])


func test_casi_limite() -> void:
	var male: Array[String] = []
	for nome in _ref()["speciali"]:
		for c in _ref()["speciali"][nome]:
			var ing: Variant = c["ingresso"]
			var v: float = _chiama(nome, ing[0], ing[1]) if ing is Array else _chiama(nome, ing, 0.0)
			if not _uguali(v, c["uscita"]):
				male.append("%s(%s)=%s invece di %s" % [nome, ing, v, c["uscita"]])
	ok("casi limite (zeri, multipli di pi, 709/-745, pow con interi e negativi)", male.is_empty(), "; ".join(male))
