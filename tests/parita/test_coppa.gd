extends Collaudo
## Parita' della festa del titolo con la PWA (32-alza-coppa.js): chi c'e' in scena, i fotogrammi pixel per pixel (senza le scritte) e i titoli di careerTitleAfter.
## Riferimento: tests/riferimenti/coppa.json (tools/parita/genera-coppa.js). Con la variabile COPPA_DETTAGLIO=cartella si salvano i fotogrammi diversi.

const TOLLERANZA: int = 3   # per canale: le trasparenze si arrotondano in modo diverso


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## I numeri del JSON arrivano decimali: le posizioni e i colori della scena li vogliono come nella PWA.
func _dati(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	for m in out["mates"]:
		m["x"] = int(m["x"])
		m["row"] = int(m["row"])
	return out


func test_fotogrammi() -> void:
	var r: Dictionary = Riferimenti.carica("coppa")
	var dettaglio: String = OS.get_environment("COPPA_DETTAGLIO")
	var male: Array[String] = []
	var n: int = 0
	for s in r["scene"]:
		for f in s["foto"]:
			var suo: Image = Image.new()
			suo.load_png_from_buffer(Marshalls.base64_to_raw(f["png"]))
			suo.convert(Image.FORMAT_RGB8)
			var atteso: PackedByteArray = suo.get_data()
			var w: int = int(f["w"])
			var tela: TelaImmagine = TelaImmagine.new(w, ScenaCoppa.ALTO)
			var scena: ScenaCoppa = ScenaCoppa.new(_dati(s["dati"]), null)
			scena.p.tela = tela
			scena.disegna(w, float(f["t"]))
			n += 1
			var diversi: int = 0
			var primo: String = ""
			for i in range(0, atteso.size(), 3):
				if absi(atteso[i] - tela.px[i]) > TOLLERANZA or absi(atteso[i + 1] - tela.px[i + 1]) > TOLLERANZA or absi(atteso[i + 2] - tela.px[i + 2]) > TOLLERANZA:
					diversi += 1
					if primo == "":
						primo = "(%d,%d)" % [(i / 3) % w, (i / 3) / w]
			if diversi > 0:
				male.append("%s %d px t=%s: %d pixel diversi, il primo %s" % [s["kind"], w, str(f["t"]), diversi, primo])
				if dettaglio != "":
					var nome: String = "%s/%s_%d_%s" % [dettaglio, s["kind"], w, str(f["t"])]
					Image.create_from_data(w, ScenaCoppa.ALTO, false, Image.FORMAT_RGB8, tela.px).save_png(nome + "_godot.png")
					suo.save_png(nome + "_pwa.png")
	ok("%d fotogrammi della festa uguali alla PWA pixel per pixel" % n, male.is_empty() and n > 0, "; ".join(male.slice(0, 6)))


func test_chi_va_in_scena() -> void:
	var r: Dictionary = Riferimenti.carica("coppa")
	var male: Array[String] = []
	for s in r["scene"]:
		var sv: StatoCarriera = AvvioCarriera.avvia(s["nome"], ContestoCarriera.new(int(s["seme"])), {"coach": null})
		var mio: Dictionary = FestaTitolo.prepara(sv, {"text": "Titolo di prova", "kind": s["kind"]})
		var suo: Dictionary = s["dati"]
		for k in ["kind", "team", "fem", "land", "spon", "cap", "lifters", "mates", "kit"]:
			var a: Variant = mio[k]
			var b: Variant = suo[k]
			if k == "cap" or k == "kit":
				b = _completa(b, a)
				a = _completa(a, b)
			elif k == "lifters":
				b = (b as Array).map(func(x: Dictionary) -> Dictionary: return _completa(x, DisegnoOmini.DEF_LOOK))
			elif k == "mates":
				b = (b as Array).map(func(x: Dictionary) -> Dictionary: return {"look": _completa(x["look"], DisegnoOmini.DEF_LOOK), "x": x["x"], "row": x["row"]})
			var d: String = Riferimenti.prima_differenza(a, b, [], "/" + k)
			if d != "":
				male.append("%s: %s" % [s["kind"], d])
	ok("capitano, compagni, divisa, bandiera e sponsor come nella PWA", male.is_empty(), "; ".join(male.slice(0, 5)))


## Le chiavi che mancano in un aspetto valgono come nel disegno.
func _completa(x: Variant, base: Variant) -> Dictionary:
	var out: Dictionary = (base as Dictionary).duplicate()
	out.merge(x, true)
	return out


func test_titoli() -> void:
	var r: Dictionary = Riferimenti.carica("coppa")
	var male: Array[String] = []
	for c in r["titoli"]:
		var sv: StatoCarriera = StatoCarriera.new()
		var stato: Dictionary = c["stato"]
		sv.d["sr"] = stato["sr"]
		for k in ["lk", "us", "ln"]:
			if stato[k] != null:
				sv.d[k] = stato[k]
		sv.d["done"] = true
		sv.d["next"] = {"tit": true}
		sv.d["event"] = "camp"
		var camp: Variant = PartitaCarriera.career_title_after(sv, false, false)
		sv.d["event"] = "eu"
		sv.d["eu"] = {"state": "champ"}
		var eu: Variant = PartitaCarriera.career_title_after(sv, false, false)
		var d: String = Riferimenti.prima_differenza({"camp": camp, "eu": eu}, {"camp": c["camp"], "eu": c["eu"]})
		if d != "":
			male.append("%s: %s" % [c["sigla"], d])
	ok("titoli di %d campionati come nella PWA" % r["titoli"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
