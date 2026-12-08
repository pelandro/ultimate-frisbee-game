class_name PrimiPassi
extends RefCounted
## I Primi passi: nella prima partita si spiegano le basi a gioco fermo e si provano i comandi veri su una copia del punto iniziale; al ritorno in
## partita contano solo le azioni giocate dopo le prove. PWA: 50-schermate/14-primi-passi.js (ppStart, ppStop, ppScenario, ppShow, ppClose, ppTick).
## I testi stanno in dati/json/manuale.json; i progressi sul dispositivo (non nella carriera), in `percorso`.

## Il riquadro va ridisegnato (passo, fase o nota cambiati, o prove finite).
signal cambiato

const PERCORSO: String = "user://primi_passi.json"
const SALVATAGGIO_V: int = 1
const DIFESE: Array = ["handblock", "defDive"]

static var percorso: String = PERCORSO
static var fatti: Array = []   # id dei passi visti
static var spento: bool = false
static var consigli: Array = []   # id dei consigli in partita gia' visti (ConsigliPartita)

var sessione: SessioneMotore
## Pulisce cio' che sta fuori dallo stato della partita (gesti, scritte sul campo, camera): lo collega l'interfaccia.
var pulisci: Callable = Callable()
var passo: Variant = null   # il passo in corso (PWA: ppCur) o null
var fase: String = ""       # "info" (spiegazione) o "play" (prova ed esito)
var nota: String = ""
var _eventi: Dictionary = {}
var _vero: Variant = null   # {campi, squadre}: la partita da rimettere a posto
var _copie: CopiaStato = null
var _t0: float = 0.0
var _taglio_da: float = -1.0
var _lancio_alto: bool = false
var _esito: String = ""
var _ritentato: bool = false


func _init(ses: SessioneMotore) -> void:
	sessione = ses


static func carica() -> void:
	fatti = []
	consigli = []
	spento = false
	var letto: Dictionary = Salvataggi.leggi("primi_passi", percorso, SALVATAGGIO_V)
	if letto["ok"] and letto["contenuto"] is Dictionary:
		var d: Dictionary = letto["contenuto"]
		if d.get("d") is Array:
			fatti = (d["d"] as Array).filter(func(x: Variant) -> bool: return x is String)
		spento = Js.vero(d.get("off"))
		if d.get("c") is Array:   # i salvataggi di prima non lo hanno: nessun consiglio visto
			consigli = (d["c"] as Array).filter(func(x: Variant) -> bool: return x is String)


static func salva() -> void:
	Salvataggi.scrivi("primi_passi", percorso, {"d": fatti, "c": consigli, "off": 1 if spento else 0}, SALVATAGGIO_V)


## PWA: ppReset(). Si rifanno da capo, consigli in partita compresi (Suggerimenti riaccesi o «partita guidata»).
static func azzera() -> void:
	fatti = []
	consigli = []
	spento = false
	salva()


## PWA: ppPending(). Resta qualcosa da fare e i suggerimenti sono accesi.
static func da_fare(suggerimenti: bool) -> bool:
	if spento or not suggerimenti:
		return false
	for s in TestiManuale.passi():
		if not fatti.has(s["id"]):
			return true
	return false


func attivo() -> bool:
	return _vero != null


## A gioco fermo, con la spiegazione davanti: la partita non riceve tocchi.
func spiega() -> bool:
	return passo != null and fase == "info"


## Il passo ha una prova da fare (altrimenti si legge soltanto).
func ha_prova() -> bool:
	return passo != null and passo.has("a")


func numero() -> int:
	var tutti: Array = TestiManuale.passi()
	for i in tutti.size():
		if passo != null and tutti[i]["id"] == passo["id"]:
			return i + 1
	return 0


func in_attesa() -> bool:
	return _esito != ""


func testo_azione() -> String:
	if spiega():
		return "Prova" if ha_prova() else "Capito"
	match _esito:
		"ok": return "Avanti"
		"errore": return "Riprova"
	return "Salta questo passo"


