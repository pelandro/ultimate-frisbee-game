class_name InvasioneCampo
extends RefCounted
## Una sola estrazione per partita in casa, separata dal caso della simulazione.

var chiave: String
var pronto: bool = false


func _init(sv: StatoCarriera, stadio: Dictionary, gara: String) -> void:
	chiave = "%s|%d|%d|%s|%s" % [sv.team, sv.season, sv.int0("played"), sv.event, gara]
	if str(stadio.get("home", "")) != sv.team or sv.ottieni("invasione", "") == chiave:
		return
	var probabilita: float = probabilita_invasione(Tifosi.fans_of(sv), sv.fac_lv("stad"))
	pronto = probabilita > 0.0 and Rng.new(Js.hash_str("invasione|" + chiave)).prossimo() < probabilita


static func probabilita_invasione(tifosi: float, tribune: int) -> float:
	if tifosi <= 60.0 or tribune < 3:
		return 0.0
	return lerpf(1.0 / 40.0, 1.0 / 15.0, clampf((tifosi - 60.0) / 40.0, 0.0, 1.0))


func entra(g: StatoPartita) -> bool:
	return pronto and g.tick >= 5.0 and g.mode == "play" and not g.paused and not g.auto and not g.scheme_open and not g.zoom_hold \
			and g.freeze <= 0.0 and g.walk == null and g.pull == null and g.flight == null and g.holder != null and g.holder.t == 0
