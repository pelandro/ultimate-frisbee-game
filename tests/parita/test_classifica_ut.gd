extends Collaudo
## Parita' P0 della logica pura di Real player (PWA: 10-sim/19-ut-classifica.js) con la versione originale: punti Elo e gettoni, nomi ripuliti, scelta dell'avversario, traguardi, la squadra
## caricata online e riletta (anche rovinata), stagioni mensili con il calendario italiano (ora solare e legale), classifica del mese, badge, divisioni e obiettivi giornalieri e settimanali.
## Riferimento: tests/riferimenti/carriera_ut_online.json (tools/parita/genera-carriera.js --solo=ut_online).


func area() -> String:
	return "campionati"


func livello() -> String:
	return "pr"


func _conf(nome: String, mio: Variant, rif: Variant) -> void:
	var d: String = Riferimenti.prima_differenza(mio, rif)
	ok(nome, d == "", d)


## Una rosa come la scrive la PWA (il tratto assente e' null).
func _firma(r: Variant) -> Variant:
	if r == null:
		return null
	return (r as Array).map(func(o: Dictionary) -> Dictionary:
		var f: Dictionary = {}
		for k in ["n", "full", "label", "gen", "r", "age", "tl", "tf", "tv", "s", "ovr", "up"]:
			if o.has(k):
				f[k] = o[k]   # le chiavi che la PWA non scrive (undefined) non entrano nel riferimento
		f["trait"] = o.get("trait")
		f["hero"] = o.get("hero")
		f["hlv"] = int(o.get("hlv", 0))
		return f)


func test_punti_e_avversario() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_online")
	var delta: Array = []
	var coins: Array = []
	for a in [1000, 1013, 1100, 1555, 2400, 4990]:
		for b in [900, 1000, 1050, 1130, 1200, 1555, 1700, 2500, 5000]:
			for w in [true, false]:
				delta.append([a, b, w, ClassificaUt.uto_delta(a, b, w)])
				coins.append([a, b, w, ClassificaUt.uto_coins(a, b, w)])
	_conf("punti Elo: 108 coppie, vittorie e sconfitte (mai zero)", delta, r["delta"])
	_conf("gettoni: base e bonus per l'avversario piu' forte", coins, r["coins"])
	var nomi: Array = []
	for x in ["  Ciao  <b>mondo</b>  ", "ab" + char(9) + "c  d", "L'ap" + char(34) + "ostrofo" + char(92) + char(96), "", null, null, 12345, "Un nome molto molto lungo davvero lunghissimo"]:   # il carattere nullo non esiste in GDScript: la PWA lo toglie, qui non c'e' proprio
		nomi.append([ClassificaUt.uto_name(x), ClassificaUt.uto_name(x, 20), ClassificaUt.uto_name(x, 5)])
	_conf("nomi ripuliti: caratteri vietati, spazi, lunghezza", nomi, r["nomi"])
	var same: Array = []
	for p in [["Mario", "  mario "], ["a", ""], ["", ""], ["Zed", "Zèd"], [null, "x"]]:
		same.append(ClassificaUt.uto_same(p[0], p[1]))
	_conf("stesso nome senza badare a maiuscole e spazi", same, r["same"])
	var lista: Array = []
	for i in 30:
		lista.append({"id": "id%d" % i, "n": "Gioc %d" % i, "p": 1000 + ((i * 97) % 700) - 100, "pw": (40 + i) if i % 7 != 3 else 0, "w": 1, "l": 2, "g": 3})
	lista.append({"id": "strano", "n": "Sbagliato", "p": "x", "pw": 50})
	lista.append(null)
	lista.append({"id": "self", "n": "Io", "p": 1000, "pw": 60})
	var pick: Array = []
	for c in [[1000, "", "Io", 1], [1100, "id3", "Io", 2], [1650, "", "Io", 3], [3000, "", "Io", 4], [900, "id5", "Gioc 7", 5], [1300, "", "Io", 6], [1000, "", "", 7]]:
		var o: Variant = ClassificaUt.uto_pick_opp(lista, "self", int(c[0]), str(c[1]), Rng.new(int(c[3])), str(c[2]))
		pick.append([c[0], c[1], c[2], c[3], o["id"] if o != null else null])
	_conf("avversario: finestre di punti, mai se stessi ne' l'ultimo, nomi uguali al tuo esclusi", pick, r["pick"])
	_conf("senza candidati validi nessun avversario", [ClassificaUt.uto_pick_opp([], "a", 1000, "", Rng.new(1), "x"), ClassificaUt.uto_pick_opp([{"id": "a", "n": "x", "p": 1000, "pw": 50}], "a", 1000, "", Rng.new(1), "x")], r["pickVuoto"])


