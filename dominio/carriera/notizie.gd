class_name Notizie
extends RefCounted
## Notizie e avvisi della carriera. PWA: news (30-carriera/04-rosa-linee.js), alertAdd, pname, oa, FEM_N (30-carriera/09-vita-giocatori.js).

const FEM_N: Array[String] = ["Beatrice", "Camilla", "Chiara", "Claudia", "Elisa", "Emma", "Francesca", "Giorgia", "Ilaria", "Laura", "Marta", "Martina", "Paola", "Sara", "Valentina", "Vittoria", "Alice", "Giada"]


## PWA: news(txt). In cima alle notizie del club, al massimo 40.
static func news(sv: StatoCarriera, txt: String) -> void:
	var lista: Array = sv.d.get("news", [])
	lista.push_front({"s": sv.season, "r": sv.round + 1, "txt": txt})
	if lista.size() > 40:
		lista.resize(40)
	sv.d["news"] = lista


## PWA: pname(p).
static func pname(p: Dictionary) -> String:
	for k in ["label", "name", "n"]:
		var v: Variant = p.get(k)
		if v != null and v != "":
			return str(v)
	return str(p.get("n", ""))


## PWA: oa(p). «o» o «a» per la concordanza («infortunato» / «infortunata»).
static func oa(p: Dictionary) -> String:
	var nome: Variant = p.get("name") if p.get("name") else p.get("n")
	return "a" if (p.get("f") == true or FEM_N.has(str(nome))) else "o"


## PWA: alertAdd(k,txt,o). o: {full, act, data, seen, imp, quiet}.
static func alert_add(sv: StatoCarriera, k: String, txt: String, o: Dictionary = {}) -> void:
	var lista: Array = sv.d.get("alerts", [])
	var n: int = sv.int0("alN") + 1
	sv.d["alN"] = n
	var a: Dictionary = {"id": n, "s": sv.season, "r": sv.round + 1, "k": k, "txt": txt, "full": o.get("full", ""), "act": o.get("act", ""), "data": o.get("data"), "seen": 1 if o.get("seen", false) else 0, "done": 0}
	if o.get("imp", false):
		a["imp"] = 1
	lista.push_front(a)
	if lista.size() > 60:
		lista.resize(60)
	sv.d["alerts"] = lista
	if not o.get("quiet", false) and not o.get("full", ""):
		news(sv, txt)
