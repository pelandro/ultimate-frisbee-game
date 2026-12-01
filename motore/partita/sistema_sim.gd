class_name SistemaSim
extends RefCounted
## Base dei sistemi del motore (movimento, schemi, IA, lanci...): ognuno riceve la partita (MatchSim) e ne legge lo stato.
## Nessun sistema ha stato proprio: tutto cio' che cambia sta in MatchSim.g (G della PWA), nei giocatori o in sim.rng.

var s: MatchSim
var g: StatoPartita
var t: Array


func _init(sim: MatchSim) -> void:
	s = sim
	g = sim.g
	t = sim.t


## Scioglie il riferimento alla partita (da chiamare a fine partita: evita il ciclo di riferimenti tra MatchSim e i suoi sistemi).
func chiudi() -> void:
	s = null


## dirOf(team) della PWA: verso in cui attacca la squadra (+1 verso destra, -1 verso sinistra).
func dir_of(team: int) -> float:
	return g.dir[team]
