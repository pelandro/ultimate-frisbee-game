class_name RiproduttoreIngressi
extends RefCounted
## Rigioca una registrazione degli input (SessioneMotore.registrazione): per ogni fotogramma restituisce gli stessi comandi, nella stessa fase,
## lo stesso punto mirato e la stessa attesa dello zoom. Serve ai test di parita' (C2) e alle partite registrate come regressione (piano, 6.5).
## Formato compatto (come lo scrive tools/parita/genera-comandi.js): un fotogramma e' {dt, zh, mira, c}; [n, dt, zh] vale n fotogrammi uguali senza comandi ne' mira.

var sessione: SessioneMotore
var _f: Dictionary = {}


func _init(s: SessioneMotore) -> void:
	sessione = s


## Espande il formato compatto in un fotogramma per elemento.
static func espandi(compatta: Array) -> Array:
	var out: Array = []
	for e in compatta:
		if e is Array:
			for i in int(e[0]):
				out.append({"dt": float(e[1]), "zh": Js.vero(e[2]), "mira": null, "c": []})
		else:
			out.append(e)
	return out


## Esegue un fotogramma registrato.
func esegui(f: Dictionary) -> void:
	_f = f
	sessione.fotogramma(float(f["dt"]), self)


func comandi_fase(n: int) -> void:
	for c in _f.get("c", []):
		if int(c[0]) == n:
			sessione.comando(c[1], c[2])


func mira() -> Variant:
	var m: Variant = _f.get("mira")
	return null if m == null else [float(m[0]), float(m[1])]


func attesa_zoom() -> bool:
	return Js.vero(_f.get("zh"))
