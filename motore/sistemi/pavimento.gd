class_name Pavimento
extends SistemaSim
## Pavimento del gioco di squadra: in partita Lancio, Buco, Sparo, Visione e Resistenza non scendono sotto un pavimento morbido. PWA: 28-pavimento.js.
## Vale solo in partita: l'originale resta in p.b (restoreForm) e l'Overall non cambia.

const FLOW_KEYS: Array[String] = ["lan", "buc", "spa", "vis", "res"]
const FLOW_F: float = 60.0
const FLOW_K: float = 0.4


## PWA: flowFloor(k,v).
static func flow_floor(k: String, v: float) -> float:
	if FLOW_KEYS.has(k) and v < FLOW_F:
		return Js.arrotonda(FLOW_F - (FLOW_F - v) * FLOW_K)
	return v


## PWA: flowAll(). Per le modalita' che non passano da applyForm (Ultimate Team): stessa cosa su una copia.
func flow_all() -> void:
	for p in s.sq + t[1]:
		if p.b.is_empty():
			p.b = p.s.duplicate()
			p.s = p.s.duplicate()
		for k in FLOW_KEYS:
			p.s[k] = flow_floor(k, p.s[k])
