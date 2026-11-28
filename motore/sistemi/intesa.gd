class_name Intesa
extends SistemaSim
## Intesa tra coppie (handler-cutter): partite giocate insieme in linea. g.duo[«nomeA|nomeB»] = livello 0..1 (riempito dalla carriera). PWA: 11c-intesa.js.

const DUO_SIG: float = 0.1    # sul lancio tra i due la dispersione cala fino al 10%
const DUO_DROP: float = 0.3   # chi riceve perde fino al 30% di probabilita' di far cadere il disco
const DUO_FULL: float = 12.0  # partite insieme per l'intesa piena


## PWA: duoKey(a,b).
func duo_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## PWA: duoOf(a,b).
func duo_of(a: Variant, b: Variant) -> float:
	if a == null or b == null or a.t != 0 or b.t != 0 or g.duo.is_empty():
		return 0.0
	var v: Variant = g.duo.get(duo_key(a.full if a.full != "" else a.name, b.full if b.full != "" else b.name))
	return 0.0 if v == null else float(v)
