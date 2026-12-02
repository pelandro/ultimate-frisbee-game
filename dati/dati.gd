class_name Dati
extends RefCounted
## Accesso in sola lettura ai dati del gioco (dati/json/), esportati dalla PWA da tools/dati/esporta-dati-pwa.js.
## Livello «dati»: lo possono leggere motore e dominio. Ogni tabella si carica una volta sola.
## I decimali arrivano come «f:<bit esadecimali>» (il lettore JSON di Godot sbaglia l'ultimo bit in un caso su cinque) e qui si ricostruiscono esatti;
## gli interi diventano int. Attenzione: un dato intero diviso per un intero da' una divisione intera (docs/GUIDA-PORTING.md, regola 1).

static var _cache: Dictionary = {}


## La tabella dati/json/<nome>.json (la parte «dati»), decodificata.
static func tabella(nome: String) -> Dictionary:
	if not _cache.has(nome):
		var testo: String = FileAccess.get_file_as_string("res://dati/json/%s.json" % nome)
		var json: JSON = JSON.new()
		if testo.is_empty() or json.parse(testo) != OK:
			push_error("Dati: tabella non leggibile: " + nome)
			return {}
		_cache[nome] = decodifica((json.data as Dictionary)["dati"], true)
	return _cache[nome]


## Nomi, colori e aspetti per generare i giocatori (NAME_POOL, HAIR_COLORS, SKIN_TONES, LOOKS della PWA).
static func generazione() -> Dictionary:
	return tabella("generazione")


## Campionato italiano: serie (club per serie), team (serie, rank, power), real (rose vere, gia' unite alla revisione Overall 2026).
static func italia() -> Dictionary:
	return tabella("italia")


## Campionato USA e USA Women: club (US_RAW, UW_CLUBS), conference, rose (UW_ROSTERS, US_CORE, US_ROSTER_ADD), eta', premi e storia dell'UFA, reputazione, giocatori delle stelle.
static func usa() -> Dictionary:
	return tabella("usa")


## Leghe europee (Belgio, Francia, Germania, Regno Unito, Italia Women e le Women di ognuna): formati (LN_DEF), club (LN_CL), giocatori (LN_PL e integrazioni), rose aggiunte.
static func leghe() -> Dictionary:
	return tabella("leghe")


## La revisione Overall 2026 delle rose (foglio, modifiche volute, scarti di club, ritocchi dai tornei, eta' verificate e stimate): serve alle rose dei club USA ed europei.
static func ovr() -> Dictionary:
	return tabella("ovr")


## EUCF: i club di fuori campionato, i posti per paese, i premi.
static func europa() -> Dictionary:
	return tabella("europa")


## I ritratti dei giocatori veri: {cols, names (nome|cognome senza accenti, nell'ordine degli sprite), club (indice della maglia di ogni squadra), shirt (maglia e spalline)}. Il foglio e' assets/immagini/ritratti.png.
static func ritratti() -> Dictionary:
	return tabella("ritratti")


## I giocatori internazionali veri del mercato (STARS): [cognome, nome, eta' nel 2026, ruolo, Overall, squadra, tratto, 1 se l'eta' e' verificata].
static func stelle() -> Array:
	return tabella("stelle")["stars"]


## La tabella appena analizzata è privata. Gli altri chiamanti ricevono una copia.
static func decodifica(x: Variant, in_sede: bool = false) -> Variant:
	if x is String and (x as String).begins_with("f:"):
		return da_bit(x.substr(2))
	if x is float:
		return int(x)   # nei file restano numeri solo gli interi
	if x is Array:
		var a: Array = x if in_sede else []
		if not in_sede:
			a.resize(x.size())
		for i in x.size():
			a[i] = decodifica(x[i], in_sede)
		return a
	if x is Dictionary:
		var d: Dictionary = x if in_sede else {}
		for k in x:
			d[k] = decodifica(x[k], in_sede)
		return d
	return x


static func da_bit(esadecimale: String) -> float:
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	for i in 8:
		b[7 - i] = esadecimale.substr(i * 2, 2).hex_to_int()
	return b.decode_double(0)
