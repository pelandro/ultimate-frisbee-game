class_name Maturita
extends RefCounted
## Oltre il proprio limite. PWA: talentGrow (30-carriera/14-maturita.js). Ogni estate chi ha raggiunto il limite in meta' delle statistiche puo' veder salire il talento.

const EXT_MAX: int = 2


## PWA: talentGrow(p). Ritorna true se il talento e' salito (e scrive l'avviso).
static func talent_grow(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> bool:
	if int(p.get("ext", 0)) >= EXT_MAX or p["age"] < 21 or p["age"] > 31 or int(p.get("inj", 0)) != 0:
		return false
	var at: int = 0
	for k in Overall.KEYS:
		if p["s"][k] >= Progressione.cap_x(p, k) - 1.0:
			at += 1
	if float(at) < Overall.KEYS.size() / 2.0:
		return false
	var spec_bonus: float = 0.15 if p.get("spec") else 0.0
	var dev: float = float(p["dev"]) if p.get("dev") else 1.0
	var pr: float = 0.07 * dev * (1.0 + 0.12 * sv.staff_lv("fit") + 0.12 * sv.fac_lv("camp") + spec_bonus)
	if ctx.rng.prossimo() >= pr:
		return false
	for k in ["tl", "tf", "tv"]:
		p[k] = mini(99, int(p[k]) + 1)
	p["tal"] = Js.arrotonda(float(int(p["tl"]) + int(p["tf"]) + int(p["tv"])) / 3.0)
	p["ext"] = int(p.get("ext", 0)) + 1
	Notizie.alert_add(sv, "up", "%s ha superato il proprio limite: il suo talento cresce (%d su %d)." % [Notizie.pname(p), p["ext"], EXT_MAX], {"full": p["full"], "seen": true})
	return true
