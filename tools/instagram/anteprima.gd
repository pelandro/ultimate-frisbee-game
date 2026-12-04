extends Node
## Argomenti dopo --: codice lega, chiave del club, cartella di destinazione.

class PittoreStemma extends Pittore:
	var immagine_stemma: Image = Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)

	func _init() -> void:
		super(null)

	func rett(x: float, y: float, w: float, h: float, colore: Color) -> void:
		immagine_stemma.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), colore)


func _ready() -> void:
	var arg: PackedStringArray = OS.get_cmdline_user_args()
	if arg.size() != 3 or not SchermataPartitaVeloce.LEGHE_ORDINE.has(arg[0]) or not SchermataPartitaVeloce.club(arg[0]).has(arg[1]):
		printerr("Specificare lega, chiave esatta del club e cartella di destinazione.")
		get_tree().quit(1)
		return

	var lega: String = arg[0]
	var club: String = arg[1]
	var cartella: String = arg[2]
	var rosa: Array = Js.ordina_stabile(SchermataCarrieraSquadra.rosa_anteprima(lega, club), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var righe: Array = []
	for p: Dictionary in rosa:
		righe.append({
			"nome": str(p["label"]) if Js.vero(p.get("label")) else str(p["n"]),
			"ruolo": AnteprimaRosa.RUOLI.get(Overall.pos_of(p), ""),
			"overall": int(Js.arrotonda(Overall.ovr_x(p))),
			"generato": Js.vero(p.get("gen")),
			"internazionale": Js.vero(p.get("star")),
		})
	var file: FileAccess = FileAccess.open(cartella.path_join("rosa.json"), FileAccess.WRITE)
	if file == null:
		printerr("Impossibile scrivere rosa.json.")
		get_tree().quit(1)
		return
	file.store_string(JSON.stringify({"lega": lega, "club": club, "rosa": righe}, "\t") + "\n")
	file.close()

	var pittore: PittoreStemma = PittoreStemma.new()
	IdentitaClub.disegna(pittore, 128, 128, 256, club)
	if pittore.immagine_stemma.save_png(cartella.path_join("stemma.png")) != OK:
		printerr("Impossibile scrivere stemma.png.")
		get_tree().quit(1)
		return

	if DisplayServer.get_name() == "headless":
		get_tree().quit()
		return

	var schermo: SchermataCarrieraSquadra = load("res://app/schermate/carriera_squadra.tscn").instantiate()
	var root: Window = get_tree().root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	add_child(schermo)
	schermo.set("_lega", lega)
	schermo.call("_apri_rosa", club)
	var pannello: Control = schermo.get_node("anteprima_rosa")
	var scorri: ScrollContainer = pannello.find_children("*", "ScrollContainer", true, false)[0]
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if scorri.get_v_scroll_bar().visible:
		printerr("La rosa non entra nell’immagine. Aumentare l’altezza della risoluzione e riprovare.")
		get_tree().quit(1)
		return
	var errore: Error = root.get_texture().get_image().save_png(cartella.path_join("rosa.png"))
	if errore != OK:
		printerr("Impossibile scrivere rosa.png.")
	get_tree().quit(0 if errore == OK else 1)
