class_name AtletiInParallelo
extends RefCounted
## I calcoli degli omini delle scene laterali, in parallelo. Ogni omino a pixel (Atleta.rasterizza) costa qualche millisecondo, e in un fotogramma ne servono fino a otto
## (due giocatori e le loro tre scie ciascuno): sul telefono, uno dopo l'altro, sarebbero troppi. DisegnoStacco prima elenca gli omini che servono (solo_richieste), poi
## `prepara` li calcola su piu' processori (WorkerThreadPool) e si aspetta la fine, infine il disegno vero trova le immagini gia' pronte in memoria.
## Il risultato e' lo stesso del calcolo diretto (Atleta.rasterizza), solo piu' veloce; una memoria evita di rifare lo stesso omino (le scie sono pose di pochi istanti prima).

const MAX_MEMORIA: int = 400

var _memoria: Dictionary = {}   # chiave -> {img, n, c0, tex}
var _atleti: Array = []         # un Atleta per processo: lo stato di disegno sta nell'oggetto
var _lavoro: Array = []         # le richieste da calcolare in questo giro
var _risultati: Array = []      # un posto per ogni richiesta: ogni processo scrive solo nel suo (un Dictionary condiviso non va scritto da piu' processi)
var _kits: Array = []
var thread: bool = true


static func chiave(kits: Array, face: int, pose: Variant, rot: float, tt: float, hu: float, ghost: bool, who: Variant) -> int:
	return hash([kits[who.t], face, pose, rot, tt, hu, ghost, who.t, who.look])


## Calcola in parallelo le immagini che mancano. richieste: [[face, pose, rot, tt, hu, ghost, who]] (come le raccoglie DisegnoStacco).
func prepara(richieste: Array, kits: Array) -> void:
	_kits = kits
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
	if _memoria.size() + _lavoro.size() > MAX_MEMORIA:
		_memoria.clear()
	while _atleti.size() < _lavoro.size():
		_atleti.append(Atleta.new())
	_risultati.clear()
	_risultati.resize(_lavoro.size())
	if thread and _lavoro.size() > 1:
		var id: int = WorkerThreadPool.add_group_task(_calcola, _lavoro.size(), -1, true, "omini delle scene")
		WorkerThreadPool.wait_for_group_task_completion(id)
	else:
		for i in _lavoro.size():
			_calcola(i)
	for i in _lavoro.size():
		_memoria[_lavoro[i][0]] = _risultati[i]


func _calcola(i: int) -> void:
	var r: Array = _lavoro[i][1]
	var res: Dictionary = (_atleti[i] as Atleta).rasterizza(_kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
	_risultati[i] = {"img": res["img"], "n": res["n"], "c0": res["c0"], "tex": null}


## Disegna un omino gia' calcolato (o lo calcola ora, se manca).
func disegna(atleta: Atleta, p: Pittore, kits: Array, x: float, gy: float, hip_h: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	var k: int = chiave(kits, face, pose, rot, tt, hu, ghost, who)
	var e: Variant = _memoria.get(k)
	if e == null:
		var res: Dictionary = atleta.rasterizza(kits, face, pose, rot, tt, hu, ghost, who)
		e = {"img": res["img"], "n": res["n"], "c0": res["c0"], "tex": null}
		_memoria[k] = e
	if e["tex"] == null:
		e["tex"] = ImageTexture.create_from_image(e["img"])
	Atleta.ombra(p, x, gy, hip_h, hu, ghost)
	Atleta.disegna_immagine(p, e["tex"], e["n"], e["c0"], x, gy, hip_h, hu, alpha, ghost)
