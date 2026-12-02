class_name AtletiInParallelo
extends RefCounted
## I calcoli degli omini delle scene laterali. Ogni omino a pixel (Atleta.rasterizza) costa alcuni millisecondi, e in un fotogramma ne servono fino a otto
## (due giocatori e le loro tre scie ciascuno): su un telefono di fascia media, calcolati tutti a ogni fotogramma, la scena andava a scatti. Per questo:
## - la posa avanza a passi (circa 20 al secondo, le scie a passi piu' larghi), cosi' le immagini si riusano; la posizione sullo schermo resta continua;
## - il calcolo va su piu' processori (WorkerThreadPool) e il disegno non lo aspetta: intanto mostra l'immagine precedente dello stesso omino.
## Si aspetta solo quando un giocatore non ha ancora nessuna immagine (l'inizio della scena). La PWA ricalcola a ogni fotogramma: l'aspetto e' lo stesso.

const MAX_MEMORIA: int = 400

var _memoria: Dictionary = {}   # chiave -> {img, n, c0, tex}
var _ultimo: Dictionary = {}    # posto (chi, scia o corpo, quale) -> l'ultima immagine disegnata
var _conto: Dictionary = {}     # quante volte un omino e' gia' stato disegnato in questo fotogramma (le scie sono tre)
var _atleti: Array = []         # un Atleta per processo: lo stato di disegno sta nell'oggetto
var _lavoro: Array = []         # le richieste in calcolo (non si toccano finche' il gruppo lavora)
var _risultati: Array = []      # un posto per ogni richiesta: ogni processo scrive solo nel suo (un Dictionary condiviso non va scritto da piu' processi)
var _kits: Array = []
var _gruppo: int = -1
var thread: bool = true


static func chiave(kits: Array, face: int, pose: Variant, rot: float, tt: float, hu: float, ghost: bool, who: Variant) -> int:
	return hash([kits[who.t], face, pose, rot, tt, hu, ghost, who.t, who.look])


## La richiesta [face, pose, rot, tt, hu, ghost, who] con posa, inclinazione e tempo portati al passo piu' vicino.
static func a_passi(r: Array) -> Array:
	var ghost: bool = r[5]
	var pose: Variant = r[1]
	var tt: float = 0.0   # le pose ferme e quelle gia' pronte non dipendono dal tempo
	if pose is String:
		if pose == "run":   # il ciclo della corsa
			tt = _fase(float(r[3]), TAU, 7 if ghost else 14)
		elif pose == "ready":   # il molleggio, sin(tt * 6)
			tt = _fase(float(r[3]), TAU / 6.0, 4)
	else:
		pose = _arrotonda(pose, 0.1 if ghost else 0.04)
	return [r[0], pose, snappedf(float(r[2]), 0.12 if ghost else 0.05), tt, r[4], ghost, r[6]]


static func _fase(tt: float, periodo: float, passi: int) -> float:
	return posmod(roundi(tt / periodo * passi), passi) * periodo / passi


static func _arrotonda(v: Variant, passo: float) -> Variant:
	if v is float:
		return snappedf(v, passo)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_arrotonda(x, passo))
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = _arrotonda(v[k], passo)
		return d
	return v


static func _posto(who: Variant, ghost: bool, quale: int) -> int:
	return hash([who.t, who.look, ghost, quale])


func _prossimo(conto: Dictionary, who: Variant, ghost: bool) -> int:
	var base: int = _posto(who, ghost, 0)
	var n: int = int(conto.get(base, 0))
	conto[base] = n + 1
	return _posto(who, ghost, n)


## Mette in calcolo le immagini che mancano. richieste: [[face, pose, rot, tt, hu, ghost, who]] (come le raccoglie DisegnoStacco).
## subito: si aspetta il calcolo e si disegna l'immagine di questo fotogramma, mai la precedente; serve quando qualcosa si disegna sopra l'omino in base alla sua posa
## (il disco in mano nel lancio del Greatest): con l'immagine in ritardo il braccio e il disco non sarebbero piu' insieme.
func prepara(richieste: Array, kits: Array, subito: bool = false) -> void:
	_raccogli(subito)
	_conto.clear()
	if _gruppo != -1:
		return   # il giro precedente non ha finito: si disegna con quello che c'e'
	_lavoro.clear()
	var visti: Dictionary = {}
	var conto: Dictionary = {}
	var urgente: bool = false
	for richiesta in richieste:
		var r: Array = a_passi(richiesta)
		var posto: int = _prossimo(conto, r[6], r[5])
		var k: int = chiave(kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		if _memoria.has(k):
			continue
		if not r[5] and not _ultimo.has(posto):
			urgente = true
		if visti.has(k):
			continue
		visti[k] = true
		_lavoro.append([k, r])
	if _lavoro.is_empty():
		return
	_kits = kits
	if _memoria.size() + _lavoro.size() > MAX_MEMORIA:
		_memoria.clear()
	while _atleti.size() < _lavoro.size():
		_atleti.append(Atleta.new())
	_risultati.clear()
	_risultati.resize(_lavoro.size())
	if thread:
		_gruppo = WorkerThreadPool.add_group_task(_calcola, _lavoro.size(), -1, true, "omini delle scene")
		if urgente or subito:
			_raccogli(true)
	else:
		for i in _lavoro.size():
			_calcola(i)
		_salva_risultati()


## Se il gruppo ha finito (o se si deve aspettarlo) mette le immagini in memoria.
func _raccogli(aspetta: bool) -> void:
	if _gruppo == -1 or (not aspetta and not WorkerThreadPool.is_group_task_completed(_gruppo)):
		return
	WorkerThreadPool.wait_for_group_task_completion(_gruppo)
	_gruppo = -1
	_salva_risultati()


func _salva_risultati() -> void:
	for i in _lavoro.size():
		_memoria[_lavoro[i][0]] = _risultati[i]


## La scena e' finita: si aspetta l'eventuale calcolo in corso e le immagini precedenti non valgono piu'.
func chiudi() -> void:
	_raccogli(true)
	_ultimo.clear()


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE and _gruppo != -1:
		WorkerThreadPool.wait_for_group_task_completion(_gruppo)


func _calcola(i: int) -> void:
	var r: Array = _lavoro[i][1]
	var res: Dictionary = (_atleti[i] as Atleta).rasterizza(_kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
	_risultati[i] = {"img": res["img"], "n": res["n"], "c0": res["c0"], "tex": null}


## Disegna un omino: l'immagine calcolata, la sua precedente se non e' ancora pronta, oppure la calcola ora (corpo senza nessuna immagine).
func disegna(atleta: Atleta, p: Pittore, kits: Array, x: float, gy: float, hip_h: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	var r: Array = a_passi([face, pose, rot, tt, hu, ghost, who])
	var posto: int = _prossimo(_conto, who, ghost)
	var k: int = chiave(kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
	var e: Variant = _memoria.get(k)
	if e == null:
		e = _ultimo.get(posto)
	if e == null:
		if ghost and thread:
			return   # la scia comparira' al fotogramma dopo
		var res: Dictionary = atleta.rasterizza(kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		e = {"img": res["img"], "n": res["n"], "c0": res["c0"], "tex": null}
		_memoria[k] = e
	_ultimo[posto] = e
	if e["tex"] == null:
		e["tex"] = ImageTexture.create_from_image(e["img"])
	Atleta.ombra(p, x, gy, hip_h, hu, ghost)
	Atleta.disegna_immagine(p, e["tex"], e["n"], e["c0"], x, gy, hip_h, hu, alpha, ghost)
