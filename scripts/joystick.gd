class_name JoystickJardin
extends Control

signal cambio(eje: Vector2)
var dedo := -1
var vector := Vector2.ZERO

func soltar() -> void:
	dedo = -1
	vector = Vector2.ZERO
	cambio.emit(vector)
	queue_redraw()

func actualizar(punto: Vector2) -> void:
	var radio := size.x * 0.36
	vector = ((punto - size / 2.0) / radio).limit_length()
	if vector.length() < 0.12:
		vector = Vector2.ZERO
	cambio.emit(vector)
	queue_redraw()

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var local := make_input_local(evento)
	if local is InputEventScreenTouch:
		var toque := local as InputEventScreenTouch
		if toque.pressed and dedo == -1 and Rect2(Vector2.ZERO, size).has_point(toque.position):
			dedo = toque.index
			actualizar(toque.position)
		elif not toque.pressed and dedo == toque.index:
			soltar()
		else:
			return
	elif local is InputEventScreenDrag and (local as InputEventScreenDrag).index == dedo:
		actualizar((local as InputEventScreenDrag).position)
	elif local is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION:
		var raton := local as InputEventMouseButton
		if raton.button_index != MOUSE_BUTTON_LEFT:
			return
		if raton.pressed and dedo == -1 and Rect2(Vector2.ZERO, size).has_point(raton.position):
			dedo = -2
			actualizar(raton.position)
		elif not raton.pressed and dedo == -2:
			soltar()
		else:
			return
	elif local is InputEventMouseMotion and dedo == -2:
		actualizar((local as InputEventMouseMotion).position)
	else:
		return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var c := size / 2.0
	draw_circle(c, size.x * 0.46, Color("173b32c9"), true, -1, true)
	draw_arc(c, size.x * 0.46, 0, TAU, 64, Color("eddfaca9"), 2, true)
	draw_circle(c + vector * size.x * 0.30, size.x * 0.16, Color("fff0bfdf"), true, -1, true)
