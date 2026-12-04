class_name AtletiInParallelo
extends RefCounted
## Rasterizza gli omini del fotogramma sui worker. Il disegno usa la posa di questo fotogramma: mani, disco e scie avanzano insieme come nella PWA.

const MAX_MEMORIA: int = 400

var _memoria: Dictionary = {}   # chiave -> {img, n, c0, tex}
var _atleti: Array[Atleta] = []
var _lavoro: Array = []
var _risultati: Array[Dictionary] = []
var _kits: Array = []
var thread: bool = true


static func chiave(kits: Array, face: int, pose: Variant, rot: float, tt: float, hu: float, ghost: bool, who: Variant) -> int:
	# Solo corsa e molleggio dipendono da tt. Le pose già calcolate e quelle ferme si possono riusare senza arrotondarle.
	var fase: float = tt if pose is String and (pose == "run" or pose == "ready") else 0.0
	return hash([kits[who.t], face, pose, rot, fase, hu, ghost, who.t, who.look])


## richieste: [[face, pose, rot, tt, hu, ghost, who]], come nel passaggio a vuoto di DisegnoStacco.
func prepara(richieste: Array, kits: Array) -> void:
	if _memoria.size() + richieste.size() > MAX_MEMORIA:
		_memoria.clear()
	_lavoro.clear()
	var visti: Dictionary = {}
	for r in richieste:
		var k: int = chiave(kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		if _memoria.has(k) or visti.has(k):
			continue
		visti[k] = true
		_lavoro.append([k, r])
	if _lavoro.is_empty():
		return
	_kits = kits
	while _atleti.size() < _lavoro.size():
		_atleti.append(Atleta.new())
	_risultati.resize(_lavoro.size())
	if thread:
		var gruppo: int = WorkerThreadPool.add_group_task(_calcola, _lavoro.size(), -1, true, "omini delle scene")
		WorkerThreadPool.wait_for_group_task_completion(gruppo)
	else:
		for i in _lavoro.size():
			_calcola(i)
	for i in _lavoro.size():
		_memoria[_lavoro[i][0]] = _risultati[i]


func _calcola(i: int) -> void:
	var r: Array = _lavoro[i][1]
	_risultati[i] = _atleti[i].rasterizza(_kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])


func disegna(atleta: Atleta, p: Pittore, kits: Array, x: float, gy: float, hip_h: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	var k: int = chiave(kits, face, pose, rot, tt, hu, ghost, who)
	var e: Variant = _memoria.get(k)
	if e == null:
		e = atleta.rasterizza(kits, face, pose, rot, tt, hu, ghost, who)
		_memoria[k] = e
	if not e.has("tex"):
		e["tex"] = ImageTexture.create_from_image(e["img"])
	Atleta.ombra(p, x, gy, hip_h, hu, ghost)
	Atleta.disegna_immagine(p, e["tex"], e["n"], e["c0"], x, gy, hip_h, hu, alpha, ghost)