func test_traguardi_e_squadra_online() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_online")
	_conf("traguardi raggiunti per punti", [900, 1000, 1099, 1100, 1550, 2000, 3333].map(func(p: int) -> Array: return [p, ClassificaUt.uto_miles(p)]), r["miles"])
	_conf("pacchetti e punti dei traguardi (anche fuori scala)", [0, 1, 2, 3, 4, 5, 6, 9].map(func(i: int) -> Array: return [i, ClassificaUt.uto_mile_pack(i), ClassificaUt.uto_mile_eq(i), ClassificaUt.uto_mile_pts(i)]), r["milePack"])
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	ut["hm"] = true
	for pk in [[0, 11], [1, 12], [54, 13], [6, 20]]:
		for c in UltimateTeam.make_pack(ut, int(pk[0]), Rng.new(int(pk[1]))):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	var sel: Array = ut["sel"]
	var col0: Array = ut["col"]
	col0[sel[0]]["hk"] = "lupo"
	col0[sel[2]]["hk"] = "tele"
	col0[sel[3]]["hk"] = "clone"
	col0[sel[4]]["hk"] = "giraffa"
	col0[sel[1]]["hk"] = "zzz"
	var col: Array = col0.map(func(c: Dictionary) -> Dictionary: return EquipaggiamentoUt.eq_apply(c, ut["eq"]))
	var hl: Dictionary = {"lupo": 3, "tele": 9, "clone": 0, "giraffa": 2}
	var pk0: Dictionary = ClassificaUt.uto_pack(col, sel, null)
	var pk1: Dictionary = ClassificaUt.uto_pack(col, sel, hl)
	_conf("squadra caricata online (7 + 7, statistiche per nome, senza eroi)", pk0, r["pack0"])
	_conf("con gli eroi: al massimo tre, livello tra 1 e il massimo, solo sui titolari", pk1, r["pack1"])
	_conf("senza titolari la forza e' zero", ClassificaUt.uto_pack(col, [], null), r["packVuoto"])
	var m: Array = pk1["m"]
	var tutti: Dictionary = {}
	for i in m.size():
		tutti[str(i)] = m[i]
	_conf("squadra scaricata: completa, panchina corta riempita, oggetto con chiavi 0,1,2...", [_firma(ClassificaUt.uto_unpack(m, "idA")), _firma(ClassificaUt.uto_unpack(m.slice(0, 9), "idB")), _firma(ClassificaUt.uto_unpack(m.slice(0, 6), "idC")), _firma(ClassificaUt.uto_unpack(tutti, "idD"))], r["unpack"])
	var mal: Array = (m as Array).duplicate(true)
	mal[0]["s"]["lan"] = "abc"
	mal[1]["s"]["buc"] = null
	mal[2]["s"]["spa"] = "77"
	mal[3]["s"]["dif"] = 1000000000.0
	mal[4]["h"] = "lupo7"
	mal[5]["h"] = "lupo2"
	mal[6]["x"] = "nessuno"
	mal[7]["n"] = "<<>>"
	mal[8]["a"] = 5
	mal[9]["r"] = "Z"
	_conf("squadra rovinata: numeri fuori scala, testi, eroi doppi o con livello sbagliato, nomi vuoti", _firma(ClassificaUt.uto_unpack(mal, "idE")), r["malformato"])
	var eroi: Array = []
	var hs: Array = ["lupo2", "tele3", "clone1", "giraffa4", "polpo2"]
	for i in m.size():
		var o: Dictionary = (m[i] as Dictionary).duplicate(true)
		o.erase("h")
		if i < hs.size():
			o["h"] = hs[i]
		eroi.append(o)
	_conf("eroi riletti: al massimo tre per squadra", _firma(ClassificaUt.uto_unpack(eroi, "idF")), r["eroi2"])


