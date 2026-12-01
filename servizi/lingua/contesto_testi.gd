class_name ContestoTesti
extends RefCounted
## Dice se le scritte che stanno nascendo vanno al femminile (PWA: femNow in 20-ui/19-femminile.js). Lo dichiara ogni schermata Women quando si apre;
## chi non dichiara niente eredita quello che c'e' sotto, e quando il nodo esce dalla scena la sua dichiarazione se ne va con lui.

static var _dichiarati: Array = []   # [[id del nodo, al femminile]], l'ultimo vince


static func donne() -> bool:
	return not _dichiarati.is_empty() and bool(_dichiarati.back()[1])


## `nodo` e' la schermata (o la finestra sopra) che dichiara; si puo' richiamare per cambiare idea (per esempio scegliendo Women).
static func dichiara(nodo: Node, al_femminile: bool) -> void:
	var id: int = nodo.get_instance_id()
	for d in _dichiarati:
		if d[0] == id:
			d[1] = al_femminile
			return
	_dichiarati.append([id, al_femminile])
	nodo.tree_exiting.connect(func() -> void: _togli(id), CONNECT_ONE_SHOT)


static func _togli(id: int) -> void:
	_dichiarati = _dichiarati.filter(func(d: Array) -> bool: return d[0] != id)
