extends Node
## Scorrere con il dito ovunque, come sul web, senza barra di scorrimento (autoload «Scorrimento»). In Godot il trascinamento arriva alla lista che scorre solo se i riquadri e i
## pulsanti al suo interno lo lasciano passare: qui ogni controllo che entra in un'area che scorre viene impostato su «lascia passare». I pulsanti restano
## premibili e, quando il dito comincia a trascinare, annullano il tocco da soli. Restano fermi i controlli che il dito lo usano per se' (barre, campi di testo).

## Il movimento, in unita' dell'interfaccia, sotto il quale e' un tocco e non uno scorrimento (un dito non sta mai perfettamente fermo).
const SOGLIA: int = 8


func _enter_tree() -> void:   # prima delle altre scene: anche i controlli della prima passano di qui
	get_tree().node_added.connect(_su_nodo)


func _su_nodo(n: Node) -> void:
	if n is ScrollContainer:
		(n as ScrollContainer).scroll_deadzone = SOGLIA
		_nascondi_barre.call_deferred(n.get_instance_id())
	if n is Control:
		_lascia_passare.call_deferred(n.get_instance_id())   # dopo: chi crea il controllo puo' ancora impostarlo


## Niente barra grigia di scorrimento: si scorre con il dito e la barra non toglie piu' spazio alla pagina. Le liste che non scorrono (DISABLED) restano cosi'.
func _nascondi_barre(id: int) -> void:
	var s: ScrollContainer = instance_from_id(id) as ScrollContainer
	if s == null:
		return
	if s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO:
		s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if s.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO:
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER


func _lascia_passare(id: int) -> void:
	var c: Control = instance_from_id(id) as Control
	if c == null or c.mouse_filter != Control.MOUSE_FILTER_STOP or c is ScrollBar or c is Slider or c is LineEdit or c is TextEdit:
		return
	var su: Node = c.get_parent()
	while su != null:
		if su is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		su = su.get_parent()
