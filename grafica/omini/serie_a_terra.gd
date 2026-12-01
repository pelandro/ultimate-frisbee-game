class_name SerieATerra
extends RefCounted
## Gli indicatori delle serie a livello del prato: la stella sotto chi e' in serie di lancio (arancione se positiva, azzurra se negativa) e, per la serie
## atletica, il cerchio arancione da fermo o la scia dietro chi corre. PWA: drawAthStreak, drawThrowStreak, drawStreakTrail (20-ui/02b-serie-atletica.js).

const STREAK_RUN_SPEED: float = 1.4
const STREAK_ATH: Array[String] = ["#763829", "#ff9650", "#ffe09a"]
const STREAK_STAR: Array = [[0, -7], [3, -2], [11, -2], [5, 1], [7, 6], [0, 3], [-7, 6], [-5, 1], [-11, -2], [-3, -2]]


## Quali indicatori ha un giocatore che non esulta e non e' il clone (null: nessuno): [serie atletica, lancio positivo, lancio negativo]. PWA: la condizione in drawPlayers.
static func stato(s: MatchSim, q: GiocatoreSim) -> Variant:
	if q.dv != null:
		return null
	var atletico: bool = s.atl.ath_bonus(q) > 0.0
	return [atletico, q.hot, q.cold] if (atletico or q.hot or q.cold) else null


## Disegna gli indicatori di `serie` (vedi stato) sotto i piedi in (x, y): la scia segue la corsa, quindi la posa cambia a ogni passo.
static func disegna(p: Pittore, serie: Array, x: int, y: int, q: GiocatoreSim, ph: float) -> void:
	var tira: bool = serie[1] or serie[2]
	if serie[0]:
		atletica(p, x, y, q.vx, q.vy, ph, tira)
	if tira:
		lancio(p, x, y, serie[1])


## PWA: drawAthStreak(p,x,y,speed,together). `ph` e' la fase della corsa; `insieme` quando c'e' anche la stella del lancio.
static func atletica(p: Pittore, x: int, y: int, vx: float, vy: float, ph: float, insieme: bool = false) -> void:
	var speed: float = sqrt(vx * vx + vy * vy)
	if speed >= STREAK_RUN_SPEED:
		_scia(p, x, y, vx / speed, vy / speed, ph)
		return
	var rx: int = 17 if insieme else 14
	var ry: int = 8 if insieme else 5
	var cy: int = y + (5 if insieme else 1)
	p.pring(x, cy, rx, ry, Pittore.OUT, 3)
	p.pring(x, cy, rx, ry, STREAK_ATH[1], 1)


## PWA: drawThrowStreak(x,y,hot).
static func lancio(p: Pittore, x: int, y: int, calda: bool) -> void:
	var colore: String = STREAK_ATH[1] if calda else "#68dcff"
	for tratto in [[Pittore.OUT, 3], [colore, 1]]:
		for i in STREAK_STAR.size():
			var a: Array = STREAK_STAR[i]
			var b: Array = STREAK_STAR[(i + 1) % STREAK_STAR.size()]
			p.pline(x + a[0], y + 5 + a[1], x + b[0], y + 5 + b[1], tratto[0], tratto[1])


static func _scia(p: Pittore, x: int, y: int, ux: float, uy: float, ph: float) -> void:
	for i in 5:
		var scarto: int = 3 if i % 2 != 0 else -2
		var distanza: float = 5.0 + i * 4 + fmod(ph, 2.0)
		var larga: int = maxi(2, 8 - i)
		var cx: int = int(Js.arrotonda(x - ux * distanza - uy * scarto))
		var cy: int = int(Js.arrotonda(y + 2 - uy * distanza + ux * scarto))
		p.px(cx - 1, cy - 1, larga + 2, 3, STREAK_ATH[0])
		p.px(cx, cy, larga, 1, STREAK_ATH[1])
		p.px(cx + larga - 2, cy, 2, 1, STREAK_ATH[2])
