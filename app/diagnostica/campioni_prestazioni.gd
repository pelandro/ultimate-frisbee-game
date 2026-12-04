class_name CampioniPrestazioni
extends RefCounted
## Statistiche dei campioni raccolti da C3 e dalle prove con renderer attivo.


static func statistiche(a: PackedFloat64Array) -> Dictionary:
	var o: PackedFloat64Array = a.duplicate()
	o.sort()
	var somma: float = 0.0
	var oltre: PackedInt32Array = PackedInt32Array([0, 0, 0])
	for x: float in o:
		somma += x
		oltre[0] += int(x > 16.67)
		oltre[1] += int(x > 20.0)
		oltre[2] += int(x > 33.33)
	if o.is_empty():
		return {"n": 0}
	var n: int = o.size()
	var mediana: float = (o[(n - 1) / 2] + o[n / 2]) / 2.0
	return {"n": n, "media": somma / n, "mediana": mediana, "p95": o[ceili(n * 0.95) - 1],
		"p99": o[ceili(n * 0.99) - 1], "max": o[n - 1], "oltre": oltre}


static func memoria() -> Dictionary:
	var renderer: bool = DisplayServer.get_name() != "headless"
	var dati: Dictionary = {"heap_bytes": OS.get_static_memory_usage(),
		"heap_picco_bytes": OS.get_static_memory_peak_usage(),
		"nodi": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"oggetti": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"risorse": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) if renderer else null,
		"video_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) if renderer else null,
	}
	if OS.get_name() in ["Linux", "Android"]:
		var stato: FileAccess = FileAccess.open("/proc/self/status", FileAccess.READ)
		while stato != null and not stato.eof_reached():
			var riga: String = stato.get_line()
			if riga.begins_with("VmRSS:"):
				dati["rss_kib"] = riga.trim_prefix("VmRSS:").strip_edges().to_int()
			elif riga.begins_with("VmHWM:"):
				dati["rss_picco_kib"] = riga.trim_prefix("VmHWM:").strip_edges().to_int()
	return dati
