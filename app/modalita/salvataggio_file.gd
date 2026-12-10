class_name SalvataggioFile
extends RefCounted
## Esportare e importare i salvataggi con un file, per cambiare dispositivo. PWA: exportSave, readSaveBackup, importSave (50-schermate/04-club.js).
## Nel file: la carriera aperta, tutti gli slot e le altre modalita' (Ultimate Team contro il computer, Real player, Superpoteri, torneo, allenamento),
## come nella PWA. Il profilo online e le impostazioni restano sul dispositivo. I file della PWA non si importano (decisione di progetto).
## Il file e' un involucro di `Salvataggi` (impronta SHA-256) di tipo «esportazione»: docs/CONTRATTI.md, Salvataggi.

const TIPO: String = "esportazione"
const VERSIONE: int = 1
const NOME: String = "pixel-ultimate-backup.json"
const MASSIMO_BYTE: int = 20000000   # un file piu' grande non e' un nostro backup
const NON_VALIDO: String = "File non valido o incompatibile con questa versione."


## Le modalita' oltre alla carriera: [chiave nel file, nome per il giocatore, percorso, versione]. PWA: backupExtras.
static func _altre() -> Array:
	return [
		["ut", "Ultimate Team contro l’IA", ArchivioUt.percorso(ArchivioUt.TIPO_COMPUTER), UltimateTeam.UT_SAVE_V],
		["ut_real", "Collezione sfide online", ArchivioUt.percorso(ArchivioUt.TIPO_REAL), UltimateTeam.UT_SAVE_V],
		["ut_eroi", "Superpoteri", ArchivioUt.percorso(ArchivioUt.TIPO_EROI), ArchivioUt.VERSIONE_EROI],
		[ArchivioUt.TIPO_COSMETICI, "Skin e gemme", ArchivioUt.percorso(ArchivioUt.TIPO_COSMETICI), ArchivioUt.VERSIONE_COSMETICI],
		["torneo", "Torneo", Torneo.percorso, Torneo.SALVATAGGIO_V],
		["progressi", "Allenamento", Allenamento.percorso, Allenamento.SALVATAGGIO_V],
	]


## Scrive il file di backup in `percorso`. Ritorna OK o l'errore.
static func esporta(percorso: String) -> Error:
	if not CarrieraApp.attiva():
		return ERR_UNCONFIGURED
	UtApp.salva()
	var slot: Dictionary = {}
	for n in range(1, ArchivioCarriera.SLOT + 1):
		if n == CarrieraApp.slot:
			slot[str(n)] = CarrieraApp.sv.d
		elif ArchivioCarriera.esiste(n):
			var c: Dictionary = ArchivioCarriera.carica(n)
			if c["ok"]:
				slot[str(n)] = (c["stato"] as StatoCarriera).d
	var altre: Dictionary = {}
	for a in _altre():
		var r: Dictionary = Salvataggi.leggi(a[0], a[2], a[3])
		if r["ok"]:
			altre[a[0]] = {"v": a[3], "dati": r["contenuto"]}
	var contenuto: Dictionary = {"carriera_v": StatoCarriera.SALVATAGGIO_V, "slot": CarrieraApp.slot, "slots": slot, "altre": altre}
	return Salvataggi.scrivi(TIPO, percorso, contenuto, VERSIONE)


## Legge e controlla un file di backup senza scrivere nulla nei salvataggi. Ritorna {ok, errore, slot, slots: {n: StatoCarriera}, altre: {chiave: dati}}.
static func leggi(percorso: String) -> Dictionary:
	var no: Dictionary = {"ok": false, "errore": NON_VALIDO, "slot": 0, "slots": {}, "altre": {}}
	# il percorso scelto sul telefono e' un indirizzo content://: si legge e si lavora su una copia
	var f: FileAccess = FileAccess.open(percorso, FileAccess.READ)
	if f == null or f.get_length() > MASSIMO_BYTE:
		return no
	var testo: String = f.get_as_text()
	f.close()
	var copia: String = Condivisione.cartella + "importato.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Condivisione.cartella))
	var w: FileAccess = FileAccess.open(copia, FileAccess.WRITE)
	if w == null:
		return no
	w.store_string(testo)
	w.close()
	var r: Dictionary = Salvataggi.leggi(TIPO, copia, VERSIONE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copia))
	if not r["ok"] or r["origine"] != "principale" or not (r["contenuto"] is Dictionary):
		return no
	return _controlla(Js.interi(r["contenuto"]), no)


