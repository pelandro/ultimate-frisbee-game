extends Collaudo
## Il giocatore in tuffo del titolo (PWA: 28-titolo-tuffo.js): corre, prende il disco e resta fermo; con «riduci animazioni» e le volte dopo e' gia' fermo.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _titolo() -> Array:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(844, 390)
	albero.root.add_child(vp)
	var radice: Control = (load("res://app/main.tscn") as PackedScene).instantiate() as Control
	vp.add_child(radice)
	await albero.process_frame
	await albero.process_frame
	return [vp, radice.find_child("tuffo", true, false)]


func test_tuffo() -> void:
	var prima: int = Animazioni.forzato
	Animazioni.forzato = 0
	TuffoTitolo.vista = false
	var a: Array = await _titolo()
	var tuffo: TuffoTitolo = a[1]
	ok("il titolo ha il giocatore, ancora in corsa", tuffo != null and not tuffo.fatto)
	for i in 80:
		tuffo.avanza(0.05)
	ok("dopo la corsa e il volo il disco e' preso e la scena si ferma", tuffo.fatto and TuffoTitolo.vista and (tuffo._insegna as InsegnaTitolo).disco_preso(), str(tuffo.t))
	a[0].queue_free()
	await albero.process_frame
	var b: Array = await _titolo()
	ok("la volta dopo e' gia' ferma", (b[1] as TuffoTitolo).fatto)
	b[0].queue_free()
	await albero.process_frame
	TuffoTitolo.vista = false
	Animazioni.forzato = 1
	var c: Array = await _titolo()
	ok("con «riduci animazioni» e' ferma subito", (c[1] as TuffoTitolo).fatto and (c[1] as TuffoTitolo).t == 0.0)
	c[0].queue_free()
	await albero.process_frame
	Animazioni.forzato = prima
