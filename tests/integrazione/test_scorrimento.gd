extends Collaudo
## Scorrere trascinando il dito anche partendo da un pulsante o da un riquadro (come sul web), senza premerlo.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _tocco(vp: Viewport, dove: Vector2, giu: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
	e.pressed = giu
	e.position = dove
	e.global_position = dove
	vp.push_input(e, true)


func _muovi(vp: Viewport, dove: Vector2, di: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = dove
	e.global_position = dove
	e.relative = di
	e.screen_relative = di
	vp.push_input(e, true)


func test_trascinando_su_un_pulsante_si_scorre() -> void:
	await albero.process_frame
	var emulava: bool = Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true   # senza schermo tattile Godot non scorre col trascinamento
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(400, 300)
	albero.root.add_child(vp)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size = Vector2(400, 300)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(col)
	var premuti: Array = [0]
	for i in 20:
		var carta: PanelContainer = PanelContainer.new()
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 60)
		b.text = str(i)
		b.pressed.connect(func() -> void: premuti[0] += 1)
		carta.add_child(b)
		col.add_child(carta)
	vp.add_child(scorri)
	await albero.process_frame
	await albero.process_frame
	_tocco(vp, Vector2(100, 200), true)
	for i in 6:
		_muovi(vp, Vector2(100, 200 - 20 * (i + 1)), Vector2(0, -20))
		await albero.process_frame
	_tocco(vp, Vector2(100, 80), false)
	await albero.process_frame
	ok("trascinando si scorre", scorri.scroll_vertical > 60, str(scorri.scroll_vertical))
	ok("e il pulsante non viene premuto", premuti[0] == 0, str(premuti[0]))
	for i in 30:
		await albero.process_frame
	_tocco(vp, Vector2(100, 100), true)
	_tocco(vp, Vector2(100, 100), false)
	await albero.process_frame
	ok("un tocco fermo preme ancora", premuti[0] == 1, str(premuti[0]))
	vp.queue_free()
	Input.emulate_touch_from_mouse = emulava
