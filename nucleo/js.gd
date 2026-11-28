class_name Js
extends RefCounted
## Aritmetica di JavaScript riprodotta esattamente, per portare il codice della PWA senza cambiare i risultati
## (docs/PIANO-MIGRAZIONE-GODOT.md, Appendice A). Gli interi di GDScript sono a 64 bit: qui si rifanno a mano gli
## arrotondamenti a 32 bit che JavaScript fa da solo con |0, >>>, Math.imul.

const DUE_32: int = 4294967296


## ToInt32 di JavaScript (x|0) per un intero: tiene i 32 bit bassi, con segno.
static func int32(x: int) -> int:
	x = x & 0xFFFFFFFF
	return x - DUE_32 if x >= 0x80000000 else x


## ToUint32 (x>>>0).
static func uint32(x: int) -> int:
	return x & 0xFFFFFFFF


## Scorrimento senza segno a destra (x>>>n).
static func urshift(x: int, n: int) -> int:
	return (x & 0xFFFFFFFF) >> n


## Math.imul: prodotto a 32 bit con segno. Si moltiplica a pezzi di 16 bit per non superare i 64 bit.
static func imul(a: int, b: int) -> int:
	var ah: int = (a >> 16) & 0xFFFF
	var al: int = a & 0xFFFF
	var bh: int = (b >> 16) & 0xFFFF
	var bl: int = b & 0xFFFF
	return int32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16))


## Math.round: il piu' vicino, e a parita' verso +infinito (-2.5 -> -2). round() di Godot va lontano dallo zero (-2.5 -> -3).
## Restituisce un decimale come JavaScript; il chiamante converte con int() quando serve un intero.
static func arrotonda(x: float) -> float:
	var r: float = floorf(x)
	return r + 1.0 if x - r >= 0.5 else r


## hashStr della PWA (11-progressione.js): h = (h*31 + codice)|0 sulle unita' UTF-16, poi valore assoluto.
## Le unita' UTF-16 contano: un carattere fuori dal piano base (un'emoji) vale due unita', come in charCodeAt.
static func hash_str(s: String) -> int:
	var h: int = 0
	var buf: PackedByteArray = s.to_utf16_buffer()
	for i in range(0, buf.size(), 2):
		h = int32(h * 31 + buf.decode_u16(i))
	return absi(h)


## Array.prototype.sort con comparatore: ORDINAMENTO STABILE (a parita' resta l'ordine di partenza), come in JavaScript.
## sort_custom di Godot non e' stabile: con valori uguali l'ordine cambierebbe e con lui i risultati (rose, classifiche).
## `confronta(a, b)` restituisce un numero come in JavaScript: negativo = a prima di b.
static func ordina_stabile(lista: Array, confronta: Callable) -> Array:
	var a: Array = lista.duplicate()
	var tmp: Array = []
	tmp.resize(a.size())
	var larghezza: int = 1
	var n: int = a.size()
	while larghezza < n:
		var inizio: int = 0
		while inizio < n:
			var meta: int = mini(inizio + larghezza, n)
			var fine: int = mini(inizio + 2 * larghezza, n)
			var i: int = inizio
			var j: int = meta
			var k: int = inizio
			while i < meta and j < fine:
				if float(confronta.call(a[j], a[i])) < 0.0:   # solo se il secondo va strettamente prima: a parita' vince il primo (stabile)
					tmp[k] = a[j]
					j += 1
				else:
					tmp[k] = a[i]
					i += 1
				k += 1
			while i < meta:
				tmp[k] = a[i]
				i += 1
				k += 1
			while j < fine:
				tmp[k] = a[j]
				j += 1
				k += 1
			inizio += 2 * larghezza
		var s: Array = a
		a = tmp
		tmp = s
		larghezza *= 2
	return a
