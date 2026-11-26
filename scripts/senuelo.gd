extends Control

var tipo := ""

func _draw() -> void:
	# Iconos dibujados en una cuadrícula de píxeles.
	draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
	match tipo:
		"hoja":
			draw_colored_polygon(PackedVector2Array([Vector2(-7,3),Vector2(-5,-3),Vector2(0,-5),Vector2(8,-5),Vector2(5,1),Vector2(0,4)]), Color("#e2a94f"))
			draw_line(Vector2(-9, 5), Vector2(5,-3), Color("#865030"), 1.5)
		"premio":
			draw_rect(Rect2(-7,-2,12,6), Color("#c98247"))
			draw_rect(Rect2(-5,-4,8,2), Color("#efd292"))
			draw_rect(Rect2(5,-3,3,8), Color("#e6af72"))
		"cinta":
			draw_polyline(PackedVector2Array([Vector2(-10,3),Vector2(-6,-3),Vector2(0,-2),Vector2(3,3),Vector2(9,0)]), Color("#ab4254"), 4)
			draw_polyline(PackedVector2Array([Vector2(-10,2),Vector2(-6,-4),Vector2(0,-3),Vector2(3,2),Vector2(9,-1)]), Color("#f79da2"), 1)

