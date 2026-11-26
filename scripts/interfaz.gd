class_name InterfazJardin
extends CanvasLayer

signal solicitar_nueva
signal pedir_recuerdo(id: String)
signal confianza_ganada(gato: Dictionary)
signal interactuar
signal canjear(id: String)
signal pedir_coleccion
signal pedir_gato(id: String)
signal toque_mapa(pantalla: Vector2)
signal cambio_eje(eje: Vector2)
signal modal_cambiado(activo: bool)

var hay_partida := false
var origen := "inicio"
var categoria := "carta"
var ficha_del_album := false
@onready var sonido: AudioJardin = $Sonido
var textos: Dictionary
var vista := ""
var ficha: Dictionary = {}
var desde_album := false
var mano_album: ManoJardin
var caricias := 0
@onready var hud: Control = $Pantalla/HUD
@onready var velo: ColorRect = $Pantalla/Velo
@onready var panel: PanelContainer = %Panel
@onready var etiqueta: Label = %Etiqueta
@onready var titulo: Label = %Titulo
@onready var mensaje: Label = %Mensaje
@onready var imagen: TextureRect = %Imagen
@onready var botones: GridContainer = %Botones
@onready var boton_accion: Button = %Accion
@onready var joystick: JoystickJardin = %Joystick
@onready var aviso: Label = %Aviso
@onready var audio: AudioStreamPlayer = $Maullido

func configurar(datos: Dictionary) -> void:
	textos = datos.ui
	var fuente := FontFile.new()
	fuente.data = ThemeDB.fallback_font.data
	fuente.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fuente.fixed_size = 16
	fuente.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	$Pantalla.theme.default_font = fuente
	sonido.configurar(audio)
	for boton: Button in [%Album, %Accion, %Pausa]:
		boton.pressed.connect(sonido.pulsar)
	audio.stream = load(str(datos.encuentros.maullido)) as AudioStream
	%Pausa.text = textos.pausa
	%Album.text = textos.album
	%Pausa.pressed.connect(pausa)
	%Album.pressed.connect(_entrar_album)
	boton_accion.pressed.connect(func() -> void: interactuar.emit())
	joystick.cambio.connect(func(eje: Vector2) -> void: cambio_eje.emit(eje))
	%Mapa.gui_input.connect(_mapa)
	aviso.text = textos.exclamacion
	indicar_accion("")

