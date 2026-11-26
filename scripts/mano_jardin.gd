class_name ManoJardin
extends TextureRect

const PALMA := preload("res://assets/gatitos/mano_caricia.png")
var retrato: TextureRect
var normal: Texture2D
var contento: Texture2D
var nariz: Vector2
var frente: Vector2
var mimo: Tween

func preparar(destino: TextureRect, ficha: Dictionary) -> void:
	retrato = destino
	normal = retrato.texture
	contento = load(str(ficha.contento)) as Texture2D
	nariz = Vector2(ficha.nariz[0], ficha.nariz[1])
	frente = Vector2(ficha.frente[0], ficha.frente[1])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.add_child(self)
	hide()

func _situar(punto: Vector2, desplazamiento: Vector2, opacidad: float) -> void:
	# El álbum y el encuentro usan rectángulos diferentes para el mismo sprite.
	var nativo := normal.get_size()
	var factor := minf(retrato.size.x / nativo.x, retrato.size.y / nativo.y)
	var arte := nativo * factor
	var ancla := (retrato.size - arte) / 2.0 + arte * punto
	size = Vector2(0.72 * arte.x, 0.72 * arte.x * 32.0 / 54.0)
	position = (ancla + desplazamiento * arte.y - size * Vector2(0.02, 0.34)).round()
	modulate.a = clampf(opacidad, 0.0, 1.0)
	visible = modulate.a > 0.01

func acariciar(al_terminar: Callable = Callable()) -> void:
	if mimo != null and mimo.is_running():
		return
	texture = PALMA
	mimo = create_tween()
	mimo.tween_method(_pasada, 0.0, 1.0, 1.65)
	mimo.tween_callback(func() -> void:
		retrato.texture = normal
		hide()
		if al_terminar.is_valid():
			al_terminar.call())

func _pasada(t: float) -> void:
	var entrada := smoothstep(0.0, 0.19, t)
	var salida := smoothstep(0.83, 1.0, t)
	var contacto := entrada * (1.0 - salida)
	var pasada := 0.5 - 0.5 * cos(clampf((t - 0.15) / 0.72, 0.0, 1.0) * TAU * 2.0)
	retrato.texture = contento if t > 0.17 and t < 0.92 else normal
	_situar(frente, Vector2(0.49 * (1.0 - contacto) - pasada * 0.14, -0.20 * (1.0 - contacto) - pasada * 0.045), contacto)