static func _controlla(d: Dictionary, no: Dictionary) -> Dictionary:
	if not (d.get("slots") is Dictionary) or not (d.get("slot") is int) or not (d.get("carriera_v") is int) or d["carriera_v"] > StatoCarriera.SALVATAGGIO_V:
		return no
	var slots: Dictionary = {}
	for k in d["slots"]:
		if not ["1", "2", "3"].has(str(k)):
			return no
		var c: Dictionary = ArchivioCarriera.stato_da_file(d["slots"][k], d["carriera_v"])
		if not c["ok"]:
			return no
		slots[int(str(k))] = c["stato"]
	if not slots.has(d["slot"]):
		return no
	var altre: Dictionary = {}
	for a in _altre():
		var voce: Variant = d.get("altre", {}).get(a[0])
		if voce == null:
			continue
		if not (voce is Dictionary) or not (voce.get("v") is int) or voce["v"] > a[3] or voce["v"] < 1 or not _forma_altra(a[0], voce.get("dati")):
			return no
		altre[a[0]] = voce
	return {"ok": true, "errore": "", "slot": d["slot"], "slots": slots, "altre": altre}


static func _forma_altra(chiave: String, d: Variant) -> bool:
	if not (d is Dictionary):
		return false
	match chiave:
		"torneo":
			return d.get("rounds") is Array and d.get("team") is String
		"progressi":
			return d.get("best") is Dictionary
		ArchivioUt.TIPO_COSMETICI:
			return d.get("skin_own") is Array and d.get("gemme") is int and d.get("kit") is Dictionary
		"ut_eroi":
			return true
	return d.get("col") is Array


## I nomi delle altre modalita' presenti nel file.
static func nomi_altre(backup: Dictionary) -> Array:
	return _altre().filter(func(a: Array) -> bool: return backup["altre"].has(a[0])).map(func(a: Array) -> String: return a[1])


## Importa nello slot `destinazione` la carriera che era aperta quando si e' esportato; `tutti` = ogni slot del file nel suo posto.
## Ritorna l'errore ("" se riuscito). Le carriere sostituite restano tra le copie precedenti dello slot. PWA: importSave.
static func importa(backup: Dictionary, destinazione: int, tutti: bool, anche_altre: bool) -> String:
	if not backup.get("ok", false):
		return NON_VALIDO
	if tutti:
		destinazione = backup["slot"]
	if destinazione < 1 or destinazione > ArchivioCarriera.SLOT:
		return NON_VALIDO
	var da_scrivere: Dictionary = {}
	if tutti:
		da_scrivere.assign(backup["slots"])
	else:
		da_scrivere[destinazione] = backup["slots"][backup["slot"]]
	var fallito: String = "Import non riuscito. Controlla il file e lo spazio disponibile."
	for n in da_scrivere:
		if ArchivioCarriera.salva(da_scrivere[n], n) != OK:
			return fallito
	if anche_altre:
		for a in _altre():
			if backup["altre"].has(a[0]):
				var voce: Dictionary = backup["altre"][a[0]]
				if Salvataggi.scrivi(a[0], a[2], voce["dati"], voce["v"]) != OK:
					return fallito
		UtApp.chiudi()   # la squadra in memoria non deve riscrivere quella importata
		Torneo.carica()
		Allenamento.carica()
	CarrieraApp.chiudi()
	var aperta: Dictionary = CarrieraApp.apri(destinazione)
	return "" if aperta["ok"] else fallito
