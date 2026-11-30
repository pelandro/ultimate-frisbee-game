class_name ConferenzaStampa
extends RefCounted
## La conferenza stampa dopo una partita di carriera che ha un po' di storia: una domanda e tre risposte, che sono sempre tre tipi di scelta (squadra, tifosi, giocatore).
## Niente caso: la stessa risposta ha sempre lo stesso effetto. PWA: 50-schermate/10-conferenza-stampa.js.


## PWA: pressCtxOf(win,su,so,opp) (10-conferenza-stampa.js). Il contesto della partita appena finita, da prendere subito dopo il risultato.
static func contesto(sv: StatoCarriera, win: bool, su: int, so: int, opp: String) -> Dictionary:
	var mia: float = Forza.squad_power(sv)
	var loro: float = Forza.team_pow(sv, opp)
	var diff: int = absi(su - so)
	var calendario: Variant = sv.d.get("sched")
	var po: Variant = sv.d.get("po")
	return {"win": win, "su": su, "so": so, "opp": opp, "diff": diff, "derby": opp == str(sv.d.get("riv", "")), "upset": win and loro - mia >= 5.0, "heavy": diff >= 4, "close": diff <= 2,
		"last": calendario is Array and sv.round >= (calendario as Array).size(), "big": po is Dictionary and Js.vero(po.get("wasFinal")), "seed": sv.int0("played")}


## PWA: pressWorthy(c). Le partite con una storia, e ogni tanto una qualunque (ogni giornata e' deterministica).
static func merita(c: Dictionary) -> bool:
	return c["derby"] or c["upset"] or c["heavy"] or c["big"] or c["last"] or (int(c["seed"]) * 37 + 11) % 100 < 40


## PWA: pressStar(). Il migliore in campo della partita appena giocata (mete e assist pesano piu' delle difese); null se non ha giocato nessuno.
static func migliore(sv: StatoCarriera) -> Variant:
	var best: Variant = null
	var voto: float = -1.0
	for p in sv.squad:
		var conta: Variant = p.get("m")
		var in_campo: bool = conta is Dictionary and float(conta.get("pts", 0)) > 0.0
		var m: Variant = p.get("lm")
		if not (m is Dictionary):
			m = {"g": int(conta.get("g", 0)), "a": int(conta.get("a", 0)), "b": int(conta.get("dif", 0))} if in_campo else null
		if m == null:
			continue
		var v: float = float(m["g"]) * 3.0 + float(m["a"]) * 3.0 + float(m["b"]) * 2.0 + (0.1 if in_campo else 0.0)
		if v > voto:
			voto = v
			best = p
	return best


static func _domanda_testo(c: Dictionary) -> String:
	var w: bool = c["win"]
	var punteggio: String = "%d–%d" % [int(c["su"]), int(c["so"])]
	if c["derby"]:
		return "Derby vinto contro %s: che cosa dice ai tifosi?" % c["opp"] if w else "Un derby perso fa male: come reagisce lo spogliatoio?"
	if c["big"]:
		return "Vittoria in una partita decisiva: la squadra è pronta per il salto?" if w else "Sconfitta in una partita decisiva: è finita qui?"
	if c["upset"]:
		return "Avete battuto una squadra più forte sulla carta: sorpresi?"
	if w and c["heavy"]:
		return "Una vittoria larga, %s: possiamo parlare di dominio?" % punteggio
	if w and c["close"]:
		return "Partita punto a punto, %s: che cosa ha fatto la differenza?" % punteggio
	if w:
		return "Un’altra vittoria: qual è il segreto di questo gruppo?"
	if c["close"]:
		var scarto: int = int(c["so"]) - int(c["su"])
		return "Solo %d %s di scarto: ha dei rimpianti?" % [scarto, "punto" if scarto == 1 else "punti"]
	if c["heavy"]:
		return "Una sconfitta pesante, %s: che cosa non ha funzionato?" % punteggio
	return "Una sconfitta: che cosa porta a casa da questa partita?"


## PWA: pressFor(c). La domanda e le tre risposte: {q, opts:[{k, tag, t, fx:{mor, fans}, pid}]}.
static func domanda(sv: StatoCarriera, c: Dictionary) -> Dictionary:
	var star: Variant = migliore(sv)
	var nome: String = Notizie.pname(star) if star != null else "il gruppo"
	var w: bool = c["win"]
	var del_giocatore: String = "Voglio ringraziare chi è sceso in campo."
	if star != null:
		del_giocatore = nome + (" è stato decisivo." if w else " ha dato tutto, non ha colpe.")
	return {"q": _domanda_testo(c), "opts": [
		{"k": "sq", "tag": "Squadra", "t": "Il merito è di tutto il gruppo." if w else "Abbiamo sbagliato insieme, ripartiamo da qui.", "fx": {"mor": 2 if w else 1, "fans": 0}, "pid": null},
		{"k": "ti", "tag": "Tifosi", "t": "Siamo i più forti: i tifosi possono sognare." if w else "Ai tifosi prometto una reazione: il carattere non ci manca.", "fx": {"mor": -1, "fans": 3 if w else 1.5}, "pid": null},
		{"k": "gi", "tag": "Giocatore", "t": del_giocatore, "fx": {"mor": 1, "fans": 0}, "pid": star["full"] if star != null else null},
	]}


## PWA: pressApply(o). Applica una risposta; ritorna il testo dell'effetto («Morale +2 · Tifosi +3»).
static func applica(sv: StatoCarriera, o: Dictionary) -> String:
	var out: PackedStringArray = []
	var mor: int = int(o["fx"]["mor"])
	if mor != 0:
		sv.mor = clampf(sv.mor + mor, 0.0, 100.0)
		out.append("Morale %s%d" % ["+" if mor > 0 else "−", absi(mor)])
	var tifosi: float = float(o["fx"]["fans"])
	if tifosi != 0.0:
		sv.d["fans"] = clampf(Tifosi.fans_of(sv) + tifosi, 0.0, 100.0)
		out.append("Tifosi +" + Js.stringa(Js.arrotonda(tifosi * 10.0) / 10.0).replace(".", ","))
	var i: int = RosaLinee.by_full(sv, str(o["pid"])) if o.get("pid") != null else -1
	if i >= 0:
		var p: Dictionary = sv.squad[i]
		if int(p.get("mood", 0)) > 0:
			p["mood"] = int(p["mood"]) - 1
			out.append("%s si sente meglio" % Notizie.pname(p))
		elif int(p.get("idle", 0)) > 0:
			p["idle"] = 0
			out.append("%s si sente valorizzat%s" % [Notizie.pname(p), Notizie.oa(p)])
		else:
			out.append("%s apprezza" % Notizie.pname(p))
	return " · ".join(out)
