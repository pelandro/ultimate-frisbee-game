class_name Durata
extends SistemaSim
## Durata della partita: arcade 7 mete, competitiva 11, lunga 15. L'half time arriva alla meta' (arrotondata in su). PWA: 17-durata.js.

const LEN_OPTS: Array = [{"n": 7, "name": "Arcade", "txt": "Si vince a 7 mete: la partita di sempre, una decina di minuti."},
	{"n": 11, "name": "Competitiva", "txt": "Si vince a 11 mete: contano di più cambi, energie e linee."},
	{"n": 15, "name": "Lunga", "txt": "Si vince a 15 mete, come nelle partite vere: una maratona."}]


## PWA: lenOk(n).
static func len_ok(n: int) -> int:
	for o in LEN_OPTS:
		if o["n"] == n:
			return n
	return Campo.MATCH_TARGET


## PWA: halfAt().
func half_at() -> int:
	return int(ceilf((g.target if g.target != 0.0 else float(Campo.MATCH_TARGET)) / 2.0))


## PWA: lenK(). 1 ai 7 punti, 0,64 agli 11, 0,47 ai 15.
func len_k() -> float:
	return float(Campo.MATCH_TARGET) / (g.target if g.target != 0.0 else float(Campo.MATCH_TARGET))
