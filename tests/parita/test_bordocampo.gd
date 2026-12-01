extends Collaudo
## Parita' del bordocampo con la PWA: telecamere del lato lontano, panchine, staff, segnapunti e cameraman del lato vicino, fondi campo dietro le mete, neve, striscione e coriandoli;
## con lo stesso metodo anche vento e tempo (etichetta, pioggia e neve di Meteo).
## Si confrontano le chiamate di disegno (rettangoli, testi, riempimenti con trame) della PWA completa e del porting: nel riferimento stanno il numero, le prime e una somma di controllo ogni
## 25 chiamate; se un caso e' diverso il test dice in quale tratto, e `node tools/parita/genera-grafica.js --dettaglio=<indice>` mostra le chiamate della PWA.
## Riferimento: tests/riferimenti/grafica_cartelloni.json (tools/parita/genera-grafica.js).

var _r: Dictionary = {}


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## Un DisegnoCampo che, invece di costruire la trama dei ciuffi d'erba, registra la richiesta (e non disegna).
class CampoProva:
	extends DisegnoCampo
	var rec: RegistratorePittore

	func tuft_pattern(lv: int, w: float) -> Texture2D:
		rec.chiamate.append(["tuft", lv, w])
		return null


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


func _scena(c: Dictionary, reg: RegistratorePittore) -> Scena:
	var est: Dictionary = c["est"]
	var sc: Scena = Scena.new()
	sc.cam = CameraPartita.new()
	sc.cam.s = float(est["cam"][0])
	sc.cam.cx = int(est["cam"][1])
	sc.cam.oyi = int(est["cam"][2])
	sc.cam.vw = 422
	sc.cam.vh = 205
	sc.cam.bar = 12
	sc.p = reg
	var g: StatoPartita = StatoPartita.new()
	g.in_match = est["inMatch"]
	g.drill = null
	g.wx = float(est["wx"])
	g.dir = [float(est["dir"]), -float(est["dir"])]
	g.score = (est["score"] as Array).duplicate()
	g.flight = null
	g.holder = null
	g.disc = {"x": float(est["disc"]), "y": 18.0, "z": 1.0}
	g.mode = est["mode"]
	g.banner = null if est["team"] == null else {"team": int(est["team"]), "t": 3}
	g.tick = float(est["tick"])
	g.my_name = "Pixel FC"
	g.opp_name = "Ospiti"
	sc.g = g
	sc.uni = Stadio.UNI_BASE
	sc.pal = Stadio.PAL_BASE
	sc.v = est["vn"]
	sc.lv = Stadio.vn_lv(sc.v)
	sc.wx = int(est["wx"])
	sc.tick = float(est["tick"])
	sc.x_lo = -40.0
	sc.x_hi = 140.0
	return sc


func _esegui(c: Dictionary) -> RegistratorePittore:
	var reg: RegistratorePittore = RegistratorePittore.new()
	var sc: Scena = _scena(c, reg)
	var campo: CampoProva = CampoProva.new(reg, sc.cam)
	campo.rec = reg
	var b: Bordocampo = Bordocampo.new(sc, campo)
	var par: Dictionary = c["par"]
	match c["tipo"]:
		"lontano":   # due fotogrammi di seguito: la telecamera centrale del grande stadio si muove; conta il secondo
			b.squadra_lontana(int(par["y0"]))
			sc.g.tick = float(sc.g.tick) + 0.05
			sc.tick = sc.g.tick
			reg.chiamate.clear()
			b.squadra_lontana(int(par["y0"]))
		"vicino":
			b.lato_vicino(int(par["y1"]))
			sc.g.tick = float(sc.g.tick) + 0.05
			sc.tick = sc.g.tick
			reg.chiamate.clear()
			b.lato_vicino(int(par["y1"]))
		"fondi":
			b.fondi()
		"neveH":
			b.neve_orizzontale(par["yb"], par["hmin"], par["hmax"], int(par["seed"]))
		"neveV":
			b.neve_verticale(par["xa"], par["xb"], int(par["side"]))
		"striscione":
			b.striscione(int(par["top"]))
		"coriandoli":
			b.coriandoli(int(par["top"]))
		"gazebo":
			b.gazebo(par["x"], par["y"], par["c"], int(par["wx"]))
		"tempo", "vento":   # pioggia e neve, etichetta del vento (Meteo)
			sc.g.wind = (par["wind"] as Dictionary).duplicate()
			sc.g.mode = par["modo"]
			var m: Meteo = Meteo.new(reg, sc.cam)
			m.pal = sc.pal
			if c["tipo"] == "tempo":
				m.tempo(sc.g, Vector2(float(par["disc"][0]), float(par["disc"][1])))
			else:
				m.vento(sc.g)
	return reg


func test_bordocampo() -> void:
	var male: Array[String] = []
	var per_tipo: Dictionary = {}
	var chiamate: int = 0
	for i in _ref()["bordo"].size():
		var c: Dictionary = _ref()["bordo"][i]
		var reg: RegistratorePittore = _esegui(c)
		per_tipo[c["tipo"]] = int(per_tipo.get(c["tipo"], 0)) + 1
		chiamate += reg.chiamate.size()
		var nome: String = "caso %d (%s %s)" % [i, c["tipo"], str(c["par"])]
		if OS.get_environment("BORDO_DETTAGLIO") == str(i):   # per cercare una differenza: le chiamate del porting, da confrontare con --dettaglio=<indice> della PWA
			for k in reg.chiamate.size():
				print("DETT ", reg.canonica(reg.chiamate[k]))
		if reg.chiamate.size() != int(c["n"]):
			male.append("%s: %d chiamate invece di %d (prime: %s | %s)" % [nome, reg.chiamate.size(), c["n"], str(reg.chiamate.slice(0, 2)), str(c["primi"].slice(0, 2))])
			continue
		var somme: Array = reg.somme()
		var att: Array = c["somme"]
		for k in att.size():
			if int(somme[k]) != int(att[k]):
				male.append("%s: diverso nelle chiamate %d-%d" % [nome, k * 25, k * 25 + 24])
				break
	ok("%d casi di bordocampo (%s), %d chiamate di disegno, uguali alla PWA" % [_ref()["bordo"].size(), ", ".join(per_tipo.keys()), chiamate], male.is_empty(), "; ".join(male.slice(0, 4)))
