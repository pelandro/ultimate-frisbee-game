class_name EroiEffetti
extends RefCounted
## Gli effetti in campo dei Superpoteri: nuvola di fumo della trasformazione, onde di freddo, folate di vento, scie del mietitore, disco guidato, rallentatore e scritta delle combo.
## PWA: heroSmoke, HOOKS.hero, HOOKS.combo, heroTkFx, heroFrost, heroTkSteer, heroComboFx (20-ui/20-superpoteri.js). Il caso e' quello della grafica (D-01).

const HERO_COL: Dictionary = {"tempo": "#ffd23f", "lupo": "#c9a27a", "giraffa": "#ffd23f", "polpo": "#d79bff", "tele": "#f29ac0", "clone": "#a8ecff", "ghiaccio": "#bff0ff", "mietitore": "#c45cff", "vento": "#bff3ff"}

var fx: Effetti
var cam: CameraPartita
var onde: Array = []     ## HW: onde di freddo {x, y, t0}
var folate: Array = []   ## GU: folate di vento {x, y, d, l, t0}
var combo: Variant = null   ## CB_FX: {txt, mine, t0}


func _init(effetti: Effetti, camera: CameraPartita) -> void:
	fx = effetti
	cam = camera


## PWA: heroSmoke(x,y,on,k,vx,vy). La trasformazione avviene dentro una nuvola grigia che copre l'omino, con scintille del colore dell'eroe.
func fumo(x: float, y: float, acceso: bool, k: String, vx: float = 0.0, vy: float = 0.0) -> void:
	var n: int = 20 if acceso else 8
	var grande: float = 1.0 if acceso else 0.6
	vx *= 0.7   # il fumo segue un po' chi corre
	vy *= 0.7
	var vita_nucleo: float = 1.1 if acceso else 0.7
	for z in [1.2, 3.4, 5.4]:
		fx.add_fx({"t": "smoke", "x": x, "y": y + 0.05, "vx": vx, "vy": vy, "z": z * grande, "vz": 0.2, "life": vita_nucleo, "max": vita_nucleo, "r": 2.0 * grande})
	for i in n:
		var a: float = float(i) / n * TAU + fx.rnd(-0.2, 0.2)
		var v: float = fx.rnd(1.2, 2.6) * grande
		var l: float = fx.rnd(0.8, 1.2) * (1.0 if acceso else 0.7)
		fx.add_fx({"t": "smoke", "x": x + cos(a) * 0.3, "y": y + sin(a) * 0.2, "vx": vx + cos(a) * v, "vy": vy + sin(a) * v * 0.55, "z": fx.rnd(0.3, 6.0) * grande, "vz": fx.rnd(0.2, 0.9), "life": l, "max": l, "r": fx.rnd(0.9, 1.5) * grande})
	for i in (12 if acceso else 4):
		var a2: float = fx.rng.prossimo() * TAU
		var v2: float = fx.rnd(2.0, 4.5)
		fx.add_fx({"t": "spark", "c": "#ffffff", "c2": HERO_COL.get(k, "#ffffff"), "x": x, "y": y, "vx": cos(a2) * v2, "vy": sin(a2) * v2 * 0.6, "z": fx.rnd(0.5, 2.0), "vz": fx.rnd(2.0, 4.0), "life": 0.7, "max": 0.7, "r": 0.15})
	if acceso:
		fx.add_fx({"t": "pop", "x": x, "y": y, "vx": 0.0, "vy": 0.0, "z": 1.2, "vz": 0.0, "life": 0.35, "max": 0.35, "c": HERO_COL.get(k, "#ffffff"), "r": 0.2})


## PWA: HOOKS.hero(p,k,on), la parte del disegno (scossa, suono e avviso li fa chi chiama).
func trasformazione(g: StatoPartita, p: GiocatoreSim, k: String, acceso: bool) -> void:
	fumo(p.x, p.y, acceso, k, p.vx, p.vy)
	if not acceso:
		return
	if k == "clone" and g.dec != null and g.dec[p.t] != null:   # la copia salta fuori in una seconda nuvola
		var c: GiocatoreSim = g.dec[p.t]
		fumo(c.x, c.y, true, k, c.vx, c.vy)
	if k == "ghiaccio":
		onde.append({"x": p.x, "y": p.y, "t0": float(g.tick)})


