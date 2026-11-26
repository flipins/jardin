extends Control

var cierre := 0.0:
	set(valor):
		cierre = valor
		queue_redraw()

func _draw() -> void:
	# Dos franjas de hojas cubren el mapa antes de revelar el claro.
	var mitad := size.y * 0.5
	for lado: int in [-1, 1]:
		var borde := 0.0 if lado == 1 else size.y
		var avance := cierre * (mitad + 40.0)
		for i: int in range(0, ceili(size.x) + 32, 32):
			var ondula := sin(i * 0.022) * 14.0
			var largo := maxf(0, avance + ondula * cierre)
			var y := borde + lado * largo
			draw_rect(Rect2(i, minf(borde, y), 33, largo), Color("#173e37"))
			if cierre > 0.01:
				draw_colored_polygon(PackedVector2Array([Vector2(i, y),Vector2(i+32, y),Vector2(i+24, y+lado*23*cierre)]), Color("#477258"))