## PWA: tutEv(k). Gesti che non lasciano traccia nello stato (taglio e apertura degli schemi).
func evento(nome: String) -> void:
	if fase != "play" or in_attesa():
		return
	if nome == "call" and _taglio_da < 0.0:
		_taglio_da = float(sessione.sim.g.tick)
	_eventi[nome] = int(_eventi.get(nome, 0)) + 1


## PWA: ppStart(). Si mette da parte la partita vera e si lavora su una copia.
func avvia() -> void:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	_copie = CopiaStato.new()
	var campi: Dictionary = {}
	for nome in CopiaStato.campi(g):
		campi[nome] = g.get(nome)
	_vero = {"campi": campi, "squadre": [sim.t[0], sim.t[1]], "rosa": sim.sq, "avversari": sim.opp, "caso": sim.rng.stato()}
	for nome in campi:
		if nome != "opt":   # le impostazioni scelte durante le prove restano
			g.set(nome, _copie.copia(campi[nome]))
	sim.t[0] = _copie.copia(_vero["squadre"][0])
	sim.t[1] = _copie.copia(_vero["squadre"][1])
	sim.sq = _copie.copia(_vero["rosa"])
	sim.opp = _copie.copia(_vero["avversari"])
	g.score = [0, 0]
	g.tmo = [0, 0]
	g.target = maxf(2.0, g.target)
	g.hero_on = false
	g.hz = null
	g.hk = null
	mostra()


## PWA: ppStop(). La partita torna com'era prima delle prove.
func ferma() -> void:
	if _vero == null:
		return
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	_pulisci_tutto()
	for nome in _vero["campi"]:
		if nome != "opt" and nome != "tick":
			g.set(nome, _vero["campi"][nome])
	sim.t[0] = _vero["squadre"][0]
	sim.t[1] = _vero["squadre"][1]
	sim.sq = _vero["rosa"]
	sim.opp = _vero["avversari"]
	sim.rng.imposta_stato(_vero["caso"])
	_vero = null
	_copie.sciogli()
	_copie = null
	passo = null
	fase = ""
	_esito = ""
	nota = ""
	sessione.stacco.cine = null
	cambiato.emit()


## PWA: clearMatchInput() con pm, band e cam.snap.
func _pulisci_comandi() -> void:
	var g: StatoPartita = sessione.sim.g
	sessione.comandi.pm = null
	g.cdir = null
	g.tkp = null
	g.hold = false
	g.high = false


func _pulisci_tutto() -> void:
	_pulisci_comandi()
	if pulisci.is_valid():
		pulisci.call()


## PWA: ppShow(). Il prossimo passo non ancora visto, con la spiegazione; finiti tutti, si torna in partita.
func mostra() -> void:
	passo = null
	for s in TestiManuale.passi():
		if not fatti.has(s["id"]):
			passo = s
			break
	if passo == null:
		spento = true
		salva()
		ferma()
		return
	var g: StatoPartita = sessione.sim.g
	if g.mode == "cine":
		g.mode = "play"
	sessione.stacco.cine = null
	fase = "info"
	_esito = ""
	nota = ""
	g.primi = passo["id"]
	g.primi_manual = false
	g.paused = true
	_pulisci_tutto()
	_eventi = {}
	cambiato.emit()


## PWA: ppClose(all). `tutto`: «Esci dal tutorial».
func chiudi(tutto: bool) -> void:
	if passo == null:
		return
	if not fatti.has(passo["id"]):
		fatti.append(passo["id"])
	if tutto:
		spento = true
	salva()
	if tutto:
		ferma()
	else:
		mostra()


## PWA: ppAction(). Apre o salta la prova, ripete quella fallita e prosegue da quella riuscita.
func azione() -> void:
	if passo == null:
		return
	if _esito == "errore" or (spiega() and ha_prova()):
		fase = "play"
		nota = ""
		_scenario()
		cambiato.emit()
	else:
		chiudi(false)


