extends Control

const PAISAJE := preload("res://assets/menu/jardin_invierno.png")
const FLIPIN := preload("res://assets/menu/flipin.png")
var tiempo := 0.0

func _process(delta: float) -> void:
	if is_visible_in_tree():
		tiempo += delta
		queue_redraw()

func _draw() -> void:
	# El decorado tiene su propio reloj, independiente del mapa en pausa.
	var escala := maxf(size.x / 320.0, size.y / 180.0)
	var origen := (size - Vector2(320, 180) * escala) * 0.5
	draw_set_transform(origen, 0, Vector2.ONE * escala)
	draw_texture_rect(PAISAJE, Rect2(0, 0, 320, 180), false)
	for x: int in [23, 153]:
		for capa: int in range(3):
			draw_circle(Vector2(x + 1, 106), 14 - capa * 4, Color(1, 0.77, 0.34, 0.04 + 0.01 * sin(tiempo * 2.0)))
	var vuelta := fmod(tiempo * 3.4, 138.0)
	var x := 39.0 + pingpong(vuelta, 69.0)
	var centro := Vector2(roundf(x), roundf(144 + 7 * sin(x / 64.0)))
	draw_rect(Rect2(centro - Vector2(7, 1), Vector2(14, 3)), Color(0.33, 0.25, 0.27, 0.45))
	var pasos := [0, 1, 2, 1]
	var cuadro: int = pasos[int(tiempo * 4.0) % 4]
	var fila := 2 if vuelta < 69.0 else 1
	draw_texture_rect_region(FLIPIN, Rect2(centro - Vector2(18, 35), Vector2(36, 36)), Rect2(cuadro * 64, fila * 64, 64, 64))
	for n: int in range(42):
		var punto := Vector2(fposmod(n * 59 + tiempo * 1.3, 320), fposmod(n * 31 + tiempo * (3 + n % 4), 180)).floor()
		draw_rect(Rect2(punto, Vector2.ONE), Color(1, 0.96, 0.87, 0.65))

