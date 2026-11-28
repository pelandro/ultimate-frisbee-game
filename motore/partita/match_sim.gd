class_name MatchSim
extends RefCounted
## Una partita in corso: lo stato (G), le due squadre in campo (T), la rosa della sessione (SQ), la rosa avversaria (OPP), il generatore del caso e i ganci.
## Tutto cio' che nella PWA era una variabile globale vive qui: niente stato condiviso tra partite. I sistemi (movimento, IA, lanci...) sono classi
## con un riferimento a questa e nascono man mano che si porta il motore (docs/ARCHITETTURA.md).

var g: StatoPartita = StatoPartita.new()   # G
var t: Array = [[], []]                    # T: t[0] la tua squadra (stessi oggetti di sq), t[1] l'avversaria
var sq: Array = []                         # SQ: la rosa della sessione (tutti i giocatori, anche in panchina)
var opp: Dictionary = {"list": [], "ln": null}   # OPP: voci della rosa avversaria (list) e le sue due linee (ln)
var rng: Rng = Rng.new(0)                  # il caso della simulazione: mai randf()
var ganci: GanciPartita = GanciPartita.new()
