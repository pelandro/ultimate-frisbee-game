class_name SchermoPixel
extends RefCounted
## Dimensioni del buffer di gioco: circa 224 pixel di gioco in altezza, ingrandimento sempre intero (pixel nitidi).
## PWA: resize() in 20-ui/01-base-camera.js (PXS, VW, VH). Il buffer si disegna in una SubViewport VW x VH e si ingrandisce di PXS con filtro «nearest».

const ALTEZZA_RIFERIMENTO: float = 224.0


## Dato lo schermo in pixel fisici, restituisce {pxs, vw, vh}.
static func calcola(larghezza: int, altezza: int) -> Dictionary:
	var pxs: int = maxi(1, int(Js.arrotonda(altezza / ALTEZZA_RIFERIMENTO)))
	return {"pxs": pxs, "vw": ceili(float(larghezza) / pxs), "vh": ceili(float(altezza) / pxs)}


## Per un riquadro misurato in unita' dell'interfaccia: l'ingrandimento intero si decide sui pixel veri dello schermo (`scala` = pixel veri per unita').
## Restituisce {pxs, vw, vh, k}: `k` e' quante unita' occupa un pixel di gioco (PWA: PXS / DPR).
static func per_riquadro(dimensione: Vector2, scala: float) -> Dictionary:
	var s: float = scala if scala > 0.0 else 1.0
	var dim: Dictionary = calcola(int(Js.arrotonda(dimensione.x * s)), int(Js.arrotonda(dimensione.y * s)))
	dim["k"] = float(dim["pxs"]) / s
	return dim
