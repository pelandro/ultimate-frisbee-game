class_name Progressione
extends RefCounted
## Crescita, talento e limiti delle statistiche. PWA: 10-sim/11-progressione.js (si completa con la tappa M4).


## PWA: capVal(name, k, t). Massimo di una statistica = talento del gruppo +-3 (fisso per giocatore e statistica), tra 50 e 99.
static func cap_val(nome: String, k: String, t: float) -> float:
	return clampf(t + ((Js.hash_str(nome + "|" + k) % 7) - 3), 50, 99)