func _mapa(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var click := e as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			if not joystick.get_global_rect().has_point(click.position):
				toque_mapa.emit(click.position)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo():
		return
	var tecla := (e as InputEventKey).physical_keycode
	if tecla == KEY_ESCAPE:
		match vista:
			"juego": pausa()
			"pausa": jugar()
			"recuerdo": _cerrar_ficha()
			"album", "ajustes": _volver_origen()
			"confirmar", "creditos": inicio()
			"gato": _salir_gato()
			_: return
	elif tecla == KEY_E and vista == "juego":
		interactuar.emit()
	else:
		return
	get_viewport().set_input_as_handled()

func indicar_accion(texto: String) -> void:
	boton_accion.text = texto
	boton_accion.visible = not texto.is_empty()

func _abrir(tipo: String, marca: String, encabezado: String, cuerpo: String) -> void:
	vista = tipo
	%Portada.visible = tipo in ["inicio", "confirmar", "creditos"] or (origen == "inicio" and tipo in ["album", "ajustes", "recuerdo", "gato"])
	$Pantalla/Velo/Centro.anchor_left = 0.46 if tipo == "inicio" else 0.0
	panel.custom_minimum_size.x = 408 if tipo == "inicio" else 740
	botones.columns = 1 if tipo == "inicio" else 3
	%Pestanas.hide()
	%Lista.hide()
	_limpiar(%Pestanas)
	_limpiar(%Entradas)
	etiqueta.visible = not marca.is_empty()
	joystick.soltar()
	hud.hide()
	velo.show()
	aviso.hide()
	panel.show()
	etiqueta.text = marca
	titulo.text = encabezado
	mensaje.text = cuerpo
	mensaje.visible = not cuerpo.is_empty()
	imagen.texture = null
	imagen.hide()
	_limpiar(botones)
	modal_cambiado.emit(true)

func _limpiar(contenedor: Container) -> void:
	for hijo: Node in contenedor.get_children():
		contenedor.remove_child(hijo)
		hijo.queue_free()

func _boton(texto: String, tarea: Callable, disponible: bool = true, destino: Container = null) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(240 if vista == "inicio" else 96, 48)
	boton.disabled = not disponible
	var contenedor := destino if destino != null else botones
	contenedor.add_child(boton)
	if disponible:
		boton.pressed.connect(sonido.pulsar)
		boton.pressed.connect(tarea)
		if get_viewport().gui_get_focus_owner() == null:
			boton.grab_focus()
	return boton

func _ilustracion(ruta: String, altura: float) -> void:
	imagen.texture = load(ruta) as Texture2D
	imagen.custom_minimum_size.y = altura
	imagen.show()

func inicio() -> void:
	origen = "inicio"
	_abrir("inicio", textos.inicio_etiqueta, textos.inicio, "")
	_boton(textos.continuar, jugar, hay_partida)
	_boton(textos.nueva, _confirmar)
	_boton(textos.album, _entrar_album)
	_boton(textos.ajustes, _ajustes)
	_boton(textos.creditos, _creditos)

func _confirmar() -> void:
	_abrir("confirmar", textos.inicio, textos.nueva, textos.aviso_nueva if hay_partida else textos.primera)
	_boton(textos.cancelar, inicio).grab_focus()
	_boton(textos.confirmar, solicitar_nueva.emit)

func mostrar_error() -> void:
	mensaje.text = textos.fallo_guardado
	mensaje.show()

func _creditos() -> void:
	_abrir("creditos", textos.inicio, textos.creditos, textos.creditos_texto)
	_boton(textos.cerrar, inicio)

func jugar() -> void:
	vista = "juego"
	origen = "juego"
	ficha_del_album = false
	velo.hide()
	aviso.hide()
	hud.show()
	modal_cambiado.emit(false)

func pausa() -> void:
	_abrir("pausa", textos.inicio, textos.pausa, textos.ayuda)
	origen = "pausa"
	_boton(textos.seguir, jugar)
	_boton(textos.album, _entrar_album)
	_boton(textos.ajustes, _ajustes)
	_boton(textos.al_menu, inicio)

func recuerdo(info: Dictionary, usado: bool, en_album: bool = false) -> void:
	ficha = info
	ficha_del_album = en_album
	_abrir("recuerdo", str(textos[info.tipo]).to_upper(), info.titulo, info.texto)
	match str(info.tipo):
		"foto": _ilustracion(str(info.imagen), 145)
		"cancion": _boton(textos.escuchar, _enlace)
		"cupon":
			if not en_album or usado:
				_boton(textos.canjeado if usado else textos.canjear, func() -> void: canjear.emit(str(ficha.id)), not usado)
	_boton(textos.cerrar, _cerrar_ficha)

func _cerrar_ficha() -> void:
	if ficha_del_album:
		pedir_coleccion.emit()
	else:
		jugar()

func _enlace() -> void:
	var url := str(ficha.url)
	if not url.begins_with("https://") or OS.shell_open(url) != OK:
		mensaje.text = textos.error_enlace

func _entrar_album() -> void:
	origen = vista
	categoria = "gato" if vista == "juego" else "carta"
	pedir_coleccion.emit()

func _volver_origen() -> void:
	match origen:
		"inicio": inicio()
		"pausa": pausa()
		_: jugar()

func _elegir_categoria(tipo: String) -> void:
	categoria = tipo
	pedir_coleccion.emit()

func coleccion(objetos: Array, gatos: Array, abiertos: Dictionary, conocidos: Array[String]) -> void:
	var hallados := 0
	for info: Dictionary in objetos:
		if abiertos.has(info.id):
			hallados += 1
	for gato: Dictionary in gatos:
		if conocidos.has(gato.id):
			hallados += 1
	_abrir("album", textos.inicio, textos.album, str(textos.progreso) % [hallados, objetos.size() + gatos.size()])
	%Pestanas.show()
	%Lista.show()
	for tipo: String in textos.pestanas:
		var tab := _boton(textos.pestanas[tipo], _elegir_categoria.bind(tipo), true, %Pestanas)
		tab.toggle_mode = true
		tab.button_pressed = tipo == categoria
		if tab.button_pressed:
			tab.grab_focus()
	if categoria == "gato":
		for gato: Dictionary in gatos:
			var visto := conocidos.has(gato.id)
			_boton(gato.nombre if visto else textos.oculto, pedir_gato.emit.bind(gato.id), visto, %Entradas)
	else:
		for info: Dictionary in objetos:
			if info.tipo == categoria:
				var visto := abiertos.has(info.id)
				_boton(info.titulo if visto else textos.oculto, pedir_recuerdo.emit.bind(info.id), visto, %Entradas)
	%Lista.scroll_vertical = 0
	_boton(textos.cerrar, _volver_origen)

func _ajustes() -> void:
	origen = vista
	_abrir("ajustes", textos.inicio, textos.ajustes, "")
	%Lista.show()
	_barra("musica", sonido.musica)
	_barra("efectos", sonido.efectos)
	var opcion := CheckButton.new()
	opcion.text = textos.vibracion if sonido.disponible else textos.sin_motor
	opcion.disabled = not sonido.disponible
	opcion.button_pressed = sonido.vibracion and sonido.disponible
	opcion.custom_minimum_size.y = 48
	%Entradas.add_child(opcion)
	opcion.toggled.connect(func(valor: bool) -> void:
		sonido.vibracion = valor
		_guardar_ajustes()
		sonido.pulsar())
	_boton(textos.cerrar, _volver_origen)

func _guardar_ajustes() -> void:
	if not sonido.guardar():
		mostrar_error()

func _barra(clave: String, valor: float) -> void:
	var fila := HBoxContainer.new()
	%Entradas.add_child(fila)
	var nombre := Label.new()
	nombre.custom_minimum_size.x = 195
	nombre.text = str(textos.nivel) % [textos[clave], roundi(valor * 100)]
	fila.add_child(nombre)
	var barra := HSlider.new()
	barra.custom_minimum_size = Vector2(220, 48)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.max_value = 100
	barra.step = 1
	barra.value = roundi(valor * 100)
	fila.add_child(barra)
	if clave == "musica":
		barra.grab_focus()
	barra.value_changed.connect(func(nivel: float) -> void:
		if clave == "musica":
			sonido.musica = nivel / 100
		else:
			sonido.efectos = nivel / 100
		sonido.aplicar()
		nombre.text = str(textos.nivel) % [textos[clave], roundi(nivel)]
		_guardar_ajustes())
	if clave == "efectos":
		barra.drag_ended.connect(func(cambio: bool) -> void:
			if cambio: sonido.pulsar())

func iniciar_encuentro(gato: Dictionary) -> void:
	_abrir("confianza", "", "", "")
	velo.hide()
	var encuentro := preload("res://scenes/confianza.tscn").instantiate()
	$Pantalla.add_child(encuentro)
	encuentro.pulso.connect(sonido.pulsar)
	encuentro.maullar.connect(audio.play.bind(0.0))
	encuentro.salida.connect(func() -> void:
		encuentro.queue_free()
		jugar())
	encuentro.amistad.connect(func() -> void:
		confianza_ganada.emit(gato)
		if vista == "gato":
			encuentro.queue_free()
		else:
			encuentro.reintentar_guardado(textos.fallo_guardado))
	encuentro.empezar(gato, textos.encuentro_gato)

func gatito(gato: Dictionary, nuevo: bool) -> void:
	desde_album = not nuevo
	caricias = 0
	_abrir("gato", textos.encontrado if nuevo else textos.gatos, gato.nombre, gato.descripcion)
	_ilustracion(str(gato.imagen), 115)
	mano_album = ManoJardin.new()
	mano_album.preparar(imagen, gato)
	_boton(textos.acariciar, _acariciar)
	_boton(textos.cerrar, _salir_gato)

func _acariciar() -> void:
	if mano_album.mimo != null and mano_album.mimo.is_running():
		return
	caricias += 1
	mensaje.text = str(textos.caricias) % [textos.caricia, caricias]
	audio.play()
	mano_album.acariciar()

func _salir_gato() -> void:
	if is_instance_valid(mano_album):
		mano_album.hide()
		mano_album.queue_free()
		mano_album = null
	if desde_album:
		pedir_coleccion.emit()
	else:
		jugar()
