class_name RecuerdoJardin
extends Area2D

var ficha: Dictionary
var fase := 0.0

func configurar(datos: Dictionary) -> void:
	ficha = datos
	position = Vector2(datos.pos[0], datos.pos[1])
	$Icono.texture = load(str(datos.icono)) as Texture2D
	fase = position.x * 0.08

func _process(delta: float) -> void:
	fase += delta * 2.6
	$Icono.position.y = -11.0 + sin(fase) * 1.5
