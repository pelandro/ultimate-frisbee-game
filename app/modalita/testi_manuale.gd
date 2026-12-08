class_name TestiManuale
extends RefCounted
## I testi per imparare il gioco (dati/json/manuale.json, esportati dalla PWA): tutorial a capitoli, passi dei Primi passi e Guida a schede.
## Qui stanno anche le lezioni gia' lette (PWA: chiave «ultimate-tutorial», sul dispositivo e non nel salvataggio: valgono per tutte le carriere)
## e la conversione del poco HTML dei testi nel BBCode di Godot. PWA: 50-schermate/20-tutorial-contenuti.js e 21-tutorial.js.

const PERCORSO: String = "user://tutorial.json"
const SALVATAGGIO_V: int = 1

static var percorso: String = PERCORSO
## Lezioni lette: {idLezione: true}.
static var lette: Dictionary = {}


## Paragrafi dell'app che non sono piu' quelli della PWA (docs/DIFFERENZE-NOTE.md): il testo vecchio e quello nuovo. Le traduzioni dei nuovi stanno in dati/lingue/app.json («ricchi»).
const PARAGRAFI_NUOVI: Dictionary = {
	"Dal menu iniziale scegli: <b>Carriera</b> (più stagioni: si apre con i tre slot), <b>Partita veloce</b>, <b>Torneo</b> e <b>Ultimate Team</b> (carte). Guida, Guida passo passo, Audio e Impostazioni stanno in «Altro», in alto a destra.":
		"Dal menu iniziale scegli: <b>Carriera</b> (più stagioni: si apre con i tre slot), <b>Partita veloce</b>, <b>Torneo</b> e <b>Ultimate Team</b> (carte). Guida e Impostazioni stanno in «Altro», in alto a destra: la Guida passo passo si apre dalla Guida, la musica si regola nelle Impostazioni.",
	"Il pulsante «Questa settimana» apre l’elenco di ciò che serve adesso (il numero dice quante cose ci sono): ogni riga porta alla schermata giusta. «Consiglio» apre un suggerimento; «Un altro» passa al seguente.":
		"In «Questa settimana» leggi notizie e avvisi e rispondi alle decisioni. Tocca un’attività per aprire la relativa schermata. «Consiglio» apre un suggerimento.",
	"<b>Posta</b>: solo ciò che chiede un’azione. «Da decidere» (offerte, ritiri, cessioni, panchine e scambi) e «Avvisi» (infortuni, addii, conti, stanchezza): una riga ciascuno con il suo pulsante, il testo intero al tocco; gli avvisi letti passano nell’Archivio dopo la partita. Crescite, rientri, traguardi e mercato sono nella scheda <b>Notizie</b>, riassunti in «Questa settimana»; non accendono la campanella.":
		"In <b>Questa settimana</b> trovi attività, decisioni, notizie e avvisi. Puoi rispondere direttamente. Se lasci che un giocatore si ritiri, chiudi la decisione. Usa «Mostra l’archivio» per rileggere le notizie precedenti.",
	"La <b>Posta</b> tiene solo ciò che chiede un’azione: <b>Da decidere</b> e <b>Avvisi</b>, una riga ciascuno con il suo pulsante. Le decisioni si aprono da sole. Crescite, rientri e mercato stanno nella scheda <b>Notizie</b>.":
		"Leggi avvisi, rientri e novità di mercato in <b>Questa settimana</b>. Rispondi alle decisioni nella stessa finestra. Per un ritiro puoi proporre un’altra stagione o lasciare che il giocatore si ritiri.",
	"Con 8 passaggi riusciti di fila lanci meglio fino al primo errore. Dopo 2 lanci sbagliati di fila lanci peggio finché completi 2 passaggi di fila. Tre difese, tre tuffi o tre prese in salto migliorano Difesa, Tuffo e Salto per 5 mete, compresa quella in corso.":
		"Con 8 passaggi riusciti di fila lanci meglio fino al primo errore. Dopo 2 lanci sbagliati di fila lanci peggio finché completi 4 passaggi di fila (con l’affiatamento alto ne bastano 3, o 2). Tre difese, tre tuffi o tre prese in salto migliorano Difesa, Tuffo e Salto per 5 mete, compresa quella in corso.",
	"<b>Serie atletica</b>. Tre difese, tre tuffi o tre prese in salto accendono la scia arancione. Ogni tipo conta a sé. Difesa, Tuffo e Salto migliorano per cinque mete, compresa quella in corso.":
		"<b>Serie atletica</b>. Tre difese, tre tuffi o tre prese in salto accendono le lineette arancioni che si muovono dietro chi corre. Ogni tipo conta a sé. Difesa, Tuffo e Salto migliorano per cinque mete, compresa quella in corso.",
	"Le <b>Impostazioni</b> (menu iniziale, in «Altro», e pausa) hanno quattro schede: Partita, Comandi, Schermo e audio, Avanzate.":
		"Le <b>Impostazioni</b> (menu iniziale, in «Altro», e pausa) hanno quattro schede: Partita, Comandi, Schermo e audio, Generali. Aperte dal Menu della carriera hanno in testa anche la scheda Carriera.",
	"<b>Colonna a sinistra</b>: Partita, Squadra, Allena, Mercato, Lega, Società. <b>Menu</b>: Guida, Tutorial, Opzioni (difficoltà, durata, salvataggi) e Menu principale.":
		"<b>Colonna a sinistra</b>: Partita, Squadra, Allena, Mercato, Lega, Società. <b>Menu</b>: Guida, Impostazioni (con la scheda Carriera: difficoltà, durata, salvataggi) e Menu principale.",
	"<b>Impostazioni</b>: quattro schede. In carriera le Opzioni (dal Menu) riguardano solo la carriera: durata, salvataggi, nuova carriera. La difficoltà della carriera si sceglie all’inizio, dopo la squadra, e poi non si cambia più.":
		"<b>Impostazioni</b>: quattro schede. Aperte dal Menu della carriera ce n’è una in più, <i>Carriera</i>: difficoltà, durata delle partite, salvataggi e nuova carriera. La difficoltà si sceglie all’inizio, dopo la squadra, e si può cambiare quando vuoi: vale dalla prossima partita. I riconoscimenti di una stagione valgono per la difficoltà più bassa giocata in quella stagione.",
	"<i>Partita</i>: lingua (Italiano, English, Français o Deutsch), difesa, meteo, salti e tuffi, suggerimenti.":
		"<i>Partita</i>: difesa, meteo, salti e tuffi.",
	"<i>Avanzate</i>: diagnostica.":
		"<i>Generali</i>: lingua (Italiano, English, Français o Deutsch), suggerimenti e statistiche anonime.",
	"Puoi passare a «Difesa: manuale» o «Difesa: saltata» da Impostazioni, Opzioni o Pausa.":
		"Puoi passare a «Difesa: manuale» o «Difesa: saltata» da Impostazioni o dalla Pausa.",
	"<b>Durata e intervallo</b>: Arcade (7 mete), Competitiva (11) o Lunga (15), a scelta nelle Opzioni della carriera, nella partita veloce e nel torneo; in Ultimate Team sempre 7. L’esperienza di una partita è la stessa qualunque sia la durata. Alla 4ª meta (la 6ª su 11, l’8ª su 15) c’è l’<b>intervallo</b>: si recupera pochissima energia e chi aveva iniziato in difesa riprende in attacco.":
		"<b>Durata e intervallo</b>: Arcade (7 mete), Competitiva (11) o Lunga (15), a scelta in Impostazioni › Carriera, nella partita veloce e nel torneo; in Ultimate Team sempre 7. L’esperienza di una partita è la stessa qualunque sia la durata. Alla 4ª meta (la 6ª su 11, l’8ª su 15) c’è l’<b>intervallo</b>: si recupera pochissima energia e chi aveva iniziato in difesa riprende in attacco.",
	"In alto: stemma, <span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>, Posta, volto dell’allenatore e Menu (Guida, Tutorial, Opzioni, Menu principale).":
		"In alto: stemma, <span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>, Posta, volto dell’allenatore e Menu (Guida, Impostazioni, Menu principale).",
	"<b>Statistiche anonime</b>: il gioco manda solo conteggi (quante partite, in che modalità, con quale difesa), senza nome né dati personali. Si spengono da Impostazioni › Avanzate.":
		"<b>Statistiche anonime</b>: il gioco manda solo conteggi (quante partite, in che modalità, con quale difesa), senza nome né dati personali. Si spengono da Impostazioni › Generali.",
	"<b>Diagnostica</b> (Impostazioni › Avanzate): fa giocare al gioco partite computer contro computer e controlla che tutto resti nei valori attesi. Serve a chi sviluppa il gioco: la tua carriera non viene toccata.":
		"<b>Diagnostica</b>: fa giocare al gioco partite computer contro computer e controlla che tutto resti nei valori attesi. Serve a chi sviluppa il gioco, per questo è nascosta: si apre toccando 7 volte la versione in Impostazioni › Generali. La tua carriera non viene toccata.",
}
static var _corretta: bool = false


