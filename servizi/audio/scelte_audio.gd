class_name ScelteAudio
extends RefCounted
## Quale file suonare per ogni suono del gioco: la parte «senza audio» del servizio, cosi' si prova da riga di comando. I file li rende tools/audio/rendi-audio.js
## dal buildAudio della PWA (manifest in assets/audio/manifest.json). Le fasce (distanze del lancio, potenze del pubblico) sono quelle rese: il valore richiesto
## dal gioco si porta alla fascia piu' vicina. PWA: AUD.sfx (90-avvio/02-audio-ciclo.js).

const LANCIO_DISTANZE: Array = [0.0, 10.0, 20.0, 31.0]   # metri: da 31 in su la durata del fischio del disco non cresce piu' (0,16 + min(0,34, dist/90))
const GIOIA: Array = [0.25, 0.35, 0.5, 0.66, 0.8, 0.95]
const DELUSIONE: Array = [0.25, 0.4, 0.55, 0.75]
const APPLAUSO: Array = [0.12, 0.2, 0.3, 0.45, 0.6]
## Effetti che in uno stadio piccolo (livello del tifo sotto il 2) non si sentono (AUD.sfx: «small»).
const MUTI_IN_PICCOLO: Array = ["throw", "pull", "slap", "drop", "dive"]


## Il valore della lista piu' vicino a v.
static func vicino(lista: Array, v: float) -> float:
	var best: float = lista[0]
	for x in lista:
		if absf(float(x) - v) < absf(best - v):
			best = x
	return best


static func _p(p: float) -> String:
	return "%03d" % int(roundf(p * 100.0))


## Nome del file (senza estensione) di un suono con la sua potenza e versione («a» o «b»).
static func pubblico(tipo: String, potenza: float, versione: String) -> String:
	var lista: Array = GIOIA if tipo == "gioia" else (DELUSIONE if tipo == "delusione" else APPLAUSO)
	return "pubblico_%s_%s_%s" % [tipo, _p(vicino(lista, potenza)), versione]


## Il file di un effetto semplice della PWA (SFX): tipo e argomenti come HOOKS.sfx. Stringa vuota se non c'e' un suono.
static func effetto(tipo: String, a: Variant = null, _b: Variant = null) -> String:
	match tipo:
		"throw":   # a = distanza in metri, b = lancio alto
			var d: float = vicino(LANCIO_DISTANZE, float(a if a != null else 0.0))
			return "sfx_lancio_%s_%d" % ["alto" if Js.vero(_b) else "basso", LANCIO_DISTANZE.find(d)]
		"pull":
			return "sfx_pull"
		"catch":
			return "sfx_presa"
		"block":
			return "sfx_blocco"
		"slap":
			return "sfx_schiaffo"
		"drop":
			return "sfx_caduta"
		"dive":
			return "sfx_tuffo"
		"tick":
			return "sfx_tick_2" if (a != null and float(a) > 1.0) else "sfx_tick_1"
		"warn":
			return "sfx_allarme"
		"timing":   # verde, giallo o rosso secondo la qualita'
			var q: float = float(a if a != null else 0.0)
			return "sfx_tempismo_verde" if q >= 0.6 else ("sfx_tempismo_giallo" if q >= 0.25 else "sfx_tempismo_rosso")
		"ui":
			return "sfx_ui"
		"poof":
			return "sfx_fumo_on" if Js.vero(a) else "sfx_fumo_off"
		"whistle":
			return "sfx_fischio"
		"goal":
			return "sfx_meta"
	return ""


## Il file di un evento del tifo (meta, cambio, coro, presa, blocco) a un livello 2-5; vuoto se a quel livello non c'e'.
static func evento_tifo(tipo: String, mia: bool, lv: int) -> String:
	var nome: String = ""
	match tipo:
		"goal":
			nome = "meta_mia" if mia else "meta_loro"
		"turn":
			nome = "cambio_mio" if mia else "cambio_loro"
		"crowd":
			nome = "coro"
		"catch":
			nome = "presa"
		"block":
			nome = "blocco"
	return "" if (nome == "" or lv < 2) else "tifo_%s_%d" % [nome, lv]
