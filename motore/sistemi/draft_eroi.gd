class_name DraftEroi
extends RefCounted
## Il draft vive nella partita. Conta le mete di entrambe le squadre, anche a cavallo dell'intervallo.

const TURNI: Array[int] = [0, 2, 4, 6]
const LV_MAX: int = 3
const CARICA: Dictionary = {
	"polpo": [2, ["handblock", "tuffo"]],
	"giraffa": [3, ["alta"]],
	"lupo": [4, ["passaggio"]],
	"tele": [5, ["lancio"]],
	"clone": [4, ["presa"]],
	"ghiaccio": [3, ["difesa", "handblock", "tuffo"]],
	"mietitore": [3, ["difesa", "handblock", "tuffo"]],
	"vento": [4, ["passaggio"]],
	"tempo": [4, ["presa"]],
}

const ABILITA: Dictionary = {
	"lupo": "Completa 4 passaggi. Scatti più rapido, salti un po’ più in alto e recuperi sui lanci lunghi.",
	"giraffa": "Prendi 3 dischi alti. La prossima presa alta è più facile.",
	"polpo": "Fai 2 handblock o tuffi riusciti, anche uno per tipo. Migliori il prossimo handblock o tuffo.",
	"tele": "Fai 5 lanci. Il disco vola più piano e puoi guidarlo col dito.",
	"clone": "Completa 4 ricezioni. Crei una copia che confonde la difesa.",
	"ghiaccio": "Fai 3 difese. Rallenti chi ti è vicino con un’onda di gelo.",
	"mietitore": "Fai 3 difese. Il Marchio toglie 15 punti di stamina alla squadra avversaria.",
	"vento": "Completa 4 passaggi. Il vento aiuta i lanci della tua squadra.",
	"tempo": "Completa 4 ricezioni. Il Rallentatore blocca un avversario a caso per 2,5 secondi.",
}


static func inizializza(g: StatoPartita) -> void:
	g.draft_eroi = {"turno": -1, "offerte": [], "livello": 1, "squadre": [{}, {}], "carica": [{}, {}]}


static func prossimo(s: MatchSim) -> void:
	var g: StatoPartita = s.g
	var d: Dictionary = g.draft_eroi
	if d.is_empty():
		return
	var turno: int = TURNI.find(int(g.score[0] + g.score[1]))
	if turno < 0 or turno <= int(d["turno"]):
		applica(s)
		return
	d["turno"] = turno
	d["livello"] = maxi(1, turno)
	var pool: Array = Superpoteri.HERO_K.filter(func(k: String) -> bool:
		return not (d["squadre"][0].has(k) and d["squadre"][1].has(k)))
	var liberi: Array = pool.filter(func(k: String) -> bool:
		return not d["squadre"][0].has(k) and not d["squadre"][1].has(k))
	var offerte: Array = []
	while offerte.size() < (5 if turno == 0 else 4) and not pool.is_empty():
		var fonte: Array = liberi if not liberi.is_empty() else pool
		var id: String = fonte.pop_at(int(s.rng.prossimo() * fonte.size()))
		pool.erase(id)
		offerte.append(id)
	d["offerte"] = offerte
	if turno % 2 == 1:
		_scegli_ia(s)
	g.mode = "draft"
	if g.auto or opzioni(g, 0).is_empty():
		var disponibili: Array = opzioni(g, 0)
		scegli(s, str(disponibili[0]) if not disponibili.is_empty() else "")


static func opzioni(g: StatoPartita, squadra: int) -> Array:
	var d: Dictionary = g.draft_eroi
	var propri: Dictionary = d["squadre"][squadra]
	var out: Array = (d["offerte"] as Array).filter(func(k: String) -> bool: return not propri.has(k))
	if d["turno"] in [1, 2]:
		for k in propri:
			if int(propri[k]) < LV_MAX:
				out.append("+" + k)
	return out


static func livello_scelta(g: StatoPartita, squadra: int, id: String) -> int:
	var d: Dictionary = g.draft_eroi
	if id.begins_with("+"):
		var livello_attuale: int = int(d["squadre"][squadra].get(id.substr(1), 0))
		return mini(LV_MAX, maxi(livello_attuale + 1, int(d["livello"]) + 1))
	return int(d["livello"])


static func _prendi(g: StatoPartita, squadra: int, id: String) -> void:
	var d: Dictionary = g.draft_eroi
	var propri: Dictionary = d["squadre"][squadra]
	propri[id.trim_prefix("+")] = livello_scelta(g, squadra, id)
	if not id.begins_with("+"):
		d["offerte"].erase(id)


static func _scegli_ia(s: MatchSim) -> void:
	var candidati: Array = opzioni(s.g, 1)
	if not candidati.is_empty():
		_prendi(s.g, 1, str(candidati[int(s.rng.prossimo() * candidati.size())]))


static func scegli(s: MatchSim, id: String) -> bool:
	var g: StatoPartita = s.g
	if g.mode != "draft" or g.draft_eroi.is_empty():
		return false
	var disponibili: Array = opzioni(g, 0)
	if disponibili.has(id):
		_prendi(g, 0, id)
	elif not disponibili.is_empty():
		return false
	if int(g.draft_eroi["turno"]) % 2 == 0:
		_scegli_ia(s)
	applica(s)
	g.draft_eroi["offerte"] = []
	g.mode = "ready"
	return true


static func applica(s: MatchSim) -> void:
	for squadra in [0, 1]:
		var proprio: Dictionary = s.g.draft_eroi["squadre"][squadra]
		s.eroi.hero_assign(s.t[squadra], proprio.keys())
		s.g.hk[squadra] = proprio.keys()
		for q in s.t[squadra]:
			q.hlv = int(proprio.get(q.hero, 0))


static func azione(g: StatoPartita, p: GiocatoreSim, evento: String) -> void:
	if g.draft_eroi.is_empty() or p == null or not CARICA.has(p.hero) or Js.vero(p.fake):
		return
	var regola: Array = CARICA[p.hero]
	if not regola[1].has(evento):
		return
	var conti: Dictionary = g.draft_eroi["carica"][p.t]
	conti[p.hero] = mini(int(regola[0]), int(conti.get(p.hero, 0)) + 1)


static func carica(g: StatoPartita, squadra: int, k: String) -> float:
	var conti: Dictionary = g.draft_eroi["carica"][squadra]
	return float(conti.get(k, 0)) / float(CARICA[k][0])
