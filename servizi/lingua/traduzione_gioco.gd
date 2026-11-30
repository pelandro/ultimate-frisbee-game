class_name TraduzioneGioco
extends Translation
## Il traduttore del gioco visto da Godot: le etichette e i pulsanti chiedono la loro scritta al TranslationServer, che passa da qui (testo intero o modello, come nella PWA).


func _get_message(sorgente: StringName, _contesto: StringName) -> StringName:
	var s: String = str(sorgente)
	# piu' paragrafi in una scritta (nella PWA sono nodi separati): prima riga per riga, cosi' un modello generico non si mangia gli a capo
	if s.contains("\n") and not Traduttore.esatto(s):
		var v: String = "\n".join(Array(s.split("\n")).map(func(r: String) -> String: return Traduttore.tr_testo(r)))
		if v != s:
			return StringName(v)
	return StringName(Traduttore.tr_testo(s))
