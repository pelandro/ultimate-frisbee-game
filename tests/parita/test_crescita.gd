extends Collaudo
## Parita' delle carriere di crescita dei punti fissi (G1-G6): dieci stagioni dal club piu' debole in Italia (due semi), USA, Belgio, Francia, Germania e Regno Unito,
## con un «buon allenatore» che compra, allena e investe (legacy-pwa/tools/bilanci/pagina-carriera.js) e il vantaggio in campo; il caso si risemina prima di ogni passo.
## Le soglie non si ripetono qui: le controlla la prova della PWA e, con carriere identiche, Godot non puo' dare numeri diversi.
## Riferimento: tests/riferimenti/crescita.json (tools/parita/genera-crescita.js).


func area() -> String:
	return "carriera"


func livello() -> String:
	return "completo"


var _seme: int = 0
var _ctx: ContestoCarriera
var _sv: StatoCarriera
var _skill: float = 0.0
var _xp: float = 1.0


func _semina() -> void:
	_seme += 1
	_ctx.rng = Rng.new(_seme)


func _evento() -> void:
	var k: int = 0
	while _sv.d.get("evt") is Dictionary and k < 3:
		k += 1
		Dinamica.evt_answer(_sv, _ctx, 1 if str(_sv.d["evt"].get("id", "")) == "spons" else 0)


func _nono() -> float:
	var v: Array = _sv.squad.map(func(p: Dictionary) -> float: return float(Overall.ovr(p)))
	v.sort()
	v.reverse()
	return v[8] if v.size() > 8 else 0.0


func _valore_cessione(p: Dictionary) -> float:
	return float(Overall.ovr(p)) + ((Progressione.pot_x(p) - float(Overall.ovr(p))) * 0.5 if int(p["age"]) <= 21 else 0.0)


func _compra() -> void:
	for k in 4:
		var lista: Array = []
		var mercato: Array = _sv.d.get("market", [])
		for i in mercato.size():
			var m: Dictionary = mercato[i]
			if Mercato.can_sign(_sv, m) == "" and _sv.cash - int(m["price"]) > 60:
				lista.append({"m": m, "i": i})
		if lista.is_empty():
			break
		var lv: float = Forza.squad_level(_sv)
		var nono: float = _nono()
		var val: Callable = func(m: Dictionary) -> float:
			var giovane: float = (Progressione.pot_x(m["o"]) - lv - 8.0) * 0.6 if int(m["o"]["age"]) <= 20 else -99.0
			return maxf(float(Overall.ovr(m["o"])) - nono, giovane)
		var x: Dictionary = Js.ordina_stabile(lista, func(a: Dictionary, b: Dictionary) -> float: return val.call(b["m"]) - val.call(a["m"]))[0]
		if val.call(x["m"]) <= 0.0:
			break
		if _sv.squad.size() >= 22:
			var peggiore: Dictionary = Js.ordina_stabile(_sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return _valore_cessione(a) - _valore_cessione(b))[0]
			if not VitaGiocatori.sell_player(_sv, _sv.squad.find(peggiore)):
				break
		Mercato.sign_player(_sv, _ctx, int(x["i"]))
		_evento()


func _investi() -> void:
	for k in ["camp", "viv", "stad"]:
		if _sv.cash > Economia.fac_cost(_sv, k) + 120 and _sv.fac_lv(k) < Economia.FAC_MAX:
			Economia.buy_fac(_sv, k)
			break
	var f: Dictionary = Bilancio.budget_forecast(_sv, _ctx)
	for k in Staff.STAFF:
		var livello_nuovo: int = _sv.staff_lv(k) + 1
		if livello_nuovo > 2:
			continue
		var costo: int = Staff.annual(_sv, k, livello_nuovo)
		var risparmio: int = Staff.remaining(_sv, k)
		if _sv.cash > costo + 150 and float(f["end"]) - costo + risparmio > 100 and Staff.hire(_sv, k, livello_nuovo - 1) != "":
			break


func _gioca_partita(partite: Array) -> void:
	_semina()
	AllenamentiCarriera.auto_train(_sv, _ctx)
	RosaLinee.auto_lines(_sv)
	RosaLinee.fix_lines(_sv)
	_ctx.vantaggio = _skill
	_ctx.xp = _xp
	PartitaCarriera.simula(_sv, _ctx)
	_ctx.vantaggio = 0.0
	_ctx.xp = 1.0
	_evento()
	partite.append([_sv.cash, _sv.squad.size(), int(Js.arrotonda(Forza.squad_power(_sv) * 10.0)), _sv.round])


## Le prime differenze dal riferimento; "" se la carriera e' tutta uguale.
func _carriera(r: Dictionary) -> String:
	_seme = int(r["caso"]["seed"]) * 10000
	_ctx = ContestoCarriera.new(1)
	Mercato.collega(_ctx)
	Eucf.collega(_ctx)
	LegaIncrociata.collega(_ctx)
	_semina()
	_sv = AvvioCarriera.inizia(str(r["team"]), _ctx, {})
	_sv.d["diff"] = "easy"
	AllenamentiCarriera.prog_of(_sv)["on"] = true
	_evento()
	for s in (r["stagioni"] as Array).size():
		var atteso: Dictionary = r["stagioni"][s]
		var sr: String = _sv.sr
		var partite: Array = []
		_semina()
		_compra()
		var g: int = 0
		while not Js.vero(_sv.d.get("done")) and g < 50:
			if g % 5 == 0:
				_semina()
				_investi()
				_compra()
			_gioca_partita(partite)
			g += 1
			var rif: Variant = atteso["partite"][g - 1] if g <= (atteso["partite"] as Array).size() else "niente"
			if not Riferimenti.uguali(partite[g - 1], rif):
				return "stagione %d partita %d: [crediti, rosa, forza x10, giornata] %s invece di %s" % [s + 1, g, str(partite[g - 1]), str(rif)]
		var prossimo: Dictionary = _sv.d["next"]
		var rivali: Array = EconomiaPartita.eco_peers(_sv).filter(func(n: String) -> bool: return n != _sv.team and _sv.d.get("rost", {}).has(n)).map(func(n: String) -> float: return Forza.team_pow(_sv, n))
		rivali.sort()
		var stagione: Dictionary = {"s": _sv.season, "sr": sr, "rank": prossimo["rank"], "tit": Js.vero(prossimo.get("tit")), "me": int(Js.arrotonda(Forza.squad_power(_sv) * 10.0)),
				"riv": int(Js.arrotonda((float(rivali.back()) if not rivali.is_empty() else 0.0) * 10.0)), "partite": partite}
		_semina()
		if Eucf.open_season_europe(_sv, _ctx):   # le partite di coppa finiscono nella stessa lista
			var n: int = 0
			while Eucf.eu_active(_sv) and n < 30:
				_gioca_partita(partite)
				n += 1
		var diversa: String = Riferimenti.prima_differenza(stagione, atteso, [], "/stagione%d" % (s + 1))
		if diversa != "":
			return diversa
		_semina()
		if not GiroStagione.new_season(_sv, _ctx):
			break
		_evento()
	return ""


func test_crescita() -> void:
	var r: Dictionary = Riferimenti.carica("crescita")
	_skill = float(r["skill"])
	_xp = float(r["xp"])
	for c in r["carriere"]:
		var diversa: String = _carriera(c)
		ok("dieci stagioni di crescita identiche alla PWA: %s (seme %d)" % [c["team"], int(c["caso"]["seed"])], diversa == "", diversa)
