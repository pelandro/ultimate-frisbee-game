class_name Animazioni
extends RefCounted
## «Riduci animazioni»: come la PWA segue l'impostazione del sistema (prefers-reduced-motion), non c'e' un interruttore nel gioco.
## PWA: reduceMotion (90-avvio/01-ciclo-principale.js), pkStill. Windows e macOS lo dicono a Godot; su Android si legge la «scala della durata delle animazioni»
## (0 = «Rimuovi animazioni», lo stesso segnale che usa Chrome). Su iOS Godot non lo riferisce: resta spento (serve un componente nativo).

## Per le prove e le anteprime: -1 = chiedi al sistema, 0 = no, 1 = si'.
static var forzato: int = -1


static func ridotto() -> bool:
	if forzato >= 0:
		return forzato == 1
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		return true
	return _android_senza_animazioni()


static func _android_senza_animazioni() -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var contesto: Variant = runtime.call("getApplicationContext")
	var globali: Variant = JavaClassWrapper.wrap("android.provider.Settings$Global")
	if contesto == null or globali == null:
		return false
	var scala: Variant = globali.getFloat(contesto.getContentResolver(), "animator_duration_scale", 1.0)
	return scala is float and is_zero_approx(scala)
