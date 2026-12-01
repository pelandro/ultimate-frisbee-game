class_name Timeout
extends SistemaSim
## Timeout: una pausa a partita (TMO_N), chiamata da chi ha il disco. Lo stall riparte da zero, la tua squadra in campo recupera un poco di energia (TMO_REST)
## e si puo' cambiare lo schema d'attacco prima di ripartire. g.tmo[squadra] = timeout gia' usati (si azzera in newGame). PWA: 18-timeout.js.

const TMO_N: int = 1
const TMO_REST: float = 14.0


## PWA: tmoLeft(t). Timeout che restano alla squadra.
func tmo_left(team: int) -> int:
	return TMO_N - (int(g.tmo[team]) if g.tmo.size() > team else 0)


## PWA: canTimeout(t). Si chiama solo con il disco in mano, fuori dal volo e dal pull.
func can_timeout(team: int) -> bool:
	return g.in_match and g.drill == null and g.mode == "play" and g.flight == null and g.walk == null and g.pull == null and g.holder != null and g.holder.t == team and tmo_left(team) > 0


## PWA: callTimeout(t).
func call_timeout(team: int) -> bool:
	if not can_timeout(team):
		return false
	if g.tmo.is_empty():
		g.tmo = [0, 0]
	g.tmo[team] += 1
	g.stall_t = 0.0
	g.hold_t = 0.0
	for p in t[team]:
		p.st = minf(100.0, p.st + TMO_REST)
	for p in t[team]:
		p.cmd = null
		if p != g.holder:
			p.cs = "set"
			p.cut_t = s.rng.intervallo(0.6, 1.4)   # si torna in formazione: nessuno resta a meta' di un taglio
	s.ganci.emetti("sfx", ["whistle"])
	return true


## PWA: timeoutRescheme(). Dopo un cambio di schema in timeout: la formazione riparte dal nuovo schema (senza contare un possesso in piu' nel riepilogo).
func timeout_rescheme() -> void:
	if g.holder != null and g.holder.t == 0:
		if g.pb.size() < 2:
			g.pb = [null, null]
		s.playbook.start_play(0, g.sch["att"])


## PWA: situationLabel(h,n). L'etichetta della situazione sopra il portatore: testo e colore, oppure null. n = conteggio dello stall (1..10) se sei marcato.
func situation_label(h: Variant, n: float) -> Variant:
	if h == null or g.mode != "play":
		return null
	if n >= 9.0:
		return {"txt": "ULTIMO LANCIO", "hot": true}
	if n >= 6.0:
		return {"txt": "STALL %d" % int(n), "hot": n >= 8.0}
	return null
