extends Collaudo
## Superpoteri in partita: i pulsanti degli eroi (compaiono solo con i poteri accesi, il tocco trasforma), il nome annunciato
## e l'anello della combo. PWA: heroHud (20-ui/20-superpoteri.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_pulsanti() -> void:
	var p: PartitaApp = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	var s: MatchSim = p.sim
	var pulsanti: PulsantiEroi = p.hud._eroi
	pulsanti.aggiorna()
	ok("senza i Superpoteri non ci sono pulsanti", not pulsanti.visible)
	var chiavi: Array = ["lupo", "giraffa", "tele"]
	s.g.hero_on = true
	s.eroi.hero_init(chiavi, chiavi)
	s.eroi.hero_assign(s.t[0], chiavi)
	s.g.mode = "play"
	s.g.pull = null
	s.g.scheme_open = false
	pulsanti.aggiorna()
	var bottoni: Array = pulsanti.get_children().filter(func(c: Node) -> bool: return c is PulsantiEroi.BottoneEroe)
	ok("un pulsante per ciascuno dei tuoi eroi", pulsanti.visible and bottoni.size() == 3, str(bottoni.size()))
	s.g.hz[0]["lupo"] = 0.0
	pulsanti.aggiorna()
	(bottoni[0] as PulsantiEroi.BottoneEroe).button_down.emit()
	var eroe: GiocatoreSim = s.eroi.hero_of(0, "lupo")
	ok("il tocco trasforma l'eroe e fa ripartire la ricarica", eroe != null and eroe.hx > 0.0 and float(s.g.hz[0]["lupo"]) > 0.0)
	ok("l'anello della combo si stringe e riparte ogni CB_PER secondi", PulsantiEroi.fase_combo(-1.0, 5.0) == 0.0 and is_equal_approx(PulsantiEroi.fase_combo(2.0, 2.0 + Superpoteri.CB_PER * 2.5), 0.5))
	p.queue_free()
	await albero.process_frame
