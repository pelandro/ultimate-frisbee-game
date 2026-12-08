extends Collaudo
## L'inquadratura della partita segue il gioco con una molla smorzata (scelta dell'app, docs/DIFFERENZE-NOTE.md): parte e si ferma senza strappi, arriva
## in tempi simili all'inseguimento della PWA e non va oltre il punto. Lo zoom non cambia (decide anche l'attesa dell'azione: tests/parita/test_comandi.gd).

const DT: float = 1.0 / 60.0


func area() -> String:
	return "motore"


func livello() -> String:
	return "rapido"


func test_molla_senza_strappi() -> void:
	# un salto del bersaglio di 10 metri, alla velocita' normale della PWA (5 al secondo)
	var x_pwa: float = 0.0
	var x: float = 0.0
	var v: float = 0.0
	var primo_pwa: float = 0.0
	var primo: float = 0.0
	var oltre: bool = false
	var t_pwa: float = -1.0
	var t: float = -1.0
	for i in 240:
		var prima_pwa: float = x_pwa
		var prima: float = x
		x_pwa += (10.0 - x_pwa) * (1.0 - exp(-DT * 5.0))
		var m: Vector2 = CameraPartita._molla(x, 10.0, v, 5.0 * CameraPartita.MOLLA, DT)
		x = m.x
		v = m.y
		if i == 0:
			primo_pwa = x_pwa - prima_pwa
			primo = x - prima
		oltre = oltre or x > 10.0001
		if t_pwa < 0.0 and x_pwa > 9.5:
			t_pwa = i * DT
		if t < 0.0 and x > 9.5:
			t = i * DT
	ok("parte piano: il primo passo e' molto piu' corto di quello della PWA", primo < primo_pwa * 0.25, "%.3f contro %.3f metri" % [primo, primo_pwa])
	ok("non va oltre il punto", not oltre)
	ok("arriva in tempi simili (entro il doppio)", t > 0.0 and t <= t_pwa * 2.0, "%.2f s contro %.2f s" % [t, t_pwa])
