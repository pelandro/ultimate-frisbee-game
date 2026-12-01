class_name Poser
extends SistemaSim
## Tratto Poser: con il disco in mano e lo stall che sale rende di piu'. Sostituisce p.s con una copia maggiorata (l'originale resta in p.pzb). PWA: 24-poser.js.

const POSER_PT: float = 1.0   # +1 a ogni statistica per secondo di stall...
const POSER_MAX: float = 9.0  # ...al massimo +9


## PWA: poserBoost(p).
func poser_boost(p: GiocatoreSim) -> float:
	return clampf(g.stall_t * POSER_PT, 0.0, POSER_MAX) if (p.tratto == "poser" and g.holder == p and g.flight == null) else 0.0


## PWA: poserTick(). Gira a ogni fotogramma di gioco.
func poser_tick() -> void:
	var h: GiocatoreSim = g.holder
	var b: float = poser_boost(h) if h != null else 0.0
	var on: Array = g.pz
	for i in range(on.size() - 1, -1, -1):
		var p: GiocatoreSim = on[i]
		if p != h or b <= 0.0:
			p.s = p.pzb   # chi non ha piu' il disco (o lo stall e' a zero) torna com'era
			p.pzb = null
			on.remove_at(i)
	if h != null and b > 0.0:
		if h.pzb == null:
			h.pzb = h.s
			h.s = h.pzb.duplicate()
			on.append(h)
		for k in Campo.KEYS:
			h.s[k] = minf(99.0, h.pzb[k] + b)


## PWA: poserReset(). A ogni punto, a ogni nuova partita e a fine partita.
func poser_reset() -> void:
	for p in g.pz:
		if p.pzb != null:
			p.s = p.pzb
			p.pzb = null
	g.pz = []