func test_stagioni_divisioni_obiettivi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_online")
	var tempi: Array = []
	for t in r["tempi"]:
		tempi.append([int(t[0]), ClassificaUt.uto_season(int(t[0])), ClassificaUt.uto_day(int(t[0])), ClassificaUt.uto_week(int(t[0]))])
	_conf("mese, giorno e lunedi' in Italia: 360 istanti tra il 2025 e il 2028, attorno a ogni cambio d'ora", tempi, r["tempi"])
	_conf("stagioni valide", [["2026-11", "2026-13", null, "2026-11.02", "2026-11.2", "1999-01", "2026-00", "2030-12.99", 5].map(func(x: Variant) -> bool: return ClassificaUt.uto_season_ok(x))], r["ok"])
	_conf("nomi delle stagioni", ["2026-11", "2027-01", "2026-11.03", "2026-12.10", "xx", null].map(func(x: Variant) -> String: return ClassificaUt.uto_season_name(x)), r["nomiSt"])
	_conf("il mese prima", ["2027-01", "2026-11", "2026-12", "2026-11"].map(func(x: String) -> String: return ClassificaUt.uto_season_prev(x)), r["prev"])
	var t26: int = 1795694400000   # 2026-11-26 12:00 UTC
	var t_dic: int = 1796212800000   # 2026-12-02 12:00 UTC
	_conf("la stagione in corso (anche quella aperta a mano)", [ClassificaUt.uto_season_now(t26, "2026-11.02"), ClassificaUt.uto_season_now(t_dic, "2026-11.03"), ClassificaUt.uto_season_now(t26, "2026-12.02"), ClassificaUt.uto_season_now(t26, null), ClassificaUt.uto_season_now(t26, "2026-11")], r["now"])
	_conf("la stagione che apre l'amministratore", ["2026-11", "2026-11.02", "2026-11.98", "2026-11.99"].map(func(x: String) -> String: return ClassificaUt.uto_season_next(x)), r["next"])
	_conf("la stagione prima di quella in corso", [["2026-11.02", "2026-11.02", "2026-11"], ["2026-12", "2026-11.03", "2026-11.02"], ["2026-11", "2026-11.03", null], ["2026-01", null, null], ["2026-02", "2026-01.02", "2025-12.03"]].map(func(a: Array) -> Variant: return ClassificaUt.uto_season_before(a[0], a[1], a[2])), r["before"])
	_conf("punti con cui si riparte: 200 in meno, mai sotto 1000", [0, 900, 1000, 1150, 1199, 1200, 1300, 2050, 5000].map(func(p: int) -> int: return ClassificaUt.uto_season_start(p)), r["start"])
	var rows: Array = []
	for x in [["a", 1300, 9, 12], ["b", 1500, 3, 4], ["c", 1300, 10, 14], ["d", 1100, 6, 10], ["e", 1300, 10, 11], ["f", 1300, 10, 11], ["g", 900, 0, 9], ["h", 1000, 1, 10]]:
		rows.append({"id": x[0], "p": x[1], "w": x[2], "g": x[3]})
	var rk: Dictionary = ClassificaUt.uto_season_rank(rows)
	_conf("classifica del mese: da 10 partite, poi punti, vittorie, meno partite, id", {"ok": rk["ok"].map(func(o: Dictionary) -> String: return o["id"]), "wait": rk["wait"].map(func(o: Dictionary) -> String: return o["id"])}, r["rank"])
	_conf("badge di fine mese", [-1, 0, 1, 2, 3, 4, 9, 10, 11, 50].map(func(p: int) -> int: return ClassificaUt.uto_season_badge(p)), r["badge"])
	_conf("divisioni", [0, 800, 1000, 1099, 1100, 1550, 1899, 1900, 3000, 5000].map(func(p: int) -> Dictionary: return ClassificaUt.uto_div(p)), r["div"])
	_conf("nomi delle divisioni", [10, 5, 1].map(func(n: int) -> String: return ClassificaUt.uto_div_name(n)), r["divName"])
	var st: Dictionary = {}
	var ob: Array = []
	var t0: int = 1795694400000
	for x in [[0, {"g": 1, "w": 1, "m": 6}], [1, {"g": 2, "w": 0, "m": 5}], [2, {"g": 1, "w": 1, "m": 3}], [86400000, {"g": 0, "w": 0, "m": 0}], [86400010, {"g": 3, "w": 3, "m": 10}], [3 * 86400000, {"g": 1, "w": 1, "m": 4}],
			[4 * 86400000, {"g": 9, "w": 4, "m": 1}], [5 * 86400000, {"g": 5, "w": 5, "m": 2}], [10 * 86400000, {"g": 1, "w": 0, "m": 0}]]:
		var res: Dictionary = ClassificaUt.uto_obj_add(st, t0 + int(x[0]), x[1])
		ob.append({"dt": x[0], "r": res, "st": st.duplicate(true)})
	_conf("obiettivi: ogni premio una volta, giornalieri azzerati il giorno dopo, settimanali il lunedi'", ob, r["obj"])
