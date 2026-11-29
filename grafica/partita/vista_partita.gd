class_name VistaPartita
extends Node2D
## La vista della partita dentro il buffer a pixel (SubViewport VW x VH): campo, linee dei tagli, omini, disco, effetti, barra in alto.
## PWA: render(dt) (90-avvio/01-ciclo-principale.js). Legge lo stato della partita e non lo modifica. Per ora si ridisegna tutto a ogni fotogramma;
## gli strati trattenuti del piano (sezione 3.5) arrivano con la misura C3 sul telefono, se servono.

var sim: MatchSim
var cam: CameraPartita
var p: Pittore
var campo: DisegnoCampo
var omini: DisegnoOmini
var effetti: Effetti = Effetti.new()
var look: Dictionary = {}
var _chiave_look: String = ""
## Dall'interfaccia: {mira, ang, kind, pow, tgt} (vedi DisegnoOmini.disegna_giocatori) e se la tua squadra difende.
var ingresso: Dictionary = {}
var dt_disegno: float = 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le trame del prato si ripetono (patFill)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func prepara(partita: MatchSim, camera: CameraPartita) -> void:
	sim = partita
	cam = camera
	p = Pittore.new(self)
	campo = DisegnoCampo.new(p, cam)
	omini = DisegnoOmini.new(p, cam, effetti)


## PWA: la chiave di matchLook: si ricalcola solo quando cambiano squadre, stadio o tempo.
func _aggiorna_look() -> void:
	var g: StatoPartita = sim.g
	var k: String = "%s|%s|%s|%s" % [str(g.my_name), str(g.opp_name), str(g.vn), int(g.wx)]
	if k != _chiave_look:
		_chiave_look = k
		look = Stadio.match_look(g)


func _draw() -> void:
	if sim == null:
		return
	_aggiorna_look()
	campo.disegna(sim.g, look)
	omini.disegna_giocatori(sim, dt_disegno, look, ingresso, ingresso.get("difesa", false))
	omini.disegna_disco(sim)
	effetti.update_fx(dt_disegno)
	effetti.draw_fx(p, cam, look["pal"])
	_barra()


## La barra nera in alto con il punteggio (provvisoria: l'HUD della PWA, 04-hud.js, e' fatto di elementi HTML sopra il campo e arriva con la tappa M5.4).
func _barra() -> void:
	var g: StatoPartita = sim.g
	p.px(0, 0, cam.vw, cam.bar, "#000000")
	var nb: String = str(g.my_name) if Js.vero(g.my_name) else "Blu"
	var nr: String = str(g.opp_name) if Js.vero(g.opp_name) else "Rossi"
	p.ptext("%s %d - %d %s" % [nb, int(g.score[0]), int(g.score[1]), nr], cam.vw / 2.0, 2, {"f": "t", "c": "#ffffff", "o": false})