## PWA: la funzione done di ogni passo (PP_STEPS).
func fatto() -> bool:
	if passo == null:
		return false
	var g: StatoPartita = sessione.sim.g
	match str(passo["id"]):
		"pull":
			return g.pull == null and g.mode == "play" and g.holder != null
		"throw", "stall":
			return g.st["cmp"][0] > 0
		"calls":
			return _taglio_da >= 0.0 and float(g.tick) - _taglio_da >= 1.0
		"alto":
			return _lancio_alto and g.flight == null and g.st["cmp"][0] > 0
		"catchDive", "defDive":
			return g.st["dive"][0] > 0
		"handblock":
			return g.st["hb"][0] > 0
		"score":
			return g.score[0] > 0
		"next":
			return g.tmo[0] > 0 and not g.scheme_open
		"schemi":
			return _eventi.has("schemi") and not g.scheme_open
	return false


## PWA: ppScenario(). La situazione di partenza della prova.
func _scenario() -> void:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	var id: String = passo["id"]
	var lato: int = 1 if DIFESE.has(id) else 0
	_pulisci_comandi()
	sim.prep.reset_stats()
	sim.schier.place_teams(1)
	sim.vento.set_wind(0.0, 0.0)
	sim.vento.set_wx(0.0)
	g.primi = id
	g.primi_manual = lato != 0
	g.primi_miss = false
	g.goal_wait = null
	g.dive_cool = 0.0
	g.slow_k = 1.0
	g.k = 1.0
	g.stall_k = 1.0 if id == "stall" else 0.0
	g.score = [0, 0]
	g.tmo = [0, 0]
	g.paused = false
	if id != "pull" and id != "schemi":
		_disponi(id, lato)
	_pulisci_tutto()
	_t0 = float(g.tick)
	_esito = ""
	_taglio_da = -1.0
	_lancio_alto = false
	_eventi.clear()
	_ritentato = false


func _disponi(id: String, lato: int) -> void:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	var d: float = float(g.dir[lato])
	var x: float = (Campo.FIELD_L - Campo.EZ - 6.0 if d > 0.0 else Campo.EZ + 6.0) if id == "score" else Campo.FIELD_L / 2.0
	var att: Array = sim.t[lato]
	var dif: Array = sim.t[1 - lato]
	var h: GiocatoreSim = att[0]
	for i in att.size():
		var p: GiocatoreSim = att[i]
		p.x = x + d * float((((9 if id == "score" else 5) if i > 0 else 0) + i * 2))
		p.y = Campo.MID if (i == 1 or i == 0) else clampf(Campo.MID + float(i - 4) * 5.0, 3.0, Campo.FIELD_W - 3.0)
		p.cut_t = 4.0
	for i in dif.size():
		var q: GiocatoreSim = dif[i]
		q.x = x + d * float(10 + i if id == "defDive" else 2 + i * 2)
		if id == "score":
			q.y = 5.0 if i % 2 != 0 else Campo.FIELD_W - 5.0
		else:
			q.y = clampf(Campo.MID + float(i - 4) * 5.0 + 3.0, 3.0, Campo.FIELD_W - 3.0) if i > 0 else Campo.MID + 0.6
	g.mode = "play"
	g.poss = lato
	g.puller = null
	g.holder = h
	g.hold_t = 0.0
	g.hb_att = null
	g.hb_ok = null
	g.think = 1.8 if lato != 0 else 1.0
	g.stall_t = 0.0
	g.disc["x"] = h.x
	g.disc["y"] = h.y
	g.disc["z"] = 1.0
	sim.schier.assign_marks()
	if id == "handblock":
		g.ctrl = dif[0]
		g.ctrl_h = h
		g.marker = dif[0]
	if id == "catchDive":
		_tuffo_in_presa(h, att[1])