## La tabella dei testi, con i paragrafi dell'app al posto di quelli vecchi della PWA (una volta sola).
static func _tabella() -> Dictionary:
	var t: Dictionary = Dati.tabella("manuale")
	if not _corretta:
		_corretta = true
		_sostituisci(t["tutorial"])
		_sostituisci(t["guida"])
		_sostituisci(t["passi"])
		for passo in t["passi"]:
			match str(passo["id"]):
				"iso", "def":
					passo.erase("a")
				"alto":
					passo["a"] = "Completa un passaggio con un lancio alto."
				"stall":
					passo["a"] = "Passa prima che il conteggio arrivi a 10."
				"throw":
					passo["x"] = "Trascina all’indietro come con una fionda e rilascia per lanciare. Il cerchio mostra la zona in cui può cadere il disco."
	return t


static func _sostituisci(nodo: Variant) -> void:
	if nodo is Array:
		for i in (nodo as Array).size():
			if nodo[i] is String and PARAGRAFI_NUOVI.has(nodo[i]):
				nodo[i] = PARAGRAFI_NUOVI[nodo[i]]
			else:
				_sostituisci(nodo[i])
	elif nodo is Dictionary:
		for k in nodo:
			if nodo[k] is String and PARAGRAFI_NUOVI.has(nodo[k]):
				nodo[k] = PARAGRAFI_NUOVI[nodo[k]]
			else:
				_sostituisci(nodo[k])