## Le scintille di gelo su chi e' stato appena congelato.
func gelo(avversari: Array) -> void:
	for q in avversari:
		if q.frz != null and float(q.frz) > 0.0:
			for i in 5:
				fx.add_fx({"t": "spark", "c": "#ffffff", "c2": "#7fd0ff", "x": q.x + fx.rnd(-0.4, 0.4), "y": q.y + fx.rnd(-0.3, 0.3), "vx": fx.rnd(-0.5, 0.5), "vy": fx.rnd(-0.3, 0.3), "z": fx.rnd(0.3, 1.6), "vz": 0.6, "life": 0.7, "max": 0.7, "r": 0.15})


## PWA: HOOKS.combo(t,k,p): la scritta grande al centro e le scintille dei due eroi.
func combo_partita(s: MatchSim, squadra: int, k: String, p: GiocatoreSim) -> void:
	combo = {"txt": Traduttore.tr_testo("Chimere" if k == "lupo+polpo" and not s.g.draft_eroi.is_empty() else str(Superpoteri.HERO_COMBO[k]["n"])).to_upper() + "!", "mine": squadra == 0, "t0": float(s.g.tick)}
	for h in k.split("+"):
		var q: GiocatoreSim = s.eroi.hero_of(squadra, h)
		if q == null:
			q = p
		for i in 16:
			var an: float = fx.rng.prossimo() * TAU
			var v: float = fx.rnd(2.0, 5.0)
			fx.add_fx({"t": "spark", "c": "#ffffff", "c2": HERO_COL.get(h, "#ffd23f"), "x": q.x, "y": q.y, "vx": cos(an) * v, "vy": sin(an) * v * 0.6, "z": fx.rnd(0.5, 2.5), "vz": fx.rnd(2.0, 5.0), "life": 0.9, "max": 0.9, "r": 0.15})


func _in_campo(s: MatchSim, t: int, k: String) -> bool:
	return s.g.mode == "play" and s.eroi.hero_on(s.eroi.hero_of(t, k), k)


## PWA: heroTkFx(), prima degli effetti: onde di freddo, folate del vento, scie del mietitore, disco guidato, rallentatore e combo.
func disegna(p: Pittore, s: MatchSim) -> void:
	var g: StatoPartita = s.g
	if not g.draft_eroi.is_empty():
		for q in g.draft_eroi.get("blocco", {}):
			var tempo: GiocatoreSim = s.eroi.hero_of(1 - q.t, "tempo")
			if tempo != null and float(g.draft_eroi["blocco"][q]) > 2.15:
				p.pline(cam.sxw(tempo.x), cam.syw(tempo.y) - 13, cam.sxw(q.x), cam.syw(q.y) - 11, "#d5a3ff", 2)
	if not g.hero_on:
		onde.clear()
		return
	var tick: float = float(g.tick)
	var i: int = onde.size() - 1
	while i >= 0:   # onde di freddo dello stregone: si allargano in mezzo secondo
		var w: Dictionary = onde[i]
		var a: float = (tick - w["t0"]) / 0.55
		if a > 1.4 or a < 0.0:
			onde.remove_at(i)
		else:
			var r: float = Superpoteri.ICE_R * minf(1.0, a)
			var c: String = "#ffffff" if a < 0.7 else "#9fe0ff"
			var lato: int = 2 if a < 1.0 else 1
			for k in 64:
				var an: float = k / 64.0 * TAU
				p.px(cam.sxw(w["x"] + cos(an) * r) - 1, cam.syw(w["y"] + sin(an) * r) - 1, lato, lato, c if (k & 1) == 1 else "#7fd0ff")
		i -= 1
	for t in [0, 1]:   # signore del vento: folate bianche verso la meta che attacca la sua squadra
		if _in_campo(s, t, "vento") and fx.rng.prossimo() < 0.5:
			var d: int = int(g.dir[t])
			folate.append({"x": cam.x - 4.0 if d > 0 else cam.x + cam.vw / cam.s + 4.0, "y": fx.rnd(2.0, Campo.FIELD_W - 2.0), "d": d, "l": fx.rnd(2.0, 5.0), "t0": tick})
	i = folate.size() - 1
	while i >= 0:
		var fo: Dictionary = folate[i]
		var eta: float = tick - fo["t0"]
		if eta > 2.2 or eta < 0.0:
			folate.remove_at(i)
		else:
			var gx: float = fo["x"] + fo["d"] * eta * 26.0
			var x0: int = cam.sxw(gx)
			var x1: int = cam.sxw(gx - fo["d"] * fo["l"])
			p.px(mini(x0, x1), cam.syw(fo["y"]), maxi(1, absi(x1 - x0)), 1, "#eef8ff" if eta < 1.8 else "#bfe6c8")
		i -= 1
	for t in [0, 1]:
		if _in_campo(s, t, "mietitore"):
			for q in s.t[1 - t]:
				if fx.rng.prossimo() < 0.18:
					fx.add_fx({"t": "spark", "c": "#d79bff", "c2": "#7a35a8", "x": q.x + fx.rnd(-0.3, 0.3), "y": q.y, "vx": 0.0, "vy": 0.0, "z": fx.rnd(0.6, 1.4), "vz": 0.9, "life": 0.6, "max": 0.6, "r": 0.12})
	_disco_guidato(p, g)
	_rallentatore_e_combo(p, g)


