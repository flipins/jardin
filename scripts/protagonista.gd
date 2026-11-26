class_name CaminanteJardin
extends CharacterBody2D

signal camino(distancia: float, inicio: Vector2, fin: Vector2)
const VELOCIDAD := 92.0
const CELDA := 8
var eje_tactil := Vector2.ZERO
var ruta := PackedVector2Array()
var red := AStarGrid2D.new()
var red_lista := false
var destino_pendiente := false
var destino := Vector2.ZERO
@onready var arte: AnimatedSprite2D = $Arte

func _ready() -> void:
	arte.animation = &"abajo"
	arte.frame = 1

func preparar_red() -> void:
	red.region = Rect2i(0, 0, 96, 72)
	red.cell_size = Vector2(CELDA, CELDA)
	red.offset = red.cell_size / 2.0
	red.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	red.update()
	var huella := RectangleShape2D.new()
	huella.size = Vector2(13, 8)
	var prueba := PhysicsShapeQueryParameters2D.new()
	prueba.shape = huella
	prueba.exclude = [get_rid()]
	prueba.collision_mask = 1
	var espacio := get_world_2d().direct_space_state
	for y in red.region.size.y:
		for x in red.region.size.x:
			var id := Vector2i(x, y)
			prueba.transform = Transform2D(0, red.get_point_position(id) + Vector2(0, -3))
			red.set_point_solid(id, not espacio.intersect_shape(prueba, 1).is_empty())
	red_lista = true

func celda_libre(punto: Vector2) -> Vector2i:
	var centro := Vector2i((punto / CELDA).floor()).clamp(Vector2i.ZERO, red.region.size - Vector2i.ONE)
	for radio in range(0, 16):
		var mejor := Vector2i(-1, -1)
		var distancia := INF
		for y in range(centro.y-radio, centro.y+radio+1):
			for x in range(centro.x-radio, centro.x+radio+1):
				if maxi(absi(x-centro.x), absi(y-centro.y)) != radio:
					continue
				var id := Vector2i(x, y)
				if red.is_in_boundsv(id) and not red.is_point_solid(id):
					var d := punto.distance_squared_to(red.get_point_position(id))
					if d < distancia:
						distancia = d
						mejor = id
		if mejor.x >= 0:
			return mejor
	return Vector2i(-1, -1)

func ir_a(punto: Vector2) -> void:
	destino = punto
	destino_pendiente = true

func detener() -> void:
	ruta.clear()
	destino_pendiente = false
	eje_tactil = Vector2.ZERO
	velocity = Vector2.ZERO
	arte.pause()
	arte.frame = 1

func _physics_process(delta: float) -> void:
	if not red_lista:
		preparar_red()
	if destino_pendiente:
		destino_pendiente = false
		var a := celda_libre(global_position)
		var b := celda_libre(destino)
		ruta.clear()
		if a.x >= 0 and b.x >= 0:
			ruta = red.get_point_path(a, b)
	var teclado := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var wasd := Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	var manual := (teclado + wasd + eje_tactil).limit_length()
	var paso := manual * VELOCIDAD
	if manual.length_squared() > 0.002:
		ruta.clear()
	else:
		while not ruta.is_empty() and global_position.distance_to(ruta[0]) < 0.4:
			ruta.remove_at(0)
		if not ruta.is_empty():
			paso = ((ruta[0] - global_position) / delta).limit_length(VELOCIDAD)
	var anterior := global_position
	velocity = paso
	move_and_slide()
	var avance := global_position - anterior
	if avance.length() < 0.02:
		arte.pause()
		arte.frame = 1
		if not ruta.is_empty() and paso.length() > 0:
			ruta.clear()
		return
	var direccion: StringName
	if absf(avance.x) > absf(avance.y):
		direccion = &"derecha" if avance.x > 0 else &"izquierda"
	else:
		direccion = &"abajo" if avance.y > 0 else &"arriba"
	arte.play(direccion)
	camino.emit(avance.length(), anterior, global_position)
