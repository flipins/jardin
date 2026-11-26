extends Node2D

const HUD := preload("res://scenes/interfaz.tscn")
const RECUERDO := preload("res://scenes/recuerdo.tscn")
const PASTO := preload("res://scenes/pasto.tscn")
const GUARDADO := "user://guardado.json"
var datos: Dictionary
var abiertos: Dictionary = {}
var canjeados: Dictionary = {}
var encontrados: Array[String] = []
var cercanos: Array[RecuerdoJardin] = []
var parches: Array[PastoJardin] = []
var objetivo: RecuerdoJardin
var quedan_gatos := true
var pasos_sin_gato := 0
var distancia_en_pasto := 0.0
var inicio_ella: Vector2
var ui: InterfazJardin
@onready var ella: CaminanteJardin = $Elementos/Ella

func _ready() -> void:
	datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/contenido.json")) as Dictionary
	inicio_ella = ella.position
	_cargar()
	_actualizar_pendientes()
	for info: Dictionary in datos.objetos:
		var recuerdo := RECUERDO.instantiate() as RecuerdoJardin
		$Elementos.add_child(recuerdo)
		recuerdo.configurar(info)
		recuerdo.body_entered.connect(_cerca.bind(recuerdo, true))
		recuerdo.body_exited.connect(_cerca.bind(recuerdo, false))
	for zona: Array in datos.pasto:
		var pasto := PASTO.instantiate() as PastoJardin
		$Pradera.add_child(pasto)
		pasto.configurar(Rect2(zona[0], zona[1], zona[2], zona[3]))
		parches.append(pasto)
	ui = HUD.instantiate() as InterfazJardin
	add_child(ui)
	ui.configurar(datos)
	ui.interactuar.connect(abrir_objetivo)
	ui.confianza_ganada.connect(_amistad)
	ui.canjear.connect(_canjear)
	ui.pedir_coleccion.connect(_coleccion)
	ui.pedir_gato.connect(_ver_gato)
	ui.solicitar_nueva.connect(_nueva_partida)
	ui.pedir_recuerdo.connect(_ver_recuerdo)
	ui.toque_mapa.connect(_tocar_mapa)
	ui.cambio_eje.connect(_eje)
	ui.modal_cambiado.connect(_modal)
	ella.camino.connect(_camino)
	ui.hay_partida = FileAccess.file_exists(GUARDADO)
	ui.inicio()

func _lista(guardado: Dictionary, clave: String) -> Array:
	var valor: Variant = guardado.get(clave, [])
	if valor is Array:
		return valor as Array
	return []

func _cargar() -> void:
	# Lee lo que ya abrio, canjeo y encontro para que no se pierda al cerrar el juego.
	if not FileAccess.file_exists(GUARDADO):
		return
	var lectura: Variant = JSON.parse_string(FileAccess.get_file_as_string(GUARDADO))
	if not lectura is Dictionary:
		return
	var guardado := lectura as Dictionary
	for id: Variant in _lista(guardado, "abiertos"):
		abiertos[str(id)] = true
	for id: Variant in _lista(guardado, "canjeados"):
		canjeados[str(id)] = true
	for id: Variant in _lista(guardado, "encontrados"):
		if not encontrados.has(str(id)):
			encontrados.append(str(id))

func _guardar() -> bool:
	var archivo := FileAccess.open("user://hallazgos.tmp", FileAccess.WRITE)
	if archivo == null:
		return false
	var correcto := archivo.store_string(JSON.stringify({
		"abiertos": abiertos.keys(),
		"canjeados": canjeados.keys(),
		"encontrados": encontrados
	}))
	archivo.close()
	return correcto and DirAccess.rename_absolute("user://hallazgos.tmp", GUARDADO) == OK

func _modal(activo: bool) -> void:
	ella.detener()
	get_tree().paused = activo
	if not activo:
		_actualizar_objetivo()

func _eje(valor: Vector2) -> void:
	ella.eje_tactil = valor

func _tocar_mapa(posicion_pantalla: Vector2) -> void:
	ella.ir_a(get_canvas_transform().affine_inverse() * posicion_pantalla)

