class_name Scossa
extends RefCounted
## La scossa dello schermo dopo mete, stoppate e scontri: il disegno trema per tre decimi, sempre meno. Il caso e' solo della grafica.
## PWA: shake, HOOKS.shake e il pezzo di render che trasla la tela (90-avvio/01-ciclo-principale.js).

const DURATA: float = 0.3

var ridotta: bool = false   # «riduci animazioni»: nessuna scossa
var ampiezza: float = 0.0
var resta: float = 0.0
var _caso: Rng = Rng.new(1)


## PWA: HOOKS.shake(a).
func colpo(a: float) -> void:
	if ridotta:
		return
	ampiezza = maxf(ampiezza * resta / DURATA, a)
	resta = DURATA


## Lo spostamento del disegno (pixel di gioco) per questo fotogramma.
func passo(dt: float) -> Vector2:
	if resta <= 0.0:
		return Vector2.ZERO
	resta = maxf(0.0, resta - dt)
	var k: float = resta / DURATA
	var m: float = ampiezza * 0.45 * k * k
	return Vector2(Js.arrotonda((_caso.prossimo() - 0.5) * 2.0 * m), Js.arrotonda((_caso.prossimo() - 0.5) * 2.0 * m))
