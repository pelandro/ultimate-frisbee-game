class_name SchermataGuidaSquadra
extends GuscioSchermata
## La pagina «Morale e affiatamento», con il tasto «?» sotto la barra dell'affiatamento: spiega in ordine come funzionano morale, affiatamento, difficolta', litigi e partita
## (scelte dell'app, docs/DIFFERENZE-NOTE.md). Ogni numero qui scritto e' quello del codice (Litigi, Forza, MoralePartita): se cambiano, si cambia anche qui e nelle traduzioni.

const SEZIONI: Array = [
	["Morale", [
		"Sale con le vittorie (+6), la conferenza stampa e le scelte giuste negli eventi; scende con le sconfitte (−5) e con le scelte sbagliate.",
		"Alto (da 70 in su): ci si allena di più (fino a +15% di punti), arrivano meno richieste di aumento (nessuna da 85) e possono capitare imprevisti positivi.",
		"Basso: la squadra rende meno in campo e i giocatori accampano più scuse (vignette: serata tecno, judo, baskettino, testa tra le nuvole, vacanza). Sotto 40 può anche capitare che chi si allena da solo salti la seduta e mandi una foto finta: la società lo multa e il morale scende ancora.",
	]],
	["Affiatamento", [
		"Sale con l’allenamento di squadra «Tattica» (+3, una volta a partita: gli allenamenti individuali non contano), con alcuni eventi positivi (da +2 a +3) e un poco a ogni partita (+0,5).",
		"Scende a ogni acquisto (da −2 a −4, meno se il nuovo è adatto al ruolo) e a ogni giocatore che parte (−2 o −3).",
		"A fine stagione torna un po’ verso 50.",
		"In partita pesa sulla forma, insieme al morale: alto aiuta anche a uscire prima dalle serie negative di lancio.",
	]],
	["Difficoltà", [
		"Più alta è la difficoltà, più è facile perdere affiatamento e più è difficile guadagnarlo.",
		"Facile: guadagni ×1,0 · perdite ×1,0",
		"Medio: guadagni ×0,9 · perdite ×1,15",
		"Difficile: guadagni ×0,8 · perdite ×1,3",
		"Estrema: guadagni ×0,7 · perdite ×1,5",
	]],
	["Litigi", [
		"Sotto 50 di affiatamento, dopo una partita due giocatori possono litigare: più è basso, più è probabile, grave e costoso.",
		"Sotto 50 (lieve): pena piccola in campo. Fanno pace da soli se l’affiatamento sale di 4 (di 6 da Difficile) o torna a 50; altrimenti il club interviene dopo 3 partite.",
		"Sotto 40 (medio): pena media. Stessa regola, ma l’intervento del club costa di più.",
		"Sotto 30 (serio): pena alta. Non si risolve da solo: il club interviene alla seconda partita e costa ancora di più.",
		"Sotto 20 (gravissimo): pena altissima. Alla partita dopo il club cede uno dei due, quello con l’Overall più basso, a metà del suo valore.",
		"Quando interviene il club l’affiatamento risale (da +8 a +12). Una partita prima ricevi un avviso.",
	]],
	["In partita", [
		"Il morale cambia anche durante la partita: ogni punto lo sposta e un break pesa il doppio. Con la difficoltà alta sale con più fatica e scende più in fretta.",
		"Dopo un break subito, con il morale alto la squadra reagisce; con il morale basso si scoraggia.",
		"Serie negativa di lancio: per uscirne servono 4 passaggi di fila (3 con affiatamento da 70, 2 da 85).",
	]],
]


func _ready() -> void:
	var testi: VBoxContainer = costruisci_finestra("Morale e affiatamento", "res://app/schermate/carriera_home.tscn")
	var introduzione: Label = TemaPixel.etichetta("Come funzionano nella carriera.", 17, TemaPixel.MUTE)
	testi.add_child(introduzione)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 3)
	scorri.add_child(colonna)
	for sezione: Array in SEZIONI:
		colonna.add_child(_titolo_sezione(str(sezione[0])))
		for riga: String in sezione[1]:
			var rientro: MarginContainer = MarginContainer.new()
			rientro.add_theme_constant_override("margin_left", 14)
			var l: Label = TemaPixel.etichetta("• " + riga, 17, Color("#c4d0e2"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rientro.add_child(l)
			colonna.add_child(rientro)
		var spazio: Control = Control.new()
		spazio.custom_minimum_size = Vector2(0, 8)
		colonna.add_child(spazio)


## Il titolo di una sezione: una fascia scura con la barra dorata a sinistra, cosi' si distingue dal testo sotto.
func _titolo_sezione(testo: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var stile: StyleBoxFlat = StyleBoxFlat.new()
	stile.bg_color = Color("#1a2640")
	stile.border_color = TemaPixel.ACCENT
	stile.border_width_left = 6
	stile.content_margin_left = 12
	stile.content_margin_right = 10
	stile.content_margin_top = 3
	stile.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", stile)
	var l: Label = TemaPixel.etichetta(testo, 25, TemaPixel.ACCENT, true)
	p.add_child(l)
	return p
