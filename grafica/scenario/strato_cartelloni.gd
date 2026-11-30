class_name StratoCartelloni
extends StratoMondo
## I cartelloni a bordo campo (PWA: 20-ui/18-cartelloni.js, chiamati da drawStands e drawSideline) come strato trattenuto (vedi StratoMondo). Sta dopo il pubblico alla GPU,
## perche' i cartelloni coprono i piedi della prima fila. Due file: in alto, davanti alla tribuna (si vede se il bordo alto del campo e' sotto la barra), e in basso, sotto il
## campo (si vede se il bordo basso e' sullo schermo). Si ridisegna anche quando cambia un LED (cambio di scritta, lampeggio alla meta).

const SOTTO_CAMPO: int = 14   # la fila in basso sta 14 pixel sotto il bordo del campo

var cartelloni: Cartelloni
var bordo: Bordocampo
var pubblico: Pubblico
var tribune: Tribune
var _alta: bool = false
var _bassa: bool = false
var _pool: Array[NodoRitaglio] = []


func _inizia() -> void:
	cartelloni = Cartelloni.new(scena)
	bordo = Bordocampo.new(scena, DisegnoCampo.new(null, cam_sc))
	pubblico = Pubblico.new(scena)
	tribune = Tribune.new(scena, pubblico)


## Bit 1: si vede la fila in alto (come drawStands: se il bordo alto del campo e' sotto la barra c'e' qualcosa da vedere); bit 2: la fila in basso (come drawSideline: if(y1>VH)return).
func _si_vede(cam: CameraPartita) -> int:
	_alta = cam.oyi > cam.bar
	_bassa = cam.syw(Campo.FIELD_W) <= cam.vh
	return (1 if _alta else 0) + (2 if _bassa else 0)


func _firma(_cam: CameraPartita) -> PackedInt32Array:
	var f: PackedInt32Array = cartelloni.firma(_alta, _bassa)
	var g: StatoPartita = scena.g
	if _bassa and g.mode == "banner" and g.banner != null:   # la tribuna vicina salta alla meta
		f.append(int(floor(float(g.tick) * 8.0)))
	return f


func _disegna_tutto() -> void:
	scena.ritagli = []
	if _alta:
		var y0: int = cam_sc.syw(0.0)
		if StadioOro.attivo(scena.v) and vista.cam.oyi > vista.cam.bar:   # il nastro e gli striscioni dello Stadio d'Oro, dietro i cartelloni
			StadioOro.fronte(scena, y0)
		if scena.v.get("big") == true:   # lo striscione dei tifosi sopra le prime file (dietro i cartelloni)
			var cam: CameraPartita = vista.cam
			var righe: int = Tribune.STAND_ROWS[scena.lv]
			bordo.striscione(maxi(cam.bar + 1 - (cam.oyi - int(StratoScenario.ALTEZZA_SOPRA)), y0 - 3 - 5 * mini(righe, 3) - 10))
		cartelloni.fila_alta(y0)
	if _bassa:
		cartelloni.fila_bassa(cam_sc.syw(Campo.FIELD_W) + SOTTO_CAMPO, null)
		tribune.near_stand(cam_sc.syw(Campo.FIELD_W))   # sotto i cartelloni, sugli schermi alti: la tribuna vicina vista da dietro (drawSideline)
	var r: Array = scena.ritagli
	while _pool.size() < r.size():
		var nodo: NodoRitaglio = NodoRitaglio.new()
		add_child(nodo)
		_pool.append(nodo)
	for i in _pool.size():
		if i < r.size():
			_pool[i].mostra(r[i]["area"], r[i]["fn"])
		else:
			_pool[i].visible = false
	scena.ritagli = []
