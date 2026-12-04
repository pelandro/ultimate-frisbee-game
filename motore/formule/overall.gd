class_name Overall
extends RefCounted
## Le 12 statistiche e l'Overall per ruolo.
## PWA: KEYS e SHOW (10-sim/01-nucleo.js), ROLE_W, rate, roleR, posOf, ovrX, ovr, POS_NAME (10-sim/02-overall-tratti.js).

## lan Lancio, buc Buco, spa Sparo, dif Difesa, sal Salto, sca Scatto, tuf Tuffo, vel Velocita', vis Visione, res Resistenza, pre Presa, agi Agilita'
const KEYS: Array[String] = ["lan", "buc", "spa", "dif", "sal", "sca", "tuf", "vel", "vis", "res", "pre", "agi"]
## ordine di visualizzazione
const SHOW: Array[String] = ["lan", "buc", "spa", "pre", "dif", "sal", "sca", "agi", "tuf", "vel", "res", "vis"]
## Pesi per ruolo (sommano 1). L'ORDINE delle chiavi e' quello della PWA: la somma in virgola mobile si fa nello stesso ordine.
const ROLE_W: Dictionary = {
	"H": {"lan": 0.22, "buc": 0.12, "spa": 0.10, "vis": 0.10, "pre": 0.07, "agi": 0.07, "sca": 0.06, "vel": 0.05, "res": 0.03, "dif": 0.10, "sal": 0.05, "tuf": 0.03},
	"C": {"pre": 0.14, "vel": 0.13, "sca": 0.13, "agi": 0.12, "sal": 0.13, "res": 0.04, "vis": 0.04, "lan": 0.07, "tuf": 0.05, "dif": 0.12, "buc": 0.02, "spa": 0.01},
	"D": {"dif": 0.30, "vel": 0.12, "agi": 0.13, "sal": 0.13, "tuf": 0.09, "sca": 0.10, "res": 0.04, "vis": 0.05, "pre": 0.04},
}
## PWA: LBL (20-ui/01-base-camera.js). I nomi delle dodici statistiche.
const LBL: Dictionary = {"lan": "Lancio", "buc": "Buco", "spa": "Sparo", "pre": "Presa", "dif": "Difesa", "sal": "Salto", "sca": "Scatto", "agi": "Agilità", "tuf": "Tuffo", "vel": "Velocità", "res": "Resistenza", "vis": "Visione"}
const POS_NAME: Dictionary = {"H": "Handler", "C": "Cutter", "D": "Defender"}


## PWA: rate (02-overall-tratti.js)
static func rate(st: Dictionary, r: String) -> float:
	var w: Dictionary = ROLE_W[r]
	var t: float = 0.0
	for k in w:
		t += w[k] * st[k]
	return t


## PWA: roleR = x.role || x.r || 'C'
static func role_r(x: Dictionary) -> String:
	var a: String = str(x.get("role", "")) if x.get("role") != null else ""
	if not a.is_empty():
		return a
	var b: String = str(x.get("r", "")) if x.get("r") != null else ""
	return b if not b.is_empty() else "C"


## PWA: posOf = x.pos || (rate D >= rate del ruolo + 2 ? 'D' : ruolo). Ruolo in cui rende di piu'.
static func pos_of(x: Dictionary) -> String:
	var p: Variant = x.get("pos")
	if p != null and str(p) != "":
		return str(p)
	var s: Dictionary = x["s"]
	return "D" if rate(s, "D") >= rate(s, role_r(x)) + 2 else role_r(x)


## Valuta anche gli scarti di un profilo: prima dei limiti, uno spostamento
## uguale su tutti gli attributi sposta il risultato dello stesso valore.
static func valuta(st: Dictionary, ruolo: String) -> float:
	return maxf(rate(st, ruolo), rate(st, "D"))


## PWA: ovrX = Overall con i decimali nel ruolo migliore (il proprio o difensore)
static func ovr_x(x: Dictionary) -> float:
	return valuta(x["s"], role_r(x))


## PWA: ovr = Math.round(ovrX)
static func ovr(p: Dictionary) -> int:
	return int(Js.arrotonda(ovr_x(p)))
