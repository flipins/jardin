class_name AudioJardin
extends Node

const RUTA := "user://ajustes.json"
var musica := 0.65
var efectos := 0.8
var vibracion := true
var disponible := false
var fondo := AudioStreamPlayer.new()
var pulsacion := AudioStreamPlayer.new()
var maullido: AudioStreamPlayer

func configurar(gato: AudioStreamPlayer) -> void:
	maullido = gato
	add_child(fondo)
	add_child(pulsacion)
	pulsacion.stream = preload("res://assets/menu/pulsar.wav")
	if FileAccess.file_exists(RUTA):
		var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
		if datos is Dictionary:
			musica = _nivel(datos.get("musica"), musica)
			efectos = _nivel(datos.get("efectos"), efectos)
			if datos.get("vibracion") is bool:
				vibracion = datos.vibracion
	if OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
		var runtime := Engine.get_singleton("AndroidRuntime")
		var motor: Variant = runtime.getApplicationContext().getSystemService("vibrator")
		disponible = motor != null and motor.hasVibrator()
	aplicar()
	# list_directory enumera recursos importados incluso dentro del PCK.
	if DirAccess.dir_exists_absolute("res://assets/musica"):
		var archivos := ResourceLoader.list_directory("res://assets/musica")
		archivos.sort()
		for archivo: String in archivos:
			if archivo.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
				fondo.stream = load("res://assets/musica/" + archivo) as AudioStream
				if fondo.stream != null:
					fondo.finished.connect(fondo.play)
					fondo.play()
					break

func _nivel(valor: Variant, anterior: float) -> float:
	if typeof(valor) in [TYPE_FLOAT, TYPE_INT]:
		return clampf(float(valor), 0.0, 1.0)
	return anterior

func aplicar() -> void:
	fondo.volume_db = linear_to_db(musica)
	pulsacion.volume_db = linear_to_db(efectos) - 6.0
	maullido.volume_db = linear_to_db(efectos) - 7.0

func guardar() -> bool:
	var archivo := FileAccess.open("user://ajustes.tmp", FileAccess.WRITE)
	if archivo == null:
		return false
	var ok := archivo.store_string(JSON.stringify({"musica": musica, "efectos": efectos, "vibracion": vibracion}))
	archivo.close()
	return ok and DirAccess.rename_absolute("user://ajustes.tmp", RUTA) == OK

func pulsar() -> void:
	pulsacion.play()
	if disponible and vibracion:
		Input.vibrate_handheld(18)