func _cerca(cuerpo: Node2D, recuerdo: RecuerdoJardin, entra: bool) -> void:
	if cuerpo != ella:
		return
	if entra and not cercanos.has(recuerdo):
		cercanos.append(recuerdo)
	elif not entra:
		cercanos.erase(recuerdo)
	_actualizar_objetivo()

func _actualizar_objetivo() -> void:
	objetivo = null
	var menor := INF
	for item in cercanos:
		var distancia := ella.position.distance_squared_to(item.position)
		if distancia < menor:
			menor = distancia
			objetivo = item
	if ui:
		var etiqueta := ""
		if objetivo:
			etiqueta = str(datos.ui.formato_accion) % [datos.ui.leido if abiertos.has(objetivo.ficha.id) else datos.ui.abrir, datos.ui[objetivo.ficha.tipo]]
		ui.indicar_accion(etiqueta)

func abrir_objetivo() -> void:
	if not objetivo or get_tree().paused:
		return
	var ficha := objetivo.ficha
	abiertos[ficha.id] = true
	_guardar()
	ui.recuerdo(ficha, canjeados.has(ficha.id))

func _canjear(id: String) -> void:
	if objetivo and objetivo.ficha.id == id and objetivo.ficha.tipo == "cupon":
		canjeados[id] = true
		_guardar()
		ui.recuerdo(objetivo.ficha, true)

func _coleccion() -> void:
	ui.coleccion(datos.objetos, datos.gatos, abiertos, encontrados)

func _ver_gato(id: String) -> void:
	if encontrados.has(id):
		for gato: Dictionary in datos.gatos:
			if gato.id == id:
				ui.gatito(gato, false)
				return

func _camino(distancia: float, desde: Vector2, hasta: Vector2) -> void:
	_actualizar_objetivo()
	if get_tree().paused or not quedan_gatos:
		return
	var medio := (desde + hasta) * 0.5
	for zona in parches:
		if zona.limites.has_point(medio):
			distancia_en_pasto += distancia
			break
	var reglas: Dictionary = datos.encuentros
	while distancia_en_pasto >= float(reglas.paso_px):
		distancia_en_pasto -= float(reglas.paso_px)
		pasos_sin_gato += 1
		var probabilidad := float(reglas.probabilidad_inicial) + (pasos_sin_gato-1) * float(reglas.incremento)
		if pasos_sin_gato >= int(reglas.garantia) or randf() < probabilidad:
			_encontrar()
			return

func _actualizar_pendientes() -> void:
	quedan_gatos = false
	for gato: Dictionary in datos.gatos:
		if str(gato.id) not in encontrados:
			quedan_gatos = true
			return

func _encontrar() -> void:
	var faltantes: Array[Dictionary] = []
	for gato: Dictionary in datos.gatos:
		if not encontrados.has(str(gato.id)):
			faltantes.append(gato)
	if faltantes.is_empty():
		return
	var elegido: Dictionary = faltantes.pick_random()
	pasos_sin_gato = 0
	distancia_en_pasto = 0
	ui.iniciar_encuentro(elegido)

func _amistad(gato: Dictionary) -> void:
	var id := str(gato.id)
	if not encontrados.has(id):
		encontrados.append(id)
		if not _guardar():
			encontrados.erase(id)
			return
	_actualizar_pendientes()
	ui.gatito(gato, true)

func _ver_recuerdo(id: String) -> void:
	if not abiertos.has(id):
		return
	for info: Dictionary in datos.objetos:
		if info.id == id:
			ui.recuerdo(info, canjeados.has(id), true)
			return

func _nueva_partida() -> void:
	# Sustituye el progreso solo después de confirmar y escribir con éxito.
	var archivo := FileAccess.open("user://partida_nueva.tmp", FileAccess.WRITE)
	if archivo != null:
		var ok := archivo.store_string(JSON.stringify({"abiertos": [], "canjeados": [], "encontrados": []}))
		archivo.close()
		if ok and DirAccess.rename_absolute("user://partida_nueva.tmp", GUARDADO) == OK:
			abiertos.clear()
			canjeados.clear()
			encontrados.clear()
			_actualizar_pendientes()
			pasos_sin_gato = 0
			distancia_en_pasto = 0
			ella.position = inicio_ella
			ui.hay_partida = true
			ui.jugar()
			return
	ui.mostrar_error()
