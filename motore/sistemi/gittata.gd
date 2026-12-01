class_name Gittata
extends SistemaSim
## Gittata del lanciatore e fiducia dei compagni (lo Sparo decide quanto lontano si lancia davvero). PWA: 07c-gittata.js.
## throw_comf: fino a questa distanza il lancio e' preciso; oltre, la precisione crolla. throw_max: oltre non arriva, cade corto.


## PWA: throwComf(p).
func throw_comf(p: GiocatoreSim) -> float:
	return maxf(20.0, p.s.spa * 0.9 - 12.0) + s.eroi.hero_range(p.t)   # hero_range: il signore del vento dei superpoteri


## PWA: throwMax(p).
func throw_max(p: GiocatoreSim) -> float:
	return maxf(26.0, p.s.spa * 1.1 - 6.0) + s.eroi.hero_range(p.t)


## PWA: trustOf(c,th). Fiducia 0..1 del compagno c nel lanciatore th: la tua squadra la costruisce con l'intesa, l'IA ha una fiducia base che cresce col livello.
func trust_of(c: GiocatoreSim, th: GiocatoreSim) -> float:
	if c == null or th == null:
		return 0.5
	if th.t == 0 and not g.auto:
		return clampf(0.3 + 0.7 * s.intesa.duo_of(c, th), 0.3, 1.0)
	return clampf(0.45 + 0.45 * s.punto.aik(th.t)["smart"], 0.45, 0.9)


## PWA: reachSeen(c,th). Fin dove il cutter c pensa che il lanciatore th possa arrivare.
func reach_seen(c: GiocatoreSim, th: GiocatoreSim) -> float:
	return lerpf(throw_comf(th), throw_max(th), trust_of(c, th))


## PWA: deepRun(c,th). Quanto in profondita' (m davanti al disco) il cutter e' disposto a spingersi.
func deep_run(c: GiocatoreSim, th: GiocatoreSim) -> float:
	var speedy: float = (c.s.vel + s.atl.ath_stat(c, "sal")) / 2.0
	var run: float = 28.0 + speedy * 0.45
	if th != null:
		return maxf(14.0, minf(run, reach_seen(c, th) - 3.0))
	return minf(run, 40.0)


## PWA: deepAppetite(c,th). Peso della probabilita' di tagliare lungo.
func deep_appetite(c: GiocatoreSim, th: GiocatoreSim) -> float:
	if th != null:
		return clampf(0.45 + (reach_seen(c, th) - 30.0) / 42.0, 0.3, 1.7)
	return 1.0
