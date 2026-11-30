extends Collaudo
## La partita veloce con le squadre di tutti i campionati (PWA: qLgs, qDivAll, qRoster): la schermata si apre, cambia divisione e campionato, e ogni campionato offre club con una rosa valida.
## Non confronta con la PWA (le rose sono provate da test_rose_leghe e test_rose_club): controlla l'incastro della schermata.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append((e as Button).text)
	return out


func _premi(radice: Node, testo: String) -> void:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == testo:
			(e as Button).pressed.emit()
			return


func _voci(radice: Node) -> int:
	var n: int = 0
	for e in radice.find_children("*", "ItemList", true, false):
		n = maxi(n, (e as ItemList).item_count)
	return n


func test_schermata_e_rose() -> void:
	var sc: Control = (load("res://app/schermate/partita_veloce.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(sc)
	await albero.process_frame
	var b: Array[String] = _pulsanti(sc)
	ok("la divisione maschile ha Italia, USA, Belgio, Francia, Germania e Regno Unito", ["Maschile", "Femminile", "Italia", "USA", "Belgio", "Francia", "Germania", "Regno Unito"].all(func(t: String) -> bool: return b.has(t)), "; ".join(b))
	_premi(sc, "USA")
	await albero.process_frame
	ok("gli USA hanno le loro otto Conference", _pulsanti(sc).filter(func(t: String) -> bool: return t.ends_with("Conference")).size() == 8 and _voci(sc) == 6, "voci %d" % _voci(sc))
	_premi(sc, "Femminile")
	await albero.process_frame
	var f: Array[String] = _pulsanti(sc)
	ok("la divisione femminile ha i suoi campionati", ["Italia Women", "Regno Unito Women", "Belgio Women", "Francia Women", "Germania Women", "USA Women"].all(func(t: String) -> bool: return f.has(t)), "; ".join(f))
	sc.queue_free()
	await albero.process_frame
	var male: Array[String] = []
	for nome in ["New York PoNY", "Tchac", "M.U.C.", "Clapham Ultimate", "Mooncatchers", "BFD Shout", "Iceni", "Freezgo Women", "Heidees Women", ClubUsa.w_names()[2]]:
		var r9: Array = SchermataPartitaVeloce.rosa(nome, 9)
		var r7: Array = SchermataPartitaVeloce.rosa(nome, 7)
		if r9.size() < 9 or r7.size() < 7 or Potenza.roster_power(r9) < 30.0:
			male.append("%s: rosa di %d/%d giocatori" % [nome, r9.size(), r7.size()])
	ok("i club di ogni campionato hanno una rosa per la partita veloce", male.is_empty(), "; ".join(male))
