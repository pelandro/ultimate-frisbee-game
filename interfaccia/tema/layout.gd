class_name Layout
extends RefCounted
## L'impaginazione sicura: i margini dello schermo che il telefono si riserva (notch, angoli arrotondati, indicatore Home) non si usano per i controlli. Vengono dall'area sicura del sistema
## (DisplayServer.get_display_safe_area): su computer e' tutto lo schermo e i margini sono zero. Ogni schermata prende i suoi margini da qui, mai da numeri scritti a mano (CLAUDE.md, «Interfaccia»).
## Le risoluzioni su cui si prova l'impaginazione (tests/integrazione/test_impaginazione.gd) sono in `RISOLUZIONI`.

## Il margine minimo dei contenuti dal bordo dello schermo.
const MARGINE: int = 12
## Le risoluzioni di prova (orizzontale: il gioco e' solo a schermo largo): telefono piccolo (iPhone 8), telefono 16:9, telefono lungo (20:9), tablet 4:3, computer.
const RISOLUZIONI: Array = [Vector2i(667, 375), Vector2i(844, 390), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(1280, 720)]

## Per le prove: margini finti al posto di quelli del sistema (vuoto = quelli veri).
static var forzati: Dictionary = {}


## I margini sicuri in pixel dello schermo: {left, top, right, bottom}.
static func sicuri() -> Dictionary:
	if not forzati.is_empty():
		return forzati
	var out: Dictionary = {"left": 0, "top": 0, "right": 0, "bottom": 0}
	var area: Rect2i = DisplayServer.get_display_safe_area()
	var schermo: Rect2i = DisplayServer.screen_get_usable_rect()
	if area.size.x <= 0 or schermo.size.x <= 0:
		return out
	out["left"] = maxi(0, area.position.x - schermo.position.x)
	out["top"] = maxi(0, area.position.y - schermo.position.y)
	out["right"] = maxi(0, (schermo.position.x + schermo.size.x) - (area.position.x + area.size.x))
	out["bottom"] = maxi(0, (schermo.position.y + schermo.size.y) - (area.position.y + area.size.y))
	return out


## Il margine di un lato di una schermata: quello minimo piu' la parte che il telefono si riserva.
static func margine(lato: String) -> int:
	return MARGINE + int(sicuri().get(lato, 0))


## Applica i margini sicuri a un MarginContainer.
static func applica(m: MarginContainer) -> void:
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, margine(lato))
