class_name DisegnoReplay
extends RefCounted


## PWA: renderReplay(frame,dt), la parte degli omini e del disco (il campo e la camera sono quelli di sempre). Immediato: dura pochi secondi.
static func disegna(omini: DisegnoOmini, frame: Dictionary, tick: float) -> void:
	var lista: Array = frame["p"]
	var ordine: Array = range(lista.size())
	ordine = Js.ordina_stabile(ordine, func(a: int, b: int) -> float: return lista[a]["y"] - lista[b]["y"])
	var disco_in_mano: Vector2i
	var portatore: int = frame["h"]
	for idx in ordine:
		var q: Dictionary = lista[idx]
		var x: int = omini.cam.sxw(q["x"])
		var y: int = omini.cam.syw(q["y"])
		omini.p.pell(x + 1, y, 5, 1, "rgba(10,30,10,.28)")
		if idx == portatore:
			omini.p.pring(x, y, 9, 3, omini.pal["gold"], 1)
		var mano: Vector2i
		var verso: int = q["dir"] if q["dive"] > 0.0 else q["face"]
		if q["dive"] > 0.45:
			mano = omini.puppet_dive(x + verso * 6 * q["dive"], y, omini.uni[q["team"]], q["look"], verso, 2.0 + 7.0 * q["air"])
		else:
			var posa: String = "reach" if q["dive"] > 0.0 else q["pose"]
			mano = omini.puppet(x, y, omini.uni[q["team"]], q["look"], verso, posa, q["phase"], minf(1.0, q["speed"] / 6.0), 0.0, {"hero": q.get("hero"), "sc": q.get("scale", 1.0)})
		if idx == portatore:
			disco_in_mano = DisegnoOmini._disco_sulla_mano(mano, verso)
	if portatore >= 0 and portatore < lista.size():
		omini.pdisc_sprite(disco_in_mano.x, disco_in_mano.y, tick * 3.0, 0, 0, false)
		return
	var d: Array = frame["d"]
	var lift: float = d[2] * omini.cam.s * 0.5
	omini.p.pell(omini.cam.sxw(d[0]), omini.cam.syw(d[1]), 3, 1, "rgba(10,30,10,.28)")
	omini.pdisc_sprite(omini.cam.sxw(d[0]), omini.cam.syw(d[1]) - lift - 2, tick * 22.0, 2 if lift > 10.0 else 1, 0, frame["kind"] == "hammer")