func _disco_guidato(p: Pittore, g: StatoPartita) -> void:
	var f: Variant = g.flight
	if f == null or not Js.vero(f.get("tk")):
		return
	if fx.rng.prossimo() < 0.6:
		var z: float = float(g.disc["z"]) if Js.vero(g.disc.get("z")) else 1.0
		fx.add_fx({"t": "spark", "x": g.disc["x"], "y": g.disc["y"], "vx": 0.0, "vy": 0.0, "z": z, "vz": 0.3, "life": 0.35, "max": 0.35, "r": 0.12})
	if g.tkp != null and int(f["team"]) == 0:   # il cerchio dove punta il dito
		var x: int = cam.sxw(g.tkp["x"])
		var y: int = cam.syw(g.tkp["y"])
		var pu: int = 1 if sin(float(g.tick) * 10.0) > 0.0 else 0
		p.pring(x, y, 7 + pu, 3, Pittore.OUT, 3)
		p.pring(x, y, 7 + pu, 3, "#f29ac0", 1)


func _rallentatore_e_combo(p: Pittore, g: StatoPartita) -> void:
	var tick: float = float(g.tick)
	if g.tm_k < 0.97:   # signore del tempo: velo azzurro e un orologio in alto
		var a: float = clampf((1.0 - g.tm_k) / 0.5, 0.0, 1.0)
		p.px(0, 0, cam.vw, cam.vh, "rgba(40,90,170,%.3f)" % (0.32 * a))
		var cx: int = int(Js.arrotonda(cam.vw / 2.0))
		var cy: int = cam.bar + 16
		p.pring(cx, cy, 8, 8, Pittore.OUT, 3)
		p.pring(cx, cy, 8, 8, "#ffd23f", 1)
		for lancetta in [[6, tick * 3.0], [4, tick * 0.4]]:
			for i in range(1, lancetta[0] + 1):
				var v: float = lancetta[1] - PI / 2.0
				p.px(Js.arrotonda(cx + cos(v) * i), Js.arrotonda(cy + sin(v) * i), 1, 1, "#ffd23f")
	if combo == null:
		return
	var eta: float = tick - combo["t0"]
	if eta > 1.8 or eta < 0.0:
		combo = null
		return
	if eta < 0.12:
		p.px(0, 0, cam.vw, cam.vh, "rgba(255,255,255,%.3f)" % (0.5 * (1.0 - eta / 0.12)))
	if eta < 1.4 or (int(tick * 16.0) & 1) == 1:
		var y: int = int(Js.arrotonda(cam.vh * 0.46))
		var x: int = int(Js.arrotonda(cam.vw / 2.0))
		p.ptext("COMBO", x, y - 14, {"f": "p", "c": "#ffd23f" if combo["mine"] else "#ff8a8a"})
		p.ptext(combo["txt"], x, y, {"f": "P", "c": "#ffffff"})


## PWA: heroFrost(p,x,y). Il ghiaccio ai piedi di chi e' congelato: sparisce man mano che il gelo passa.
static func brina(p: Pittore, q: GiocatoreSim, x: int, y: int) -> void:
	if q.frz == null or not (float(q.frz) > 0.0):
		return
	var k: float = minf(1.0, float(q.frz) / Superpoteri.ICE_T)
	var w: int = int(Js.arrotonda(4.0 + 5.0 * k))
	p.px(x - w, y - 2, 2 * w + 1, 3, "#7fd0ff")
	p.px(x - w + 1, y - 3, 2 * w - 1, 1, "#d8f4ff")
	if k > 0.5:
		p.px(x - w + 1, y - 5, 2, 2, "#d8f4ff")
		p.px(x + w - 2, y - 4, 2, 2, "#bfe6ff")
