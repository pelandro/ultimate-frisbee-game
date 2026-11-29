extends Collaudo
## Parita' delle scene laterali (salto e tuffo) con la PWA (20-ui/03-stacchi.js): gli omini a pixel (Atleta) pixel per pixel, le posizioni di mano e disco.
## Riferimento: tests/riferimenti/grafica_cartelloni.json, voci «atleti» e «mani» (tools/parita/genera-grafica.js).

var _r: Dictionary = {}

const LOOKS: Array = [
	{"skin": "#f0c9a4", "hair": "#3a2616", "style": 0}, {"skin": "#c68642", "hair": "#e0b040", "style": 3, "bw": 1.1}, {"skin": "#8d5524", "hair": "#161616", "style": 2},
	{"skin": "#f0c9a4", "hair": "#8a3a1a", "style": 4, "bw": 0.9}, {"skin": "#c68642", "hair": "#3a2616", "style": 1}]
const SQUADRA: Array = [0, 1, 0, 1, 0]


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


static func _pose(d: Dictionary) -> Variant:
	if d.has("dm"):
		return Atleta.dive_mo(float(d["dm"]["v"]), float(d["dm"]["xs"]), float(d["dm"]["xc"]), float(d["dm"]["tt"]))["pose"]
	return d["p"]


class Chi:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}


func test_atleti() -> void:
	var male: Array[String] = []
	var kits: Array = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
	var at: Atleta = Atleta.new()
	var n: int = 0
	for i in _ref()["atleti"].size():
		var c: Dictionary = _ref()["atleti"][i]
		var rec: RegistratorePittore = RegistratorePittore.new()
		var who: Chi = Chi.new()
		who.t = SQUADRA[int(c["w"])]
		who.look = LOOKS[int(c["w"])]
		at.disegna(rec, kits, 300.4, 150.0, float(c["hip"]), int(c["face"]), _pose(c["d"]), float(c["rot"]), float(c["tt"]), float(c["hu"]), c.get("alpha"), c["ghost"], who)
		var righe: PackedStringArray = PackedStringArray()
		for k in rec.chiamate:
			righe.append(rec.canonica(k))
		var res: Array = [rec.chiamate.size(), RegistratorePittore.fnv(";".join(righe))]
		n += 1
		if not Riferimenti.uguali(res, c["res"]):
			male.append("caso %d (%s): %s invece di %s" % [i, str(c["d"]), str(res), str(c["res"])])
			if OS.get_environment("ATLETA_DETTAGLIO") == str(i):
				for k in rec.chiamate:
					print("DETT ", rec.canonica(k))
	ok("%d omini a pixel delle scene (pose, divise, teste, scie) uguali alla PWA" % n, male.is_empty(), "; ".join(male.slice(0, 4)))


func test_mani_e_disco() -> void:
	var male: Array[String] = []
	for c in _ref()["mani"]:
		var pose: Variant = c["pose"]
		if pose == "FLY":
			pose = Atleta.SK_FLY
		elif pose == "FLYD":
			pose = Atleta.sk_fly_d()
		var h: Dictionary = Atleta.hand_pos(float(c["x"]), float(c["gy"]), float(c["hip"]), int(c["face"]), float(c["rot"]), float(c["hu"]), pose)
		var t: Dictionary = Atleta.held_at(float(c["x"]), float(c["gy"]), float(c["hip"]), int(c["face"]), float(c["rot"]), float(c["hu"]), pose)
		var ottenuto: Array = [h["x"], h["y"], t["x"], t["y"], t["hx"], t["hy"], Atleta.dive_at(80.0, float(c["hu"]))]
		var atteso: Array = [c["h"][0], c["h"][1], c["t"][0], c["t"][1], c["t"][2], c["t"][3], c["at"]]
		for k in atteso.size():
			if absf(float(ottenuto[k]) - float(atteso[k])) > 1e-9:
				male.append("%s: %s invece di %s" % [str(c["pose"]), str(ottenuto), str(atteso)])
				break
	ok("%d posizioni di mano e disco preso uguali alla PWA" % _ref()["mani"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))
