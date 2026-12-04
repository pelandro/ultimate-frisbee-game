class_name EroiAspetto
extends RefCounted
## L'aspetto degli eroi trasformati dei Superpoteri: pelle e capelli, grandezza, testa. PWA: HERO_LOOK, HERO_HIDE, heroVis, heroLook, heroScale, heroTop (20-ui/20-superpoteri.js).
## La grafica legge lo stato del motore e non lo modifica.

const HERO_LOOK: Dictionary = {
	"lupo": {"skin": "#6e5f50", "hair": "#3f342b", "style": 4, "band": null, "beard": 0}, "giraffa": {"skin": "#e9b44c", "hair": "#9a5a1e", "style": 4, "band": null, "beard": 0},
	"polpo": {"skin": "#b25fe0", "hair": "#7a35a8", "style": 4, "band": null, "beard": 0}, "tele": {}, "clone": {},
	"ghiaccio": {"skin": "#a9dcff", "hair": "#f4f8ff", "style": 4, "band": null, "beard": 0}, "mietitore": {"skin": "#e9e4d2", "hair": "#1e1629", "style": 4, "band": null, "beard": 0},
	"vento": {"hair": "#eef8ff", "band": null}, "tempo": {"hair": "#f2f2f2", "band": null, "beard": 0},
}
const HERO_HIDE: float = 0.12   # la figura cambia solo quando la bomba di fumo e' gia' abbastanza densa da coprire l'omino


static func _num(v: Variant) -> float:
	return float(v) if (v is float or v is int) else 0.0


## PWA: heroVis(p). Trasformato, e il fumo lo ha gia' coperto.
static func visibile(g: StatoPartita, q: GiocatoreSim) -> bool:
	if not g.draft_eroi.is_empty():
		return g.hero_on and q.hero != null
	if not g.hero_on or q.hero == null or _num(q.hx) <= 0.0:
		return false
	var durata: float = _num(q.hxd) if _num(q.hxd) > 0.0 else float(Superpoteri.HERO[q.hero]["dur"])
	return durata - _num(q.hx) >= HERO_HIDE


## Chi va ridisegnato a ogni fotogramma: la testa si muove, o l'aspetto cambia (gelo, copie).
static func animato(g: StatoPartita, q: GiocatoreSim) -> bool:
	return g.hero_on and (visibile(g, q) or _num(q.frz) > 0.0 or Js.vero(q.ice) or Js.vero(q.shade))


## PWA: heroLook(p). Aspetto dell'eroe trasformato; chi e' congelato dallo stregone ha la pelle azzurra.
static func aspetto(g: StatoPartita, q: GiocatoreSim, base: Dictionary) -> Dictionary:
	var h: String = str(testa(g, q)) if visibile(g, q) else ""
	if h == "chimera":
		h = "lupo"
	var gelo: bool = _num(q.frz) > 0.0 or Js.vero(q.ice)
	var ombra: bool = Js.vero(q.shade)
	if h == "" and not gelo and not ombra:
		return base
	var a: Dictionary = base.duplicate()
	if h != "":
		a.merge(HERO_LOOK[h], true)
	if gelo:
		a["skin"] = "#bfe6ff"
	if ombra:
		a["skin"] = "#4a3d5c"
		a["hair"] = "#1e1629"
	return a


## PWA: heroScale(p). Gli eroi sono un po' piu' grandi, il lupo mannaro trasformato molto di piu'.
static func scala(g: StatoPartita, q: GiocatoreSim) -> float:
	if not g.hero_on or q.hero == null:
		return 1.0
	return 1.4 if (visibile(g, q) and testa(g, q) in ["lupo", "chimera"]) else 1.15


## PWA: heroTop(p). Il nome sta sopra il collo della giraffa, il cervello o le orecchie.
static func sopra(g: StatoPartita, q: GiocatoreSim) -> int:
	if not visibile(g, q):
		return 0
	return 18 if q.hero == "giraffa" else (8 if q.hero == "tele" else (4 if q.hero == "lupo" else 0))


static func testa(g: StatoPartita, q: GiocatoreSim) -> Variant:
	if not g.draft_eroi.is_empty() and g.cmb[q.t] != null:
		var combo: String = g.cmb[q.t]["k"]
		if combo == "lupo+polpo" and q.hero in ["lupo", "polpo"]:
			return "chimera"
		if combo == "clone+lupo" and q.hero == "clone":
			return "lupo"
	return q.hero