static func capitoli() -> Array:
	return _tabella()["tutorial"]


static func schede_guida() -> Array:
	return _tabella()["guida"]


static func passi() -> Array:
	return _tabella()["passi"]


## PWA: tutLessons(). Tutte le lezioni in ordine: [{c: capitolo, l: lezione}].
static func lezioni() -> Array:
	var out: Array = []
	for c in capitoli():
		for l in c["les"]:
			out.append({"c": c, "l": l})
	return out


## PWA: tutRead(c).
static func lette_nel(c: Dictionary) -> int:
	var n: int = 0
	for l in c["les"]:
		if lette.has(l["id"]):
			n += 1
	return n


static func carica() -> void:
	lette = {}
	var letto: Dictionary = Salvataggi.leggi("tutorial", percorso, SALVATAGGIO_V)
	if letto["ok"] and letto["contenuto"] is Dictionary and letto["contenuto"].get("lette") is Array:
		for id in letto["contenuto"]["lette"]:
			lette[str(id)] = true


static func segna(id: String) -> void:
	if not lette.has(id):
		lette[id] = true
		_salva()


static func azzera() -> void:
	lette = {}
	_salva()


static func _salva() -> void:
	Salvataggi.scrivi("tutorial", percorso, {"lette": lette.keys()}, SALVATAGGIO_V)


## Il poco HTML dei testi (<b>, <i>, <span>, la moneta) in BBCode. Il font a pixel non ha grassetto ne' corsivo: si distinguono col colore.
static func bbcode(html: String) -> String:
	var t: String = html.replace("[", "[lb]")
	t = t.replace("<span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>", TraduzioneGioco.MONETA)
	t = t.replace("<b>", "[b]").replace("</b>", "[/b]")
	t = t.replace("<i>", "[i]").replace("</i>", "[/i]")
	return t


# La forma dei glifi è la stessa per tutte le etichette della Guida e del Tutorial.
static var _grassetto: FontVariation
static var _corsivo: FontVariation


## Un testo lungo, che va a capo e lascia scorrere il dito sulla lista che lo contiene.
static func testo_ricco(html: String, dimensione: int = 18, colore: Color = TemaPixel.INK, prefisso: String = "") -> RichTextLabel:
	var r: RichTextLabel = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", TemaPixel.font(TemaPixel.FONT_TESTO))
	if _grassetto == null:
		_grassetto = FontVariation.new()
		_grassetto.base_font = TemaPixel.font(TemaPixel.FONT_TESTO)
		_grassetto.variation_embolden = 0.7
		_corsivo = FontVariation.new()
		_corsivo.base_font = _grassetto.base_font
		_corsivo.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	r.add_theme_font_override("bold_font", _grassetto)
	r.add_theme_font_override("italics_font", _corsivo)
	for tipo in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(tipo, dimensione)
	r.add_theme_color_override("default_color", colore)
	var tradotto: String = ServizioLingua.ricco(html)
	if tradotto == "" and prefisso != "":   # col pallino davanti la scritta non sarebbe piu' quella del dizionario: si traduce prima
		tradotto = Traduttore.tr_testo(html)
	if tradotto == "":
		r.text = bbcode(html)
	else:   # il paragrafo intero e' gia' nella lingua scelta, grassetti compresi: Godot non lo deve ritradurre
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		r.text = prefisso + bbcode(TraduzioneGioco.moneta(tradotto))
	return r
