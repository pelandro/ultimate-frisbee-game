extends Collaudo
## Le immagini degli omini delle scene laterali (AtletiInParallelo): la posa avanza a passi perche' le immagini si riusino, e il disegno non aspetta il calcolo.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


class Chi:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}


## Il ciclo della corsa si ripete: dopo il primo giro non si calcola piu' niente di nuovo.
func test_la_corsa_riusa_le_immagini() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	par.thread = false
	var kits: Array = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
	var chi: Chi = Chi.new()
	for i in 120:   # quattro secondi a 30 fotogrammi
		par.prepara([[1, "run", 0.0, i / 30.0 * 11.0, 38.6, false, chi]], kits)
	ok("la corsa usa al massimo 14 immagini in quattro secondi", par._memoria.size() > 6 and par._memoria.size() <= 14, str(par._memoria.size()))
	var a: Array = AtletiInParallelo.a_passi([1, "up", 0.31, 5.0, 38.6, false, chi])
	ok("il salto non dipende dal tempo", a == AtletiInParallelo.a_passi([1, "up", 0.31, 9.0, 38.6, false, chi]))
	var tuffo: Dictionary = Atleta.dive_mo(0.2, 0.0, 80.0, 0.0)
	var quasi: Dictionary = Atleta.dive_mo(0.2001, 0.0, 80.0, 0.0)
	ok("due istanti vicinissimi del tuffo sono la stessa immagine", AtletiInParallelo.a_passi([1, tuffo["pose"], tuffo["rot"], 0.0, 38.6, false, chi])
			== AtletiInParallelo.a_passi([1, quasi["pose"], quasi["rot"], 0.0, 38.6, false, chi]))


## Con i processori in parallelo: il primo fotogramma aspetta (non c'e' ancora niente da mostrare), poi si va avanti con l'immagine precedente.
func test_non_aspetta_il_calcolo() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
	var chi: Chi = Chi.new()
	par.prepara([[1, "ready", 0.0, 0.0, 38.6, false, chi]], kits)
	ok("all'inizio della scena l'immagine c'e' subito", par._gruppo == -1 and par._memoria.size() == 1, str(par._memoria.size()))
	par._ultimo[AtletiInParallelo._posto(chi, false, 0)] = par._memoria.values()[0]   # il primo disegno
	par.prepara([[1, "up", 0.3, 0.0, 38.6, false, chi]], kits)
	ok("la posa dopo si calcola senza fermare il gioco", par._gruppo != -1)
	par.chiudi()
	ok("a fine scena il calcolo si raccoglie", par._gruppo == -1 and par._memoria.size() == 2, str(par._memoria.size()))
