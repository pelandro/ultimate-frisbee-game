extends SceneTree
## Confronto riproducibile con Godot headless, su una carriera di stagione 1.
## Uso: godot --headless --script tools/diagnostica/audit-overall.gd -- /tmp/overall.json

var gruppi: Dictionary = {}
const SEME: String = "audit-overall"

func registra(lega: String, club: String, rosa: Array) -> void:
	var righe: Array = []
	for p: Dictionary in rosa:
		righe.append([p.get("full", p.get("n")), Overall.role_r(p), Overall.pos_of(p), bool(p.get("gen", false)), Overall.ovr(p), Overall.ovr_x(p), p["s"], p.get("age"), p.get("trait")])
	gruppi[lega + "|" + club] = [Potenza.roster_power(rosa), Potenza.roster_level(rosa), righe]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Indicare il percorso del file JSON del confronto.")
		quit(2)
		return
	for club: String in Dati.italia()["team"]:
		registra("IT-" + str(Dati.italia()["team"][club]["series"]), club, Italia.rosa_avversaria(club, SEME))
	for club: String in ClubUsa.team():
		registra(Mondo.club_lega(club), club, RoseUsa.us_roster(club, SEME, {}, 1))
	for club: String in FormatiLeghe.names():
		registra(Mondo.club_lega(club), club, RoseLega.ln_roster(club, SEME, {}, 1))
	for r: Array in Dati.europa()["clubs"]:
		registra("EUCF-virtuale", r[0], GenerazioneRose.make_roster(r[2], SEME + "|" + str(r[0])))
	var stelle: Array = []
	for r: Array in RevisioneOvr.stelle_mercato():
		stelle.append(GiocatoriVeri.star_player(r, Rng.da_testo(SEME + str(r[0])), 1))
	registra("mercato", "stelle", stelle)
	var catalogo: Array = []
	for r: Dictionary in CarteUt.catalogo():
		catalogo.append(r["c"])
	registra("UT", "catalogo", catalogo)
	for lv: int in [25, 35, 45, 55, 65, 75, 85, 95, 99]:
		var rosa: Array = []
		for i: int in 360:
			rosa.append(GiocatoriGenerati.gen_player(lv, 19, "%s|%d" % [SEME, i], -1, ["", "US", "UW", "IW", "DE"][i % 5]))
		registra("generazione", str(lv), rosa)
	for ruolo: String in ["H", "C", "D", "B"]:
		var schede: Array = []
		for lv: int in range(25, 100):
			for i: int in 12:
				var p: Dictionary = GiocatoriVeri.us_card("Test", "%d-%d" % [lv, i], 24, ruolo, lv, Rng.da_testo(SEME + str(i)))
				schede.append(p)
		registra("calibrazione", ruolo, schede)
	for ruolo: String in ["H", "C", "D"]:
		var schede: Array = []
		for lv: int in range(25, 100):
			for i: int in 12:
				schede.append(CarteUt.ut_player(ruolo, lv, Rng.da_testo(SEME + str(i))))
		registra("carte-generate", ruolo, schede)
	for lv: int in [30, 45, 60, 75, 90, 99]:
		var rosa: Array = []
		for i: int in 100:
			rosa.append_array(GenerazioneRose.make_roster(lv, "%s|%d" % [SEME, i]))
		registra("squadre-generate", str(lv), rosa)
	var out: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	if out == null:
		printerr("Impossibile scrivere il confronto in " + args[0])
		quit(2)
		return
	out.store_string(JSON.stringify(gruppi))
	out.close()
	quit()
