extends Collaudo
## Identità della build (app/build.gd): i campi del file della pipeline sostituiscono i valori di riserva, e un file rovinato non fa partire l'app con valori strani.

const BuildScript: GDScript = preload("res://app/build.gd")


func area() -> String:
	return "app"


func test_senza_file_si_usano_i_valori_di_riserva() -> void:
	var r: Dictionary = BuildScript.completa({}, "0.1.0", "Linux", "debug")
	uguale("versione", "0.1.0", r["versione"])
	uguale("commit", "locale", r["commit"])
	uguale("ramo", "locale", r["ramo"])
	uguale("piattaforma", "Linux", r["piattaforma"])
	uguale("tipo", "debug", r["tipo"])


func test_il_file_della_pipeline_ha_la_precedenza() -> void:
	var r: Dictionary = BuildScript.completa({"versione": "1.2.3", "commit": "a1b2c3d4e5f6", "ramo": "main", "data": "2026-11-28", "piattaforma": "Android", "tipo": "release"}, "0.1.0", "Linux", "debug")
	uguale("versione", "1.2.3", r["versione"])
	uguale("commit", "a1b2c3d4e5f6", r["commit"])
	uguale("piattaforma", "Android", r["piattaforma"])
	uguale("tipo", "release", r["tipo"])


func test_campi_rovinati_si_scartano() -> void:
	var r: Dictionary = BuildScript.completa({"versione": 5, "commit": "", "ramo": null, "piattaforma": ["x"]}, "0.1.0", "Linux", "debug")
	uguale("numero al posto del testo: resta la versione del progetto", "0.1.0", r["versione"])
	uguale("testo vuoto: resta «locale»", "locale", r["commit"])
	uguale("null: resta «locale»", "locale", r["ramo"])
	uguale("lista al posto del testo: resta il sistema", "Linux", r["piattaforma"])


func test_file_inesistente_o_non_json() -> void:
	var b: Node = BuildScript.new()
	var r1: Dictionary = b.carica("res://non_esiste.json")
	uguale("file inesistente: valori di riserva", "locale", r1["commit"])
	var tmp: String = "user://prova_build_non_json.json"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string("questo non è JSON {")
	f.close()
	var r2: Dictionary = b.carica(tmp)
	uguale("file non JSON: valori di riserva", "locale", r2["commit"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	b.free()


func test_descrizione_per_la_schermata() -> void:
	var b: Node = BuildScript.new()
	b.info = {"versione": "0.1.0", "commit": "a1b2c3d4e5f6", "piattaforma": "Android", "tipo": "debug"}
	uguale("formato", "v0.1.0 · a1b2c3d · Android · debug", b.descrizione(), "il commit si accorcia a 7 caratteri")
	b.free()
