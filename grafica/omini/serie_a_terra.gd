class_name SerieATerra
extends RefCounted
## Gli indicatori delle serie a livello del prato, uno per tipo cosi' non si confondono: la serie di lancio e' il CERCHIO sotto i piedi (arancione se positiva,
## azzurro se negativa), la serie atletica sono le LINEETTE che si muovono dietro chi corre (e niente altro). Nella PWA c'erano la stella e, da fermi,
## un cerchio arancione per la serie atletica: scelta voluta dell'app (docs/DIFFERENZE-NOTE.md). Il resto viene da drawAthStreak, drawThrowStreak,
## drawStreakTrail (20-ui/02b-serie-atletica.js).

const STREAK_RUN_SPEED: float = 1.4
const STREAK_ATH: Array[String] = ["#763829", "#ff9650", "#ffe09a"]
const STREAK_FREDDA: String = "#68dcff"


## Quali indicatori ha un giocatore che non esulta e non e' il clone (null: nessuno): [serie atletica, lancio positivo, lancio negativo]. PWA: la condizione in drawPlayers.
static func stato(s: MatchSim, q: GiocatoreSim) -> Variant:
	if q.dv != null:
		return null
	var atletico: bool = s.atl.ath_bonus(q) > 0.0
	return [atletico, q.hot, q.cold] if (atletico or q.hot or q.cold) else null


## Disegna gli indicatori di `serie` (vedi stato) sotto i piedi in (x, y): le lineette seguono la corsa, quindi la posa cambia a ogni passo.
static func disegna(p: Pittore, serie: Array, x: int, y: int, q: GiocatoreSim, ph: float) -> void:
	if serie[0]:
		atletica(p, x, y, q.vx, q.vy, ph)
	if serie[1] or serie[2]:
		lancio(p, x, y, serie[1])


## Serie atletica: solo le lineette dietro chi corre. Da fermi non si disegna niente.
static func atletica(p: Pittore, x: int, y: int, vx: float, vy: float, ph: float) -> void:
	var speed: float = sqrt(vx * vx + vy * vy)
	if speed >= STREAK_RUN_SPEED:
		_scia(p, x, y, vx / speed, vy / speed, ph)


## Serie di lancio: il cerchio sotto i piedi, arancione se positiva e azzurro se negativa.
static func lancio(p: Pittore, x: int, y: int, calda: bool) -> void:
	var colore: String = STREAK_ATH[1] if calda else STREAK_FREDDA
	p.pring(x, y + 1, 14, 5, Pittore.OUT, 3)
	p.pring(x, y + 1, 14, 5, colore, 1)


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
