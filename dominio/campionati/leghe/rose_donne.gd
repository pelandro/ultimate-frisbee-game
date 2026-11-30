class_name RoseDonne
extends RefCounted
## Le rose delle leghe femminili (womenRoster, uwRoster): da portare con le leghe Women (tappa M9, passo seguente).

static func women_roster(_club: String, _seed_str: String, _stagione: int) -> Array:
	push_error("RoseDonne: le rose femminili non sono ancora portate")
	return []


## PWA: uwRoster(club,seedStr) (35-usa/02-roster-women.js): da portare con le leghe Women.
static func uw_roster(_club: String, _seed_str: String, _stagione: int) -> Array:
	push_error("RoseDonne: le rose USA Women non sono ancora portate")
	return []
