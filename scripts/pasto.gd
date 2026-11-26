class_name PastoJardin
extends Area2D

var limites := Rect2()

func configurar(rect: Rect2) -> void:
	position = rect.get_center()
	limites = rect
	var forma := RectangleShape2D.new()
	forma.size = rect.size
	$Zona.shape = forma
	queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x) * 4093 + int(position.y)
	var region := Rect2(0, 0, 17, 22)
	var atlas: Texture2D = preload("res://assets/detalles/pasto_alto.png")
	for y in range(4, int(limites.size.y)-3, 8):
		for x in range(4, int(limites.size.x)-3, 10):
			if rng.randf() < 0.17:
				continue
			var p := Vector2(x+rng.randi_range(-3,3),y+rng.randi_range(-2,2)) - limites.size / 2
			draw_texture_rect_region(atlas, Rect2(p-Vector2(5,7),Vector2(13,17)),region,Color.WHITE)
