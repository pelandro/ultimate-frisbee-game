class_name MescolaPrecocita
extends RefCounted
## PWA: PREC_W e precMix (30-carriera/32-precocita.js). Sta nel motore perche' la generazione delle rose vere la usa; la mappa delle
## precocita' (che legge i dati dei campionati) sta in dominio/campionati/italia/precocita.gd.

const PREC_W: float = 0.7


## PWA: precMix(p, h). Mescola precocita' e caso e riporta il risultato a una distribuzione uniforme.
static func mescola(p: float, h: float) -> float:
	var a: float = PREC_W
	var b: float = 1 - PREC_W
	var x: float = a * p + b * h
	if x < b:
		return x * x / (2 * a * b)
	if x <= a:
		return (x - b / 2) / a
	return 1 - (1 - x) * (1 - x) / (2 * a * b)
