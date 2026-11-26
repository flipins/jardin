extends Control

const ROSTRO := preload("res://assets/personajes/mirada.png")
const CIELO := preload("res://assets/gatitos/cielo.png")
const BRIZNAS := preload("res://assets/gatitos/briznas.png")
const DURACION := 2.55

var avance := 0.0:
	set(valor):
		avance = valor
		queue_redraw()

func _draw() -> void:
	var t := smoothstep(0.05, 2.05, avance)
	# Desde el suelo, el cielo apenas se desplaza mientras Ella se inclina.
	draw_texture_rect(CIELO, Rect2(Vector2(-0.025 * size.x, -t * 0.025 * size.y), size * 1.05), false)
	var alto := lerpf(size.y * 1.04, size.y * 1.38, t)
	var dimensiones := Vector2(alto * 0.75, alto)
	var centro := Vector2(size.x * lerpf(0.53, 0.50, t), size.y * lerpf(0.55, 0.66, t))
	var frame := 0
	if avance >= 1.38:
		frame = 3
	elif avance >= 1.29:
		frame = 1
	elif avance >= 1.15:
		frame = 2
	elif avance >= 1.07:
		frame = 1
	var recorte := Rect2(frame * 72, 0, 72, 96)
	draw_texture_rect_region(ROSTRO, Rect2((centro - dimensiones * 0.5).round(), dimensiones.round()), recorte)
	var altura := size.y * lerpf(0.24, 0.19, t)
	draw_texture_rect(BRIZNAS, Rect2(0, size.y - altura, size.x, altura), false)
