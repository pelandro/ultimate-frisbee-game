class_name MisuraPose
extends RefCounted
## Contatori delle texture degli omini durante una sessione diagnostica.

var _hit: int = 0
var _miss: int = 0
var _create: int = 0
var _espulse: int = 0
var _disegno_us: int = 0
var _raster_e_texture_us: int = 0


func ricerca(trovata: bool) -> void:
	_hit += int(trovata)
	_miss += int(not trovata)


func registra(inizio: int, raster: int, creata: bool, espulsa: bool) -> void:
	_disegno_us += raster - inizio
	_raster_e_texture_us += Time.get_ticks_usec() - raster
	_create += int(creata)
	_espulse += int(espulsa)


func contatori() -> Dictionary:
	return {"cache_hit": _hit, "cache_miss": _miss, "texture_create": _create,
		"pose_espulse": _espulse, "disegno_pose_us": _disegno_us, "raster_e_texture_us": _raster_e_texture_us}
