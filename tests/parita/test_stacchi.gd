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


func _giocatore(t: int, i: int, nome: String) -> GiocatoreSim:
	var q: GiocatoreSim = GiocatoreSim.new()
	q.t = t
	q.i = i
	var n: int = i + t * 3
	q.look = {"skin": ["#f0c9a4", "#c68642", "#8d5524"][n % 3], "hair": ["#3a2616", "#e0b040", "#161616", "#8a3a1a"][n % 4], "style": n % 5}
	q.name = nome
	return q


## Una scena intera (sfondo, prato, omini, disco, barra, testi): gli stessi stati della PWA, chiamata per chiamata (somme di controllo ogni 25).
func test_scene_intere() -> void:
	var male: Array[String] = []
	var paralleli: AtletiInParallelo = AtletiInParallelo.new()
	var muto: PittoreMuto = PittoreMuto.new()
	var chiamate: int = 0
	var nomi: Array = ["Cesare", "Davide", "Elio", "Fabio"]
	var tot: int = _ref()["scene"].size()
	for idx in tot:
		var c: Dictionary = _ref()["scene"][idx]
		var rec: RegistratorePittore = RegistratorePittore.new()
		var cam: CameraPartita = CameraPartita.new()
		cam.s = 4.6
		cam.cx = 100
		cam.oyi = 40
		cam.vw = 422
		cam.vh = 205
		cam.bar = 12
		var sc: Scena = Scena.new()
		sc.cam = cam
		sc.p = rec
		var g: StatoPartita = StatoPartita.new()
		g.wx = float(c["wx"])
		g.in_match = true
		g.drill = null
		g.mode = "cine"
		g.vn = c["vn"]
		sc.g = g
		sc.pal = c["pal"]
		sc.uni = Stadio.UNI_BASE
		sc.v = c["vn"]
		sc.lv = Stadio.vn_lv(sc.v)
		sc.wx = int(c["wx"])
		sc.land = str(c["land"])
		sc.tick = 0.0
		sc.fx = Effetti.new()
		var pub: Pubblico = Pubblico.new(sc)
		pub.diretto = true
		var trib: Tribune = Tribune.new(sc, pub)
		var cart: Cartelloni = Cartelloni.new(sc)
		var fx: Effetti = Effetti.new()
		fx.rng = Rng.new(900 + idx)
		var ds: DisegnoStacco = DisegnoStacco.new(rec, sc, TribuneStacco.new(sc, pub, trib, cart), cam, fx)
		ds.g = g
		ds.pal = c["pal"]
		ds.kits = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
		ds.benefit_ora = c["benefit"]
		var a: GiocatoreSim = _giocatore(0, 1, nomi[(1 + 0) % 4])
		var d: GiocatoreSim = _giocatore(1, 2, nomi[(2 + 1) % 4])
		var spec: Dictionary = {"kind": c["kind"], "a": a, "d": d, "diver": a, "att": c["att"], "run_a": c["runA"], "run_d": c["runD"], "chase": c["chase"], "timing": true}
		var out: Variant = null if (c["out"] is String and c["out"] == "none") else c["out"]
		var cine: Dictionary = {"yw": 0.09, "spec": spec, "t": float(c["t"]), "rt": float(c["rt"]), "phase": c["phase"], "timing": true, "locked": c["locked"], "pos": 0.37, "bonus": float(c["bonus"]),
			"quality": ("Perfetto!" if float(c["bonus"]) >= 1.0 else "Buono") if c["locked"] else "", "out": out, "aim_end": 2.4, "hw": 0.06, "sp": 1.5}
		if c["locked"]:
			cine["lock_t"] = float(c["t"]) - 0.2
		if c["phase"] == "res":
			cine["res_t0"] = float(c["t"])
		# Lo stesso percorso della partita: raccogli le pose, prepara i pixel del fotogramma, poi disegna.
		ds.fornitore = paralleli
		ds.p = muto
		ds.solo_richieste = true
		ds.disegna(cine)
		paralleli.prepara(ds.richieste, ds.kits)
		ds.p = rec
		ds.solo_richieste = false
		ds.disegna(cine)
		chiamate += rec.chiamate.size()
		var nome: String = "scena %d (%s lv%d %s t=%s rt=%s)" % [idx, c["kind"], c["lv"], c["phase"], str(c["t"]), str(c["rt"])]
		if OS.get_environment("SCENA_DETTAGLIO") == str(idx):
			for k in rec.chiamate.size():
				print("DETT ", rec.canonica(rec.chiamate[k]))
		if rec.chiamate.size() != int(c["n"]):
			male.append("%s: %d chiamate invece di %d" % [nome, rec.chiamate.size(), c["n"]])
			continue
		var somme: Array = rec.somme()
		for k in (c["somme"] as Array).size():
			if int(somme[k]) != int(c["somme"][k]):
				male.append("%s: diverso nelle chiamate %d-%d" % [nome, k * 25, k * 25 + 24])
				break
	ok("%d scene intere (salto, tuffo a due, tuffo; 6 livelli di stadio), %d chiamate di disegno, uguali alla PWA" % [tot, chiamate], male.is_empty(), "; ".join(male.slice(0, 5)))