## PWA: ppCatchDive(h,p). Un disco oltre la portata, poi il motore apre la normale scena del tuffo.
func _tuffo_in_presa(h: GiocatoreSim, p: GiocatoreSim) -> void:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	var x: float = p.x + float(g.dir[0]) * 3.3
	g.no_cine = false
	var f: Dictionary = {"team": 0, "thrower": h, "intended": p, "tx": x, "ty": p.y, "sx": h.x, "sy": h.y, "cat": "lan", "sp": {"cd": 0}, "stall": 0.0,
		"high": false, "sparo": false, "duo_l": 0.0, "err": 0.0}   # le voci che in JavaScript mancano (valgono «falso») e che il motore legge
	g.holder = null
	g.marker = null
	g.disc["x"] = x
	g.disc["y"] = p.y
	g.disc["z"] = 0.0
	for q in sim.t[0] + sim.t[1]:
		if q != p and q != h:
			q.y = 4.0 if q.slot % 2 != 0 else Campo.FIELD_W - 4.0
	var portata: Callable = func(q: GiocatoreSim) -> float: return sim.prese.reach_of(f, q)
	sim.prese.dive_chain(f, {"x": x, "y": p.y}, [p], [], portata)


## PWA: ppDiveThrow(). Per il tuffo difensivo l'avversario lancia un disco appena oltre la portata del suo ricevitore.
func _lancio_da_tuffare() -> void:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	var h: GiocatoreSim = g.holder
	var p: GiocatoreSim = sim.t[0][0]
	var d: float = float(g.dir[1])
	# Il lancio passa accanto al difensore, nella posizione raggiunta durante la prova.
	var x: float = clampf(p.x + 3.0 * d, 1.0, Campo.FIELD_L - 1.0)
	var y: float = clampf(p.y - 2.0, 1.0, Campo.FIELD_W - 1.0)
	sim.lanci.do_throw(h, x, y, null, 0)
	if g.flight == null:
		return
	g.flight.merge({"tx": x, "ty": y, "cx": 0.0, "cy": 0.0, "T": 1.1, "H": 1.4, "high": false, "intended": null}, true)
	g.ctrl = p


## PWA: ppTick(). A ogni fotogramma, prima del motore. `libero`: nessuna finestra aperta e suggerimenti accesi.
func fotogramma(libero: bool, suggerimenti: bool) -> void:
	var g: StatoPartita = sessione.sim.g
	if passo == null:
		if g.in_match and not g.auto and g.drill == null and not Js.vero(g.skip) and da_fare(suggerimenti) and g.mode == "ready" and g.paused != true and not g.scheme_open and libero:
			avvia()
		return
	if fase != "play" or in_attesa() or not libero or g.paused == true or g.scheme_open:
		return
	var id: String = passo["id"]
	if id == "alto" and g.flight != null and int(g.flight["team"]) == 0 and g.flight.get("kind") in ["scoober", "hammer"]:
		_lancio_alto = true
	if g.mode != "cine" and fatto():
		_mostra_esito(true)
		return
	if id == "defDive" and g.holder != null and g.holder.t == 1 and float(g.tick) - _t0 > 1.2 and not _ritentato:
		_lancio_da_tuffare()
		_ritentato = true
	var perso: bool = false
	if DIFESE.has(id):
		perso = int(g.poss) != 1 or (id == "defDive" and _ritentato) or (id == "handblock" and g.st["thr"][1] > 0)
	elif id == "catchDive":
		perso = true
	else:
		perso = int(g.poss) != 0 or (id == "alto" and g.st["thr"][0] > 0)
	var finito: bool = g.mode == "play" and g.flight == null and g.pull == null and (Js.vero(g.primi_miss) or perso)
	if finito and id != "pull" and id != "schemi":
		_mostra_esito(false)


func _mostra_esito(riuscito: bool) -> void:
	_esito = "ok" if riuscito else "errore"
	sessione.sim.g.paused = true
	_pulisci_comandi()
	nota = "✓ Prova riuscita!" if riuscito else "Prova da ripetere."
	if riuscito:
		sessione.sim.ganci.emetti("sfx", ["ui"])
	cambiato.emit()
