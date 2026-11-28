class_name SchermoPixel
extends RefCounted
## Dimensioni del buffer di gioco: circa 224 pixel di gioco in altezza, ingrandimento sempre intero (pixel nitidi).
## PWA: resize() in 20-ui/01-base-camera.js (PXS, VW, VH). Il buffer si disegna in una SubViewport VW x VH e si ingrandisce di PXS con filtro «nearest».

const ALTEZZA_RIFERIMENTO: float = 224.0


## Dato lo schermo in pixel fisici, restituisce {pxs, vw, vh}.
static func calcola(larghezza: int, altezza: int) -> Dictionary:
	var pxs: int = maxi(1, int(Js.arrotonda(altezza / ALTEZZA_RIFERIMENTO)))
	return {"pxs": pxs, "vw": ceili(float(larghezza) / pxs), "vh": ceili(float(altezza) / pxs)}
